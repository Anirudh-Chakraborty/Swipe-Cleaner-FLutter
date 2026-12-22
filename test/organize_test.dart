import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:swipe_cleaner/features/cleaner/clean_session.dart';
import 'package:swipe_cleaner/features/cleaner/quick_clean.dart';
import 'package:swipe_cleaner/services/gallery_service.dart';
import 'package:swipe_cleaner/models/session_summary.dart';
import 'package:swipe_cleaner/services/local_state.dart';

import 'quick_clean_test.dart' show Photos;

const folder = (path: 'Pictures/Trip/', create: false);

class Folders extends Photos implements FolderGallery {
  final calls = <List<int>>[];
  final results = <int, PhotoResult>{};
  @override
  Future<List<Album>> albums() async => [];
  @override
  Future<Map<int, PhotoResult>> move(
    List<int> ids,
    Destination destination,
  ) async {
    calls.add(ids);
    return {for (final id in ids) id: results[id] ?? MoveResult.moved};
  }

  @override
  Future<Map<int, Outcome>> delete(List<int> ids) async {
    calls.add(ids);
    return {for (final id in ids) id: Outcome.deleted};
  }
}

void main() {
  late Folders gallery;
  late CleanSession session;
  setUp(() async {
    gallery = Folders();
    session = CleanSession(gallery, 'All Photos', 6, destination: folder);
    await session.loadPage();
  });
  void record(List<Choice> actions) {
    for (final action in actions) {
      session.decide(session.current!, action);
    }
  }

  test('reject unsafe folder names and missing album', () async {
    for (final name in [
      '',
      '..',
      'a/b',
      r'a\b',
      ' test',
      'a.',
      '.hidden',
      'a:b',
    ]) {
      expect(validFolder(name), false);
    }
    expect(validFolder('Trip 2'), true);
    final empty = CleanSession(
      gallery,
      'Missing',
      1,
      albumId: 'missing',
      destination: folder,
    );
    await empty.loadPage();
    expect(empty.total, 0);
  });
  test('four decisions, exclusive queues, undo and removal', () {
    record(Choice.values);
    expect(
      [
        session.kept,
        session.skipped,
        session.moves.length,
        session.queue.length,
        session.remaining,
      ],
      [1, 1, 1, 1, 2],
    );
    expect(session.moves.toSet().intersection(session.queue.toSet()), isEmpty);
    for (var i = 3; i >= 0; i--) {
      session.undo();
      expect(session.reviewed, i);
    }
    record(Choice.values);
    session.restore(session.moves.single);
    session.restore();
    expect(session.kept, 3);
    expect(gallery.calls, isEmpty);
  });
  test(
    'cancellation stops deletion and retry excludes completed moves',
    () async {
      record([Choice.move, Choice.move, Choice.delete]);
      gallery.results[20000] = Outcome.cancelled;
      await session.confirm([19999], []);
      expect(gallery.calls, isEmpty);
      await Future.wait([
        session.confirm([19999], [20001, 20000]),
        session.confirm([19999], [20001, 20000]),
      ]);
      expect(gallery.calls, [
        [20001, 20000],
      ]);
      expect(session.count(Outcome.cancelled), 2);
      final state = LocalState();
      await state.record(SessionSummary.fromSession(session));
      gallery.results.clear();
      await session.confirm([19999], [20000]);
      expect(gallery.calls, [
        [20001, 20000],
        [20000],
        [19999],
      ]);
      final summary = SessionSummary.fromSession(session);
      await state.record(summary);
      await state.record(summary);
      expect(
        [state.moved, state.deleted, state.sessions, state.bytes],
        [2, 1, 1, 1024],
      );
      expect(SessionSummary.read(summary.toJson())!.reviewed, 3);
      final legacy = summary.toJson()
        ..remove('skipped')
        ..remove('already')
        ..remove('destination');
      expect(SessionSummary.read(legacy)!.skipped, 0);
    },
  );
  test(
    'collisions and failures remain pending, unchanged items do not',
    () async {
      record([Choice.move, Choice.move, Choice.move, Choice.skip, Choice.keep]);
      gallery.results.addAll({
        20001: MoveResult.collision,
        20000: MoveResult.already,
        19999: Outcome.failed,
      });
      await session.confirm([], session.moves.toList());
      expect(session.moves, [20001, 19999]);
      final s = SessionSummary.fromSession(session);
      expect(
        [
          s.reviewed,
          s.already,
          s.failed,
          s.collisions,
          s.skipped,
          s.kept,
          s.bytes,
        ],
        [5, 1, 2, 1, 1, 1, null],
      );
    },
  );
  testWidgets(
    'organizer rejects diagonal, resolves four directions and undoes',
    (tester) async {
      tester.view.physicalSize = const Size(390, 884);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: QuickClean(
            gallery: gallery,
            source: 'All Photos',
            total: 6,
            destination: folder,
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final (offset, label) in [
        (const Offset(150, 150), '0 moves'),
        (const Offset(160, 0), '1 move'),
        (const Offset(-160, 0), '1 deletion'),
        (const Offset(0, -160), '1 kept'),
        (const Offset(0, 160), '1 skipped'),
      ]) {
        await tester.timedDrag(
          find.byType(Image),
          offset,
          const Duration(milliseconds: 500),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining(label), findsOneWidget);
        if (offset.dx != offset.dy) {
          await tester.tap(find.text('Undo'));
          await tester.pumpAndSettle();
        }
      }
      expect(gallery.calls, isEmpty);
    },
  );

  testWidgets('large text on narrow mixed review can clear moves and deletes', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 720);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 720),
            textScaler: TextScaler.linear(1.8),
          ),
          child: QuickClean(
            gallery: gallery,
            source: 'All Photos',
            total: 2,
            destination: folder,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      final button = find.text(label);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await tap('Move');
    await tap('Delete');
    await tap('Deselect all');
    await tester.scrollUntilVisible(
      find.text('Deselect all moves'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tap('Deselect all moves');
    await tap('Finish session');
    expect(gallery.calls, isEmpty);
    expect(find.text('Photos kept'), findsOneWidget);
  });
}
