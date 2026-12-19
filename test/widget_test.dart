
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:huoltovahti/pages/login_page.dart';

void main() {
  testWidgets('HuoltoVahti login page builds', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        title: 'HuoltoVahti',
        debugShowCheckedModeBanner: false,
        home: LoginPage(),
      ),
    );

    await tester.pump();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
