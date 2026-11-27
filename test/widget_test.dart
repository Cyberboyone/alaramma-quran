import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:alaramma_quran/screens/home_screen.dart';

void main() {
  testWidgets('Home screen shows the Quran header and surah list',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pump();

    expect(find.text('Alaramma Usman Birnin Kebbi'), findsOneWidget);
    expect(find.text('1. Al-Fatihah'), findsOneWidget);
    expect(find.text('114. An-Nas'), findsOneWidget);
  });
}
