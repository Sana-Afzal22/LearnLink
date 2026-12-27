
import 'package:flutter_test/flutter_test.dart';
import 'package:learnlink_app/main.dart';

void main() {
  testWidgets('LearnLink app starts successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const LearnLinkApp());

    expect(find.text('LearnLink'), findsOneWidget);
  });
}
