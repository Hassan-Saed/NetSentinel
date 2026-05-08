import 'package:flutter_test/flutter_test.dart';
import 'package:net_sentinel_mobile/main.dart';

void main() {
  testWidgets('shows connection form', (tester) async {
    await tester.pumpWidget(const NetSentinelApp());

    expect(find.text('NetSentinel'), findsOneWidget);
    expect(find.text('Server IP address'), findsOneWidget);
    expect(find.text('Port'), findsOneWidget);
    expect(find.text('CONNECT'), findsOneWidget);
  });
}
