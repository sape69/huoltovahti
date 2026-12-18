import 'package:flutter_test/flutter_test.dart';
import 'package:huoltovahti/main.dart';

void main() {
  testWidgets('HuoltoVahti dashboard starts in Finnish', (tester) async {
    await tester.pumpWidget(const HuoltoVahtiApp());

    expect(find.text('HuoltoVahti'), findsOneWidget);
    expect(find.text('Hyvää päivää!'), findsOneWidget);
    expect(find.text('Seuraavat huollot'), findsOneWidget);
  });
}