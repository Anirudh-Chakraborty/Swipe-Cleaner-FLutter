import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:swipe_cleaner/app.dart';
import 'package:swipe_cleaner/services/local_state.dart';
import 'package:swipe_cleaner/services/gallery_service.dart';
import 'package:swipe_cleaner/features/cleaner/clean_session.dart';
import 'package:swipe_cleaner/models/session_summary.dart';

import 'review_test.dart' show Gallery;
import 'widget_test.dart' show FakeGallery;

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  String? saved;
  List<int>? volume;
  setUp(() {
    saved = null;
    volume = null;
    messenger.setMockMethodCallHandler(LocalState.channel, (call) async {
      switch (call.method) {
        case 'preferences':
          return ['1.0', saved];
        case 'save':
          saved = call.arguments as String;
          return true;
        case 'storage':
          return volume;
        default:
          throw StateError('Unexpected native request');
      }
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(LocalState.channel, null));
  Future<LocalState> restart() async {
    final state = LocalState();
    await state.load();
    return state;
  }

  test('verified outcomes persist and retries amend one session', () async {
    final gallery = Gallery()
      ..answer = {
        20001: Outcome.deleted,
        20000: Outcome.cancelled,
        19999: Outcome.unavailable,
      };
    final session = CleanSession(gallery, 'All Photos', 5);
    await session.loadPage();
    for (var i = 0; i < 5; i++) {
      session.decide(session.current!, i == 4 ? Choice.keep : Choice.delete);
    }
    await session.confirm(session.queue.toList());
    final result = SessionSummary.fromSession(session);
    final state = LocalState();
    await state.record(result);
    await state.record(result);
    final loaded = await restart();
    final s = loaded.last!;
    expect(
      [
        loaded.sessions,
        s.reviewed,
        s.kept,
        s.deleted,
        s.cancelled,
        s.failed,
        s.unavailable,
        s.bytes,
      ],
      [1, 5, 1, 1, 1, 1, 1, 1024],
    );
    gallery.answer = {20000: Outcome.deleted, 19998: Outcome.deleted};
    await session.confirm(session.queue.toList());
    expect(gallery.calls.last, [20000, 19998]);
    await loaded.record(SessionSummary.fromSession(session));
    final after = await restart();
    expect([after.sessions, after.deleted, after.bytes], [1, 3, 3072]);
    expect(saved, isNot(contains('20001:')));
  });
  test('missing and malformed data recover safely', () async {
    for (final value in [
      null,
      '{',
      '{"theme":"bad","sessions":-1}',
      '{"sessions":1,"last":{"id":"x"}}',
    ]) {
      saved = value;
      final state = await restart();
      expect(state.last, isNull);
      expect(state.mode, ThemeMode.system);
      expect(state.onboarded, isFalse);
    }
  });
  test(
    'storage handles missing and invalid samples and decimal units',
    () async {
      expect(await LocalState.storage(), isNull);
      volume = [1, 2];
      expect(await LocalState.storage(), isNull);
      volume = [4000000000, 1000000000];
      final v = (await LocalState.storage())!;
      expect(formatBytes(v.used), '3.00 GB');
      expect(v.fraction, .75);
    },
  );
  testWidgets('onboarding persists and denied access is not requested again', (
    t,
  ) async {
    final state = await restart();
    final gallery = FakeGallery(PhotoAccess.full);
    await t.pumpWidget(SwipeCleanerApp(state: state, gallery: gallery));
    for (final label in ['Continue', 'Continue to gallery']) {
      await t.ensureVisible(find.text(label));
      await t.pumpAndSettle();
      await t.tap(find.text(label));
      await t.pumpAndSettle();
    }
    gallery.current = PhotoAccess.denied;
    await t.pumpWidget(
      SwipeCleanerApp(
        key: UniqueKey(),
        state: await restart(),
        gallery: gallery,
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Photo access denied'), findsOneWidget);
    expect(find.text('Continue'), findsNothing);
    expect(find.text('Storage information unavailable'), findsOneWidget);
  });
  for (final narrow in [false, true]) {
    testWidgets(
      'read-only history, appearance and confirmed reset narrow=$narrow',
      (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = narrow
            ? const Size(320, 568)
            : const Size(390, 884);
        addTearDown(t.view.reset);
        if (narrow) {
          t.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(t.platformDispatcher.clearAllTestValues);
        }
        final state = LocalState();
        await state.finishOnboarding();
        await state.select(narrow ? ThemeMode.dark : ThemeMode.light);
        await state.record(
          SessionSummary(1, DateTime(2026), 1, 2, 1, 1, 0, 2048),
        );
        final gallery = Gallery();
        await t.pumpWidget(SwipeCleanerApp(state: state, gallery: gallery));
        await t.pumpAndSettle();
        Future<void> tap(Finder f) async {
          await t.ensureVisible(f);
          await t.pumpAndSettle();
          await t.tap(f);
          await t.pumpAndSettle();
        }

        await tap(find.text('5 photos reviewed · 2 deleted'));
        expect(find.textContaining('Review unresolved'), findsNothing);
        expect(find.text('Start Another Session'), findsNothing);
        await tap(find.text('Return to Home'));
        expect(state.sessions, 1);
        await tap(find.byTooltip('Settings'));
        for (final mode in ThemeMode.values) {
          await tap(
            find.text(mode.name[0].toUpperCase() + mode.name.substring(1)),
          );
          expect(
            t.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
            mode,
          );
          expect((await restart()).mode, mode);
        }
        await tap(find.text('Reset session statistics'));
        await tap(find.text('Cancel'));
        expect(state.sessions, 1);
        await tap(find.text('Reset session statistics'));
        await tap(find.text('Reset'));
        final reset = await restart();
        expect(
          [
            reset.last,
            reset.sessions,
            reset.deleted,
            reset.bytes,
            reset.onboarded,
            reset.mode,
          ],
          [null, 0, 0, 0, true, ThemeMode.dark],
        );
        expect(gallery.calls, isEmpty);
        expect(t.takeException(), isNull);
      },
    );
  }
}
