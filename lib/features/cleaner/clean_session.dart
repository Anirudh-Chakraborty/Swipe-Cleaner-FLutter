import "dart:collection";
import 'dart:typed_data';

import '../../services/gallery_service.dart';

enum Choice { delete, keep }

typedef Decision = ({int id, Choice choice});

class CleanSession {
  CleanSession(this.gallery, this.source, this._total);
  final GalleryService gallery;
  final String source;
  int _total;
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
  int get kept => reviewed - marked.length;

  void decide(int id, Choice choice) {
    if (id != current || _closed) return;
    _history.add((id: id, choice: choice));
  }

  void omitUnavailable() {
    if (current != null) {
      _ids.removeAt(reviewed);
      _total--;
    }
  }

  void undo() {
    if (reviewed > 0) _history.removeLast();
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
        if (source == 'All Photos' ||
            photo.album?.toLowerCase() == source.toLowerCase()) {
          matches.add(photo.id);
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
