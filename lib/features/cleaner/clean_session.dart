import 'package:flutter/foundation.dart' show listEquals;

import "dart:collection";
import 'dart:typed_data';
import 'dart:convert';

import '../../services/gallery_service.dart';

enum Choice { delete, keep, move, skip }

typedef Decision = ({int id, Choice choice});

class CleanSession {
  final sessionId = DateTime.now().microsecondsSinceEpoch;
  CleanSession(
    this.gallery,
    this.source,
    this._total, {
    this.destination,
    this.albumId,
  });
  final Destination? destination;
  final String? albumId;
  bool get organizing => destination != null;
  final GalleryService gallery;
  final String source;
  int _total;
  String get checkpointKey => jsonEncode([
    organizing ? 'organize' : 'quick',
    albumId,
    albumId == null ? source : null,
    destination?.path.toLowerCase(),
  ]);
  Set<int> previouslyReviewed = const {};
  Iterable<int> get resolvedIds sync* {
    for (final decision in _history) {
      final result = outcome(decision.id);
      if (decision.choice == Choice.keep ||
          result == Outcome.deleted ||
          result == MoveResult.moved ||
          result == MoveResult.already) {
        yield decision.id;
      }
    }
  }

  final _ids = <int>[];
  final _history = <Decision>[];
  final _previews = <int, Future<Uint8List?>>{};
  int? _before;
  int _request = 0;
  bool _closed = false;
  int get total => _total;
  int get reviewed => _history.length;
  int get remaining => total - reviewed;
  double get progress => total == 0 ? 0 : reviewed / total;
  int? get current => reviewed < _ids.length ? _ids[reviewed] : null;
  Iterable<Decision> get history => UnmodifiableListView(_history);
  Iterable<int> get marked =>
      _history.where((d) => d.choice == Choice.delete).map((d) => d.id);
  int get kept => _history.where((d) => d.choice == Choice.keep).length;
  int get skipped => _history.where((d) => d.choice == Choice.skip).length;
  Iterable<int> get moves => _history
      .where(
        (d) =>
            d.choice == Choice.move &&
            !const [
              MoveResult.moved,
              MoveResult.already,
              Outcome.unavailable,
            ].contains(_results[d.id]),
      )
      .map((d) => d.id);
  PhotoResult? outcome(int id) => _results[id];
  final _sizes = <int, int>{};
  final _results = <int, PhotoResult>{};
  bool submitting = false;
  bool get applied => _results.isNotEmpty;
  int count(PhotoResult value) =>
      _results.values.where((item) => item == value).length;
  Iterable<int> get queue => marked.where(
    (id) =>
        _results[id] != Outcome.deleted && _results[id] != Outcome.unavailable,
  );
  int? estimate({bool deleted = false}) {
    var total = 0;
    for (final id
        in deleted
            ? _results.keys.where((id) => _results[id] == Outcome.deleted)
            : queue) {
      final size = _sizes[id];
      if (size == null || size <= 0) return null;
      total += size;
    }
    return total > 0 ? total : null;
  }

  void restore([int? photo, Choice action = Choice.delete]) {
    if (submitting || _closed) return;
    final selected =
        (photo != null
                ? queue.followedBy(moves)
                : action == Choice.move
                ? moves
                : queue)
            .toSet();
    for (var i = 0; i < _history.length; i++) {
      final id = _history[i].id;
      if ((photo == null || photo == id) && selected.contains(id)) {
        _history[i] = (id: id, choice: Choice.keep);
        _results.remove(id);
      }
    }
  }

  Future<void> confirm(
    List<int> reviewedIds, [
    List<int> reviewedMoves = const [],
  ]) async {
    if (submitting ||
        _closed ||
        (reviewedIds.isEmpty && reviewedMoves.isEmpty)) {
      return;
    }
    final ids = List<int>.unmodifiable(queue.toSet());
    if (!listEquals(ids, reviewedIds) || ids.any((id) => id <= 0)) return;
    final moving = List<int>.unmodifiable(moves);
    if (!listEquals(moving, reviewedMoves) || moving.any((id) => id <= 0)) {
      return;
    }
    submitting = true;
    var startedDeletes = false;
    try {
      if (await gallery.access() == PhotoAccess.denied || _closed) {
        throw StateError('Access lost');
      }
      if (moving.isNotEmpty) {
        final results = await (gallery as FolderGallery).move(
          moving,
          destination!,
        );
        for (final id in moving) {
          _results[id] = results[id] ?? Outcome.failed;
        }
        if (_closed || results.containsValue(Outcome.cancelled)) {
          for (final id in ids) {
            _results[id] = Outcome.cancelled;
          }
          return;
        }
      }
      if (ids.isEmpty) return;
      startedDeletes = true;
      final data = await gallery.delete(ids);
      for (final id in ids) {
        _results[id] = data[id] ?? Outcome.failed;
      }
    } catch (_) {
      if (!startedDeletes) {
        for (final id in moving) {
          _results[id] = Outcome.failed;
        }
      }
      for (final id in ids) {
        _results[id] = Outcome.failed;
      }
    } finally {
      submitting = false;
    }
  }

  void decide(int id, Choice choice) {
    if (id != current || submitting || applied || _closed) return;
    if (!organizing && (choice == Choice.skip || choice == Choice.move)) return;
    _history.add((id: id, choice: choice));
  }

  void omitUnavailable() {
    if (current != null) {
      _ids.removeAt(reviewed);
      _total--;
    }
  }

  void undo() {
    if (!submitting && !applied && reviewed > 0) _history.removeLast();
  }

  void close() {
    _closed = true;
    clearCache();
  }

  void clearCache() {
    _request++;
    _previews.clear();
  }

  // Advance only by descending ID, even when a page has no matching album.
  Future<void> loadPage() async {
    final request = ++_request;
    while (!_closed && current == null && remaining > 0) {
      final page = await gallery.photos(beforeId: _before);
      if (_closed || request != _request) return;
      if (page.isEmpty) {
        _total = _ids.length;
        return;
      }
      var cursor = _before;
      final matches = <int>[];
      for (final photo in page) {
        if (cursor != null && photo.id >= cursor) {
          throw StateError('Invalid page order');
        }
        cursor = photo.id;
        if (albumId != null
            ? photo.albumId == albumId
            : source == 'All Photos' ||
                  photo.album?.toLowerCase() == source.toLowerCase()) {
          if (previouslyReviewed.contains(photo.id)) {
            if (_total > _ids.length + matches.length) _total--;
            continue;
          }
          matches.add(photo.id);
          _sizes[photo.id] = photo.bytes ?? 0;
        }
      }
      _before = cursor;
      _ids.addAll(matches.take(total - _ids.length));
    }
  }

  Future<Uint8List?> _read(int id) async {
    try {
      return await gallery.thumbnail(id);
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List?> preview() {
    final window = _ids.skip(reviewed).take(3).toList();
    _previews.removeWhere((id, _) => !window.contains(id));
    for (final id in window) {
      _previews.putIfAbsent(id, () => _read(id));
    }
    return _previews[window.first]!;
  }
}
