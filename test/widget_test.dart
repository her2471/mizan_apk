import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_apk/main.dart';

void main() {
  testWidgets('MizanApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MizanApp());
    expect(find.text('Login Mizan'), findsOneWidget);
  });
}
