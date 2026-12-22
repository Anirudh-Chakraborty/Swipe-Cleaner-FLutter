import '../features/cleaner/clean_session.dart';
import '../services/gallery_service.dart';

class SessionSummary {
  final int id, kept, deleted, cancelled, failed, unavailable, moved;
  final String? destination;
  final int skipped, already, collisions, unsupported;
  final DateTime completed;
  final int? bytes;
  int get reviewed =>
      kept +
      deleted +
      cancelled +
      failed +
      unavailable +
      moved +
      skipped +
      already;

  SessionSummary(
    this.id,
    this.completed,
    this.kept,
    this.deleted,
    this.cancelled,
    this.failed,
    this.unavailable,
    this.bytes, {
    this.moved = 0,
    this.skipped = 0,
    this.already = 0,
    this.destination,
    this.collisions = 0,
    this.unsupported = 0,
  });

  factory SessionSummary.fromSession(CleanSession session) => SessionSummary(
    session.sessionId,
    DateTime.now(),
    session.kept,
    session.count(Outcome.deleted),
    session.count(Outcome.cancelled),
    session.count(Outcome.failed) +
        session.count(MoveResult.collision) +
        session.count(MoveResult.unsupported),
    session.count(Outcome.unavailable),
    session.estimate(deleted: true),
    destination: session.destination?.path,
    skipped: session.skipped,
    moved: session.count(MoveResult.moved),
    already: session.count(MoveResult.already),
    collisions: session.count(MoveResult.collision),
    unsupported: session.count(MoveResult.unsupported),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'completed': completed.millisecondsSinceEpoch,
    'kept': kept,
    'deleted': deleted,
    'cancelled': cancelled,
    'failed': failed,
    'unavailable': unavailable,
    'bytes': bytes,
    'moved': moved,
    'destination': destination,
    'skipped': skipped,
    'already': already,
    'collisions': collisions,
    'unsupported': unsupported,
  };

  static SessionSummary? read(Object? value) {
    if (value is! Map) return null;
    int number(String key) {
      final n = value[key];
      if (n is! int || n < 0) throw const FormatException();
      return n;
    }

    try {
      final summary = SessionSummary(
        number('id'),
        DateTime.fromMillisecondsSinceEpoch(number('completed')),
        number('kept'),
        number('deleted'),
        number('cancelled'),
        number('failed'),
        number('unavailable'),
        value['bytes'] == null ? null : number('bytes'),
        moved: number('moved'),
        destination: value['destination'] as String?,
        skipped: value.containsKey('skipped') ? number('skipped') : 0,
        already: value.containsKey('already') ? number('already') : 0,
        collisions: value.containsKey('collisions') ? number('collisions') : 0,
        unsupported: value.containsKey('unsupported')
            ? number('unsupported')
            : 0,
      );
      return summary.id > 0 && summary.bytes != 0 ? summary : null;
    } catch (_) {
      return null;
    }
  }
}

String formatBytes(int bytes) {
  var value = bytes.toDouble();
  var unit = 0;
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  while (value >= 1000 && unit < units.length - 1) {
    value /= 1000;
    unit++;
  }
  return '${value.toStringAsFixed(unit == 0 ? 0 : 2)} ${units[unit]}';
}
