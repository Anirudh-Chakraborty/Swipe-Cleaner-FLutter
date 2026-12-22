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

enum Outcome { deleted, failed, cancelled, unavailable }

abstract interface class GalleryService {
  Future<Map<int, Outcome>> delete(List<int> ids);
  Future<PhotoAccess> access({bool request = false});
  Future<void> openSettings();
  Future<GalleryCounts> counts();
  // Newest IDs first. Continue with the last ID from the previous page.
  Future<List<GalleryPhoto>> photos({int? beforeId});
  Future<Uint8List?> thumbnail(int id);
}

class AndroidGallery implements GalleryService {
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
