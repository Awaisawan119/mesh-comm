import 'package:flutter_test/flutter_test.dart';
import 'package:ibms/main.dart';

void main() {
  testWidgets('relay demo renders node panels and send controls',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MeshDemoPage());

    expect(find.text('Node 1'), findsWidgets);
    expect(find.text('Node 2'), findsWidgets);
    expect(find.text('Node 3'), findsWidgets);
    expect(find.text('Node 4'), findsWidgets);
    expect(find.text('Send 1 -> 4'), findsOneWidget);
  });
}
