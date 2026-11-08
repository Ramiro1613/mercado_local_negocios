import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_ml/main.dart';

void main() {
  testWidgets('abre la aplicación', (tester) async {
    await tester.pumpWidget(const NegociosApp());
    expect(find.text('Preparando Negocios'), findsOneWidget);
  });
}
