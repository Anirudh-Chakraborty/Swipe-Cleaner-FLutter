import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swipe_cleaner/app.dart';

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
          : 'Stitch size onboarding and Home preview',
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
        await tester.pumpWidget(const SwipeCleanerApp());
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
        expect(find.textContaining('Preview only'), findsOneWidget);
        await tap("Don't allow");
        expect(find.text('Swipe to clean'), findsOneWidget);
        await tap('Continue');
        await tap(narrow ? 'Allow limited access' : 'Allow all');
        expect(find.text('Preview · Sample data'), findsOneWidget);
        await tap('Start Cleaning');
        expect(find.textContaining('unavailable'), findsOneWidget);
        await tester.ensureVisible(find.text('Previous session'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Continue'), findsOneWidget);
      },
    );
  }
}
