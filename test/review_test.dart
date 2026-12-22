import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:swipe_cleaner/features/cleaner/clean_session.dart';
import 'package:swipe_cleaner/features/home/home_screen.dart';
import 'package:swipe_cleaner/features/review/review_screen.dart';
import 'package:swipe_cleaner/services/gallery_service.dart';

import 'quick_clean_test.dart' show Photos;

class Gallery extends Photos {
  final calls = <List<int>>[];
  Map<int, Outcome> answer = {};
  @override
  Future<Map<int, Outcome>> delete(List<int> ids) async {
    calls.add(ids);
    return answer;
  }
}

void main() {
  late Gallery gallery;
  late CleanSession session;
  setUp(() async {
    gallery = Gallery();
    session = CleanSession(gallery, 'All Photos', 5);
    await session.loadPage();
    for (var i = 0; i < 5; i++) {
      session.decide(session.current!, i == 4 ? Choice.keep : Choice.delete);
    }
  });
  test('reject kept, duplicate and stale selections', () async {
    final ids = session.queue.toList();
    expect(ids, [20001, 20000, 19999, 19998]);
    await session.confirm([...ids, 19997]);
    await session.confirm([...ids, ids.first]);
    session.restore(ids.first);
    await session.confirm(ids);
    expect(session.kept, 2);
    session.restore();
    await session.confirm([]);
    expect(session.queue, isEmpty);
    expect(gallery.calls, isEmpty);
  });
  test('freeze, reconcile and retry only unresolved photos', () async {
    final ids = session.queue.toList();
    gallery.answer = {
      20001: Outcome.deleted,
      20000: Outcome.unavailable,
      19999: Outcome.cancelled,
      19998: Outcome.failed,
    };
    final first = session.confirm(ids);
    session.undo();
    session.restore();
    await session.confirm(ids);
    await first;
    expect(gallery.calls, [ids]);
    for (final value in Outcome.values) {
      expect(session.count(value), 1);
    }
    expect(session.queue, [19999, 19998]);
    gallery.answer = {19999: Outcome.deleted, 19998: Outcome.deleted};
    await session.confirm(session.queue.toList());
    expect(gallery.calls.last, [19999, 19998]);
    expect(session.estimate(deleted: true), 3072);
    expect(session.kept, 1);
    expect(session.reviewed, 5);
    expect(session.queue, isEmpty);
  });
  test('revocation and missing replies fail safely', () async {
    gallery.current = PhotoAccess.denied;
    await session.confirm(session.queue.toList());
    expect(gallery.calls, isEmpty);
    expect(session.count(Outcome.failed), 4);
    gallery.current = PhotoAccess.full;
    await session.confirm(session.queue.toList());
    expect(session.count(Outcome.failed), 4);
  });
  Future<void> tap(WidgetTester t, String label) async {
    final target = find.text(label);
    await t.ensureVisible(target);
    await t.tap(target);
    await t.pumpAndSettle();
  }

  testWidgets('restore, cancel confirmation and finish empty review', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 884);
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: ReviewScreen(session: session, onResume: () {}, onDiscard: () {}),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Restore photo').first);
    await t.pumpAndSettle();
    await tap(t, 'Delete 3 photos');
    await tap(t, 'Cancel');
    expect(session.queue.length, 3);
    await tap(t, 'Deselect all');
    await tap(t, 'Finish session');
    expect(find.text('Session results'), findsOneWidget);
    expect(gallery.calls, isEmpty);
  });
  testWidgets('verified result returns to refreshed dashboard', (t) async {
    gallery.total = 2;
    gallery.answer = {20001: Outcome.deleted};
    await t.pumpWidget(MaterialApp(home: HomeScreen(gallery: gallery)));
    await t.pumpAndSettle();
    for (final label in [
      'Start Cleaning',
      'Delete',
      'Keep',
      'Delete 1 photo',
      'Delete permanently',
    ]) {
      await tap(t, label);
    }
    expect(gallery.calls, [
      [20001],
    ]);
    gallery.total = 1;
    await tap(t, 'Return to Home');
    expect(gallery.reads, 2);
  });
}
