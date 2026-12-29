import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:ancientgreektrainer/main.dart';
import 'package:ancientgreektrainer/models/noun.dart';
import 'package:ancientgreektrainer/models/verb.dart';
import 'package:ancientgreektrainer/logic/verb_picker.dart';
import 'package:ancientgreektrainer/storage/prefs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

VerbCatalog _sampleCatalog() => VerbCatalog.fromJson({
      'meta': {'version': 'test'},
      'verbs': [
        {
          'lemma': 'λύω',
          'type': 'omega',
          'meanings': {'de': 'lösen', 'en': 'loosen'},
          'forms': {
            'present': {
              'active': {
                'indicative': {
                  'sg': {'1': 'λύω', '2': 'λύεις', '3': 'λύει'},
                  'pl': {'1': 'λύομεν', '2': 'λύετε', '3': 'λύουσι'},
                },
                'infinitive': 'λύειν',
                'participle': {
                  'nom': {
                    'sg': {'m': 'λύων', 'f': 'λύουσα', 'n': 'λῦον'},
                  },
                },
              },
              'middlePassive': {
                'indicative': {
                  'sg': {'1': 'λύομαι', '2': 'λύῃ', '3': 'λύεται'},
                },
              },
            },
            'aorist': {
              'active': {
                'indicative': {
                  'sg': {'1': 'ἔλυσα', '2': 'ἔλυσας', '3': 'ἔλυσε'},
                },
              },
              'passive': {
                'indicative': {
                  'sg': {'1': 'ἐλύθην'},
                },
              },
            },
          },
        },
      ],
    });

void main() {
  group('Verb-Modell', () {
    test('parst finite Formen, Infinitive und Partizipien', () {
      final verb = _sampleCatalog().verbs.single;
      expect(
        verb.formAt(VerbTense.present, VerbVoice.active, VerbMood.indicative,
            GramNumber.pl, 3),
        'λύουσι',
      );
      expect(
        verb.formAt(VerbTense.aorist, VerbVoice.passive, VerbMood.indicative,
            GramNumber.sg, 1),
        'ἐλύθην',
      );
      expect(verb.infinitiveAt(VerbTense.present, VerbVoice.active), 'λύειν');
      expect(
        verb.participleAt(VerbTense.present, VerbVoice.active, GramGender.f),
        'λύουσα',
      );
      expect(verb.meaningFor('de'), 'lösen');
      expect(verb.meaningFor('fr'), 'loosen'); // Fallback auf en
      expect(verb.cells.length, 13);
    });
  });

  group('Verb-Picker', () {
    test('filtert nach Tempus und Stimme', () {
      final catalog = _sampleCatalog();
      final q = pickVerbQuestion(
        verbs: catalog.verbs,
        errorCounts: const {},
        tenses: {VerbTense.aorist},
        voices: {VerbVoice.passive},
        rng: Random(42),
      );
      expect(q.cell.tense, VerbTense.aorist);
      expect(q.cell.voice, VerbVoice.passive);
      expect(q.correctAnswer, 'ἐλύθην');
    });

    test('wirft bei leerem Filter-Pool', () {
      final catalog = _sampleCatalog();
      expect(
        () => pickVerbQuestion(
          verbs: catalog.verbs,
          errorCounts: const {},
          tenses: {VerbTense.future},
        ),
        throwsArgumentError,
      );
    });
  });

  NounCatalog loadNouns() => NounCatalog.fromJson(
        jsonDecode(File('assets/nouns.json').readAsStringSync())
            as Map<String, dynamic>,
      );

  VerbCatalog loadVerbs() => VerbCatalog.fromJson(
        jsonDecode(File('assets/verbs.json').readAsStringSync())
            as Map<String, dynamic>,
      );

  testWidgets('Verben-Tab: Quiz rendert, falsche Eingabe zeigt Feedback und Paradigma',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final service = PrefsService(prefs);
    await tester.pumpWidget(TrainerApp(
      service: service,
      settings: service.loadSettings()..language = 'de',
      catalog: loadNouns(),
      verbCatalog: loadVerbs(),
      appVersion: '1.0.0',
    ));
    await tester.pumpAndSettle();

    // Start bleibt das Substantiv-Quiz.
    expect(find.text('Deklinationstrainer'), findsOneWidget);
    expect(find.text('Verben'), findsOneWidget);

    await tester.tap(find.text('Verben'));
    await tester.pumpAndSettle();

    expect(find.text('Verbkonjugation'), findsOneWidget);
    expect(find.text('Prüfen'), findsOneWidget);
    expect(find.text('Tempus'), findsOneWidget);
    expect(find.text('Stimme'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'xyz');
    await tester.ensureVisible(find.text('Prüfen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Prüfen'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Leider falsch'), findsOneWidget);
    expect(find.text('Nächste Form →'), findsOneWidget);

    await tester.ensureVisible(find.text('Vollständiges Paradigma'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vollständiges Paradigma'));
    await tester.pumpAndSettle();
    expect(find.text('Aorist'), findsWidgets);
    expect(find.textContaining('Inf.'), findsWidgets);
  });
}
