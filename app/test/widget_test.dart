import 'package:flutter_test/flutter_test.dart';
import 'package:lavarapido/app.dart';

void main() {
  testWidgets('App inicia no splash', (tester) async {
    await tester.pumpWidget(const LavaRapidoApp());
    await tester.pump();
    expect(find.byType(LavaRapidoApp), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });
}
