import 'package:flutter/widgets.dart';
import 'package:swipe_cleaner/services/gallery_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swipe_cleaner/app.dart';

class FakeGallery implements GalleryService {
  @override
  Future<Map<int, Outcome>> delete(List<int> ids) async =>
      throw UnsupportedError("Unexpected deletion");
  FakeGallery(this.outcome, {this.total = 7});
  PhotoAccess outcome;
  PhotoAccess current = PhotoAccess.denied;
  int total;
  int reads = 0;
  @override
  Future<PhotoAccess> access({bool request = false}) async {
    if (request) current = outcome;
    return current;
  }

  @override
  Future<GalleryCounts> counts() async {
    reads++;
    if (total < 0) throw StateError('Unavailable');
    return (
      photos: total,
      camera: total,
      screenshots: 0,
      albums: total == 0 ? 0 : 1,
    );
  }

  @override
  Future<void> openSettings() async {}
  @override
  Future<List<GalleryPhoto>> photos({int? beforeId}) async => [];
  @override
  Future<Uint8List?> thumbnail(int id) async => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final inter = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter.ttf'));
    await inter.load();
  });
  for (final narrow in [false, true]) {
    testWidgets(
      narrow
          ? 'Narrow screen with large text'
          : 'Stitch size onboarding and Home',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = narrow
            ? const Size(320, 568)
            : const Size(390, 884);
        addTearDown(tester.view.reset);
        if (narrow) {
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          tester.platformDispatcher.platformBrightnessTestValue =
              Brightness.dark;
          addTearDown(tester.platformDispatcher.clearAllTestValues);
        }
        await tester.pumpWidget(
          SwipeCleanerApp(
            gallery: FakeGallery(
              narrow ? PhotoAccess.limited : PhotoAccess.full,
            ),
          ),
        );
        Future<void> tap(String label) async {
          final target = find.text(label);
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        expect(find.text('Swipe to clean'), findsOneWidget);
        if (!narrow) {
          expect(tester.getTopLeft(find.text('Swipe Cleaner')).dx, 16);
          expect(tester.getCenter(find.text('Continue')).dy, greaterThan(780));
        }
        await tap('Continue');
        expect(find.text('Photo access'), findsOneWidget);
        await tap("Not now");
        expect(find.text('Swipe to clean'), findsOneWidget);
        await tap('Continue');
        await tap('Continue to gallery');
        expect(
          find.text(narrow ? 'Limited photo access' : 'Full photo access'),
          findsOneWidget,
        );
        await tap('Start Cleaning');
        expect(find.text('No photos available'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Previous session'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Continue'), findsOneWidget);
      },
    );
  }

  Future<void> enter(WidgetTester tester, FakeGallery gallery) async {
    await tester.pumpWidget(SwipeCleanerApp(gallery: gallery));
    for (final label in ['Continue', 'Continue to gallery']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('Denial skips reads and retry handles empty selection', (
    tester,
  ) async {
    final gallery = FakeGallery(PhotoAccess.denied, total: 0);
    await enter(tester, gallery);
    expect(find.text('Photo access denied'), findsOneWidget);
    expect(gallery.reads, 0);
    gallery.outcome = PhotoAccess.limited;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('No accessible photos'), findsOneWidget);
    expect(find.text('Manage photo access'), findsOneWidget);
  });

  testWidgets('Read error recovers and revocation clears counts', (
    tester,
  ) async {
    final gallery = FakeGallery(PhotoAccess.full, total: -1);
    await enter(tester, gallery);
    expect(find.text('Could not load photos'), findsOneWidget);
    gallery.total = 37;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('37'), findsWidgets);
    gallery.current = PhotoAccess.denied;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('37'), findsNothing);
    expect(find.text('Photo access denied'), findsOneWidget);
    expect(gallery.reads, 2);
  });
}
