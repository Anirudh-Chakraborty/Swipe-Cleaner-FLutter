import 'package:flutter/services.dart';

enum PhotoAccess { denied, limited, full }

typedef GalleryCounts = ({int photos, int camera, int screenshots, int albums});
typedef GalleryPhoto = ({
  int id,
  int width,
  int? bytes,
  int height,
  String? albumId,
  String? album,
});

sealed class PhotoResult {}

enum MoveResult implements PhotoResult {
  moved,
  already,
  collision,
  unsupported,
}

enum Outcome implements PhotoResult { deleted, failed, cancelled, unavailable }

abstract interface class GalleryService {
  Future<Map<int, Outcome>> delete(List<int> ids);
  Future<PhotoAccess> access({bool request = false});
  Future<void> openSettings();
  Future<GalleryCounts> counts();
  // Newest IDs first. Continue with the last ID from the previous page.
  Future<List<GalleryPhoto>> photos({int? beforeId});
  Future<Uint8List?> thumbnail(int id);
}

typedef Album = ({String id, String path, int count, bool writable});
typedef Destination = ({String path, bool create});
bool validFolder(String name) =>
    name.isNotEmpty &&
    name == name.trim() &&
    !name.startsWith('.') &&
    !name.endsWith('.') &&
    name.length <= 64 &&
    !RegExp(r'[\\/:*?"<>|\x00-\x1f\x7f]').hasMatch(name);

abstract interface class FolderGallery implements GalleryService {
  Future<List<Album>> albums();
  Future<Map<int, PhotoResult>> move(List<int> ids, Destination destination);
}

class AndroidGallery implements FolderGallery {
  @override
  Future<List<Album>> albums() async {
    final rows = await _channel.invokeListMethod<Map>('albums');
    return [
      for (final row in rows!)
        (
          id: row['id'] as String,
          path: row['path'] as String,
          count: row['count'] as int,
          writable: row['writable'] as bool,
        ),
    ];
  }

  @override
  Future<Map<int, PhotoResult>> move(
    List<int> ids,
    Destination destination,
  ) async {
    final data = await _channel.invokeMapMethod<int, String>('move', {
      'ids': ids,
      'path': destination.path,
      'create': destination.create,
    });
    return {
      for (final id in ids)
        id: switch (data?[id]) {
          'moved' => MoveResult.moved,
          'already' => MoveResult.already,
          'unsupported' => MoveResult.unsupported,
          'collision' => MoveResult.collision,
          'cancelled' => Outcome.cancelled,
          'unavailable' => Outcome.unavailable,
          _ => Outcome.failed,
        },
    };
  }

  const AndroidGallery();
  @override
  Future<Map<int, Outcome>> delete(List<int> ids) async {
    final data = await _channel.invokeMapMethod<int, String>("delete", ids);
    return {
      for (final id in ids) id: Outcome.values.byName(data?[id] ?? "failed"),
    };
  }

  static const _channel = MethodChannel('swipe_cleaner/gallery');

  @override
  Future<PhotoAccess> access({bool request = false}) async {
    final state = await _channel.invokeMethod<String>(
      request ? 'request' : 'access',
    );
    return PhotoAccess.values.byName(state!);
  }

  @override
  Future<void> openSettings() => _channel.invokeMethod<void>('settings');

  @override
  Future<GalleryCounts> counts() async {
    final data = (await _channel.invokeMapMethod<String, int>('counts'))!;
    return (
      photos: data['photos']!,
      camera: data['camera']!,
      screenshots: data['screenshots']!,
      albums: data['albums']!,
    );
  }

  @override
  Future<List<GalleryPhoto>> photos({int? beforeId}) async {
    final rows = await _channel.invokeListMethod<Map<Object?, Object?>>(
      'photos',
      beforeId,
    );
    return [
      for (final row in rows!)
        (
          id: row['id'] as int,
          width: row['width'] as int,
          bytes: row["bytes"] as int?,
          height: row['height'] as int,
          albumId: row['albumId'] as String?,
          album: row['album'] as String?,
        ),
    ];
  }

  @override
  Future<Uint8List?> thumbnail(int id) =>
      _channel.invokeMethod<Uint8List>('thumbnail', id);
}
