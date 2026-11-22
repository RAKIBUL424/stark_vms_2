import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/main.dart';

void main() {
  testWidgets('StarkVmsApp loads login screen smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const StarkVmsApp(
      initialToken: null,
      initialDarkMode: false,
    ));
    await tester.pumpAndSettle();

    expect(find.text('STARK VMS'), findsOneWidget);
    expect(find.text('Sign In'), findsWidgets);
  });
}
