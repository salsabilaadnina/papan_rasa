import 'package:flutter_test/flutter_test.dart';
import 'package:papan_rasa/main.dart';

void main() {
  testWidgets('PapanRasaApp berhasil ditampilkan', (WidgetTester tester) async {
    await tester.pumpWidget(const PapanRasaApp());

    expect(find.byType(PapanRasaApp), findsOneWidget);
  });
}
