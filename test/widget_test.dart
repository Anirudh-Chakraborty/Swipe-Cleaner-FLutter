import 'package:flutter_test/flutter_test.dart';
import 'package:swipe_cleaner/app.dart';

void main() {
  testWidgets('Displays the application name', (tester) async {
    await tester.pumpWidget(const SwipeCleanerApp());
    expect(find.text('Swipe Cleaner'), findsOneWidget);
  });
}
