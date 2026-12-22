import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/session_summary.dart';
import '../features/cleaner/clean_session.dart';

class LocalScope extends InheritedNotifier<LocalState> {
  const LocalScope({super.key, required super.notifier, required super.child});
  static LocalState? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LocalScope>()?.notifier;
}

class LocalState extends ChangeNotifier {
  static const channel = MethodChannel('swipe_cleaner/gallery');
  ThemeMode mode = ThemeMode.system;
  bool onboarded = false, saveFailed = false;
  int moved = 0;
  int sessions = 0, deleted = 0;
  int? bytes = 0;
  SessionSummary? last;
  String version = 'Unavailable';

  final _progress = <String, Map<String, dynamic>>{};
  int reviewedCount(String key) => _progress[key]?['count'] ?? 0;

  Set<int> reviewedIds(String key) {
    final data = _progress[key];
    if (data == null) return const {};
    final ids = <int>{};
    final ranges = data['ranges'] as List;
    for (var i = 0; i < ranges.length; i += 2) {
      for (int id = ranges[i]; id <= ranges[i + 1]; id++) {
        ids.add(id);
      }
    }
    return ids;
  }

  void _checkpoint(CleanSession session) {
    final resolved = session.resolvedIds.toList();
    if (resolved.isEmpty) return;
    final ids = {...session.previouslyReviewed, ...resolved}.toList()..sort();
    final ranges = <int>[];
    for (final id in ids) {
      if (ranges.isNotEmpty && ranges.last + 1 == id) {
        ranges.last = id;
      } else {
        ranges.addAll([id, id]);
      }
    }
    _progress[session.checkpointKey] = {
      'ranges': ranges,
      'count': ids.length,
      'position': resolved.last,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };
  }

  Future<void> savePosition(CleanSession session) {
    _checkpoint(session);
    return _save();
  }

  Future<void> clearProgress([String? key]) async {
    final previous = Map.of(_progress);
    if (key == null) {
      _progress.clear();
    } else {
      _progress.remove(key);
    }
    await _save();
    if (saveFailed) {
      _progress.addAll(previous);
      notifyListeners();
    }
  }

  Future<void> load() async {
    try {
      final values = await channel.invokeListMethod<String?>('preferences');
      version = values?.first ?? version;
      final data = jsonDecode(values?.last ?? '');
      if (data is! Map) return;
      final progress = data['progress'];
      if (progress is Map) {
        for (final entry in progress.entries) {
          final value = entry.value;
          if (value is! Map<String, dynamic> || value['count'] is! int) {
            continue;
          }
          final ranges = value['ranges'];
          if (ranges is! List ||
              ranges.length.isOdd ||
              ranges.any((id) => id is! int || id <= 0)) {
            continue;
          }
          var count = 0;
          for (var i = 0; i < ranges.length; i += 2) {
            final int length = ranges[i + 1] - ranges[i] + 1;
            if (length <= 0 || (i > 0 && ranges[i] <= ranges[i - 1])) {
              count = -1;
              break;
            }
            count += length;
          }
          if (count > 0 && count == value['count'] && count <= 5000000) {
            _progress[entry.key] = value;
          }
        }
      }
      onboarded = data['onboarded'] == true;
      mode = ThemeMode.values.firstWhere(
        (m) => m.name == data['theme'],
        orElse: () => ThemeMode.system,
      );
      int? count(Object? n) => n is int && n >= 0 ? n : null;
      sessions = count(data['sessions']) ?? 0;
      if (sessions > 0) {
        moved = count(data['moved']) ?? 0;
        deleted = count(data['deleted']) ?? 0;
        bytes = count(data['bytes']);
        last = SessionSummary.read(data['last']);
        if ((last?.deleted ?? 0) > deleted) last = null;
      }
    } catch (_) {
      /* Missing or malformed preferences use defaults. */
    }
  }

  Future<void> _save() async {
    notifyListeners();
    try {
      saveFailed =
          await channel.invokeMethod<bool>(
            'save',
            jsonEncode({
              'onboarded': onboarded,
              'theme': mode.name,
              'progress': _progress,
              'sessions': sessions,
              'deleted': deleted,
              'moved': moved,
              'bytes': bytes,
              'last': last?.toJson(),
            }),
          ) !=
          true;
    } catch (_) {
      saveFailed = true;
    }
    notifyListeners();
  }

  Future<void> finishOnboarding() {
    onboarded = true;
    return _save();
  }

  Future<void> select(ThemeMode value) {
    mode = value;
    return _save();
  }

  Future<void> reset() {
    moved = sessions = deleted = 0;
    bytes = 0;
    last = null;
    return _save();
  }

  Future<void> record(SessionSummary result, [CleanSession? session]) {
    if (session != null) _checkpoint(session);
    // A retry revises the current session, including its earlier successes.
    final previous = last?.id == result.id ? last : null;
    if (previous == null) sessions++;
    moved += result.moved - (previous?.moved ?? 0);
    deleted += result.deleted - (previous?.deleted ?? 0);
    if (result.deleted > 0 && result.bytes == null) {
      bytes = null;
    } else if (bytes != null) {
      bytes = bytes! + (result.bytes ?? 0) - (previous?.bytes ?? 0);
    }
    last = result;
    return _save();
  }

  static Future<Volume?> storage() async {
    try {
      final values = await channel.invokeListMethod<int>('storage');
      if (values != null &&
          values.length == 2 &&
          values.first > 0 &&
          values.last >= 0 &&
          values.last <= values.first) {
        return Volume(values.first, values.last);
      }
    } catch (_) {
      /* Storage may be unavailable. */
    }
    return null;
  }
}

class Volume {
  const Volume(this.total, this.available);
  final int total, available;
  int get used => total - available;
  double get fraction => used / total;
}
