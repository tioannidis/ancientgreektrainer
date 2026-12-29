import 'dart:convert';
import 'dart:io';

import 'package:ancientgreektrainer/main.dart';
import 'package:ancientgreektrainer/models/noun.dart';
import 'package:ancientgreektrainer/storage/prefs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

NounCatalog loadCatalog() => NounCatalog.fromJson(
      jsonDecode(File('assets/nouns.json').readAsStringSync())
          as Map<String, dynamic>,
    );

Future<TrainerApp> buildApp(
    {String language = 'de', bool reverse = false, bool mc = false}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final service = PrefsService(prefs);
  return TrainerApp(
    service: service,
    settings: service.loadSettings()
      ..language = language
      ..reverseMode = reverse
      ..multipleChoice = mc,
    catalog: loadCatalog(),
    appVersion: '1.0.0',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Quiz-Screen rendert Titel, Eingabe und Prüfen-Button', (tester) async {
    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();
    expect(find.text('Deklinationstrainer'), findsOneWidget);
    expect(find.textContaining('v1.0.0'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Prüfen'), findsOneWidget);
    expect(find.text('Überspringen »'), findsOneWidget);
  });

  testWidgets('falsche Eingabe zeigt Feedback, dann nächstes Wort', (tester) async {
    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.ensureVisible(find.text('Prüfen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Prüfen'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Leider falsch'), findsOneWidget);
    expect(find.text('Nächstes Wort →'), findsOneWidget);
    await tester.ensureVisible(find.text('Nächstes Wort →'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nächstes Wort →'));
    await tester.pumpAndSettle();
    expect(find.text('Prüfen'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('Statistik-Detail: Tap auf Stats-Bar öffnet Sheet', (tester) async {
    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.ensureVisible(find.text('Prüfen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Prüfen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Richtig'));
    await tester.pumpAndSettle();
    expect(find.text('Statistik im Detail'), findsOneWidget);
    expect(find.text('Pro Deklinationstyp'), findsOneWidget);
    expect(find.text('Verlauf · letzte 30 Tage'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Statistik im Detail'), findsNothing);
  });

  testWidgets('Einstellungen: Artikel-Toggle und Theme-Wechsel', (tester) async {
    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    expect(find.text('Einstellungen'), findsOneWidget);
    expect(find.text('Artikel mit abfragen'), findsOneWidget);
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hell'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Deklinationstrainer'), findsOneWidget);
  });

  testWidgets('Systemsprache ist die Vorauswahl', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(await buildApp(language: 'system'));
    await tester.pumpAndSettle();
    expect(find.text('Declension Trainer'), findsOneWidget);
    expect(find.text('Check'), findsOneWidget);
  });

  testWidgets('Englische Lokalisierung', (tester) async {
    await tester.pumpWidget(await buildApp(language: 'en'));
    await tester.pumpAndSettle();
    expect(find.text('Declension Trainer'), findsOneWidget);
    expect(find.text('Check'), findsOneWidget);
    expect(find.text('Skip »'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    expect(find.text('Ask for article'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Language'),
      200,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    await tester.ensureVisible(find.text('Light'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);
  });

  testWidgets('Umgekehrter Modus: Form per Chips bestimmen', (tester) async {
    await tester.pumpWidget(await buildApp(reverse: true));
    await tester.pumpAndSettle();
    expect(find.textContaining('Bestimme Kasus'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byIcon(Icons.swap_horiz), findsOneWidget);
    await tester.tap(find.text('Nom.'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Singular'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('maskulin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Prüfen'));
    await tester.pumpAndSettle();
    expect(find.text('Nächstes Wort →'), findsOneWidget);
    expect(find.text('Prüfen'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Nächstes Wort →'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Nächstes Wort →'));
    await tester.pumpAndSettle();
    expect(find.text('Prüfen'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('Umgekehrter Modus per Icon in der Übungskarte umschalten', (tester) async {
    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    await tester.tap(find.byIcon(Icons.swap_horiz));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.textContaining('Bestimme Kasus'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.swap_horiz));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('Multiple Choice: vier Optionen, Tap zeigt Feedback und weiter', (tester) async {
    await tester.pumpWidget(await buildApp(mc: true));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Prüfen'), findsNothing);
    expect(find.byType(OutlinedButton), findsNWidgets(4));

    await tester.tap(find.byType(OutlinedButton).first);
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            w.data != null &&
            (w.data!.contains('Richtig!') || w.data!.contains('Leider falsch')),
      ),
      findsOneWidget,
    );
    expect(find.text('Nächstes Wort →'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Nächstes Wort →'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Nächstes Wort →'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(OutlinedButton), findsNWidgets(4));
  });

  testWidgets('Einstellungen: Multiple-Choice-Schalter wird angezeigt', (tester) async {
    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Multiple Choice'),
      200,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Multiple Choice'), findsOneWidget);
    expect(find.text('Richtige Form aus vier Optionen wählen'), findsOneWidget);
  });

  testWidgets('Statistik zurücksetzen verlangt Bestätigung', (tester) async {
    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Statistik zurücksetzen'),
      200,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.ensureVisible(find.text('Statistik zurücksetzen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Statistik zurücksetzen'));
    await tester.pumpAndSettle();
    expect(find.text('Statistik zurücksetzen?'), findsOneWidget);
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();
    expect(find.text('Statistik zurücksetzen?'), findsNothing);
  });

  testWidgets('Wortschatz: Paradigma-Tabelle über ExpansionTile', (tester) async {
    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu_book));
    await tester.pumpAndSettle();
    expect(find.text('Wortschatz'), findsOneWidget);
    await tester.tap(find.text('ἡ ψυχή'));
    await tester.pumpAndSettle();
    expect(find.text('Nom.'), findsWidgets);
    expect(find.text('τῇ ψυχῇ'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Deklinationstrainer'), findsOneWidget);
  });

  testWidgets('Wortschatz-Suche: Form ohne Akzent findet Wort', (tester) async {
    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu_book));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ψυχαις');
    await tester.pumpAndSettle();
    expect(find.text('ἡ ψυχή'), findsOneWidget);
    expect(find.text('ἡ ἀρχή'), findsNothing);
    await tester.enterText(find.byType(TextField), 'xyzq');
    await tester.pumpAndSettle();
    expect(find.text('Keine Treffer'), findsOneWidget);
  });
}
