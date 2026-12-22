import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:swipe_cleaner/features/cleaner/clean_session.dart';
import 'package:swipe_cleaner/features/cleaner/quick_clean.dart';
import 'package:swipe_cleaner/services/gallery_service.dart';
import 'package:swipe_cleaner/services/local_state.dart';
import 'package:swipe_cleaner/models/session_summary.dart';

import 'organize_test.dart' show Folders, folder;

class Library extends Folders {
  List<int> ids = [9, 8, 7, 6, 5, 4];
  @override
  Future<List<GalleryPhoto>> photos({int? beforeId}) async {
    pages++;
    return [
      for (final id
          in ids.where((id) => beforeId == null || id < beforeId).take(60))
        (id: id, width: 1, height: 1, bytes: 1, album: 'Camera', albumId: 'a'),
    ];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Library gallery;
  late LocalState local;
  late String disk;
  CleanSession deck({
    Destination? target,
    String? album,
    String source = 'All Photos',
  }) => CleanSession(
    gallery,
    source,
    gallery.ids.length,
    albumId: album,
    destination: target,
  );
  Future<CleanSession> resume() async {
    final s = deck();
    s.previouslyReviewed = local.reviewedIds(s.checkpointKey);
    await s.loadPage();
    return s;
  }

  setUp(() async {
    gallery = Library();
    local = LocalState();
    disk = '';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(LocalState.channel, (call) async {
          if (call.method == 'save') {
            disk = call.arguments as String;
            return true;
          }
          return ['1', disk];
        });
    final s = deck();
    await s.loadPage();
    for (int i = 0; i < 4; i++) {
      s.decide(s.current!, Choice.keep);
    }
    await local.record(SessionSummary.fromSession(s), s);
  });
  test(
    'four keeps survive restart, deletions, limited access and new arrivals',
    () async {
      expect((await resume()).current, 5);
      local = LocalState();
      await local.load();
      expect((await resume()).current, 5);
      gallery.ids = [8, 6, 5, 4];
      expect((await resume()).current, 5);
      gallery.ids = [4];
      expect((await resume()).current, 4);
      gallery.ids = [10, 8, 6, 5, 4];
      expect((await resume()).current, 10);
    },
  );
  test(
    'independent albums, modes, destinations, scoped reset and clear',
    () async {
      final a = deck(target: folder, album: 'a');
      await a.loadPage();
      a.decide(9, Choice.keep);
      await local.savePosition(a);
      for (final other in [
        deck(target: folder, album: 'b'),
        deck(target: folder),
        deck(source: 'Camera'),
        deck(source: 'Screenshots'),
        deck(target: (path: 'Pictures/X/', create: true), album: 'a'),
      ]) {
        expect(local.reviewedCount(other.checkpointKey), 0);
      }
      await local.clearProgress(deck().checkpointKey);
      expect((await resume()).current, 9);
      expect(local.reviewedCount(a.checkpointKey), 1);
      await local.clearProgress();
      local = LocalState();
      await local.load();
      expect(local.reviewedCount(a.checkpointKey), 0);
      expect(local.sessions, 1);
    },
  );
  test('undo, skip, pending and unsuccessful changes stay eligible', () async {
    final s = deck(target: folder);
    await s.loadPage();
    for (final action in [
      Choice.keep,
      Choice.skip,
      Choice.move,
      Choice.move,
      Choice.move,
      Choice.keep,
    ]) {
      s.decide(s.current!, action);
    }
    s.undo();
    await local.savePosition(s);
    expect(local.reviewedIds(s.checkpointKey), {9});
    gallery.results.addAll({6: Outcome.failed, 5: Outcome.cancelled});
    await s.confirm([], [7, 6, 5]);
    await local.record(SessionSummary.fromSession(s), s);
    expect(local.reviewedIds(s.checkpointKey), {9, 7});
    expect(gallery.calls.length, 1);
  });
  test(
    '100000 photos use compact storage and bounded preview requests',
    () async {
      gallery.ids = List.generate(100000, (i) => 100000 - i);
      final s = deck();
      for (int i = 0; i < 99999; i++) {
        await s.loadPage();
        s.decide(s.current!, Choice.keep);
      }
      await local.savePosition(s);
      expect(disk.length, lessThan(2000));
      final next = await resume();
      expect(next.current, 1);
      await next.preview();
      expect(gallery.requests, [1]);
    },
  );
  for (final fresh in [true, false]) {
    testWidgets('prompt, revoked access and start fresh = $fresh', (
      tester,
    ) async {
      gallery.current = PhotoAccess.denied;
      await tester.pumpWidget(
        LocalScope(
          notifier: local,
          child: MaterialApp(
            home: QuickClean(gallery: gallery, source: 'All Photos', total: 6),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Previously reviewed: 4'), findsOneWidget);
      await tester.tap(
        find.text(fresh ? 'Start Fresh' : 'Continue where you left off'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Photo access revoked'), findsOneWidget);
      expect(gallery.requests, isEmpty);
      gallery.current = PhotoAccess.limited;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(gallery.requests.first, fresh ? 9 : 5);
      expect(gallery.calls, isEmpty);
    });
  }
}
