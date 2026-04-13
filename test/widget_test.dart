import 'package:flutter_test/flutter_test.dart';
import 'package:alarm_tool_flutter/main.dart';

void main() {
  testWidgets('App renders without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const AionWatcherApp());
    expect(find.text('Aion Captcha Watcher'), findsOneWidget);
  });
}
