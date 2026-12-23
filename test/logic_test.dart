import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:ancientgreektrainer/l10n/languages.dart';
import 'package:ancientgreektrainer/logic/filters.dart';
import 'package:ancientgreektrainer/logic/grading.dart';
import 'package:ancientgreektrainer/logic/picker.dart';
import 'package:ancientgreektrainer/logic/stats.dart';
import 'package:ancientgreektrainer/models/noun.dart';
import 'package:ancientgreektrainer/settings/app_settings.dart';
import 'package:flutter_test/flutter_test.dart';

NounCatalog loadCatalog() => NounCatalog.fromJson(
      jsonDecode(File('assets/nouns.json').readAsStringSync())
          as Map<String, dynamic>,
    );

void main() {
  final catalog = loadCatalog();

  group('Katalog', () {
    test('lädt 122 Substantive und Artikeltabelle', () {
      expect(catalog.nouns.length, 122);
      expect(catalog.articles.article(GramGender.m, GramNumber.sg, GramCase.nom), 'ὁ');
      expect(catalog.articles.article(GramGender.f, GramNumber.pl, GramCase.dat), 'ταῖς');
      expect(catalog.articles.article(GramGender.n, GramNumber.sg, GramCase.voc), '');
    });

    test('ψυχή hat explizite Formen', () {
      final psy = catalog.nouns.firstWhere((n) => n.lemma == 'ψυχή');
      expect(psy.form(GramNumber.sg, GramCase.gen), 'ψυχῆς');
      expect(psy.form(GramNumber.pl, GramCase.nom), 'ψυχαί');
    });
  });

  group('applyFilters', () {
    test('nur 1. Deklination', () {
      final f = applyFilters(catalog.nouns, {'1'});
      expect(f, isNotEmpty);
      expect(f.every((n) => n.type.startsWith('1_')), isTrue);
    });

    test('leere Auswahl fällt auf alle Wörter zurück', () {
      expect(applyFilters(catalog.nouns, <String>{}).length, 122);
    });

    test('1+3 ohne 2', () {
      final f = applyFilters(catalog.nouns, {'1', '3'});
      expect(f.every((n) => !n.type.startsWith('2_')), isTrue);
    });
  });

  group('pickNext', () {
    test('liefert Frage mit zur Form passender Antwort', () {
      final q = pickNext(
        filtered: catalog.nouns,
        errorCounts: {},
        selectedCases: GramCase.values,
        includeArticle: false,
        catalog: catalog,
        rng: Random(42),
      );
      expect(q.noun.form(q.number, q.gramCase), q.correctAnswer);
    });

    test('Artikel wird außer beim Vokativ vorangestellt', () {
      final rng = Random(7);
      for (var i = 0; i < 100; i++) {
        final q = pickNext(
          filtered: catalog.nouns,
          errorCounts: {},
          selectedCases: GramCase.values,
          includeArticle: true,
          catalog: catalog,
          rng: rng,
        );
        final art = catalog.articles.article(q.noun.gender, q.number, q.gramCase);
        final form = q.noun.form(q.number, q.gramCase);
        if (q.gramCase == GramCase.voc) {
          expect(q.correctAnswer, form);
        } else if (art != null && art.isNotEmpty) {
          expect(q.correctAnswer, '$art $form');
        }
      }
    });

    test('Fehlergewichtung: Wort mit 5 Fehlern ca. 6x häufiger', () {
      final errors = <String, double>{};
      errors[catalog.nouns.first.lemma] = 5;
      final counts = <String, int>{};
      final rng = Random(1);
      const n = 4000;
      for (var i = 0; i < n; i++) {
        final q = pickNext(
          filtered: catalog.nouns,
          errorCounts: errors,
          selectedCases: [GramCase.nom],
          includeArticle: false,
          catalog: catalog,
          rng: rng,
        );
        counts[q.noun.lemma] = (counts[q.noun.lemma] ?? 0) + 1;
      }
      final share = counts[catalog.nouns.first.lemma]! / n;
      expect(share, greaterThan(0.04));
      expect(share, lessThan(0.06));
    });

    test('nie dasselbe Wort zweimal direkt hintereinander (bei pool > 1)', () {
      final rng = Random(3);
      Noun? prev;
      for (var i = 0; i < 200; i++) {
        final q = pickNext(
          filtered: catalog.nouns,
          errorCounts: {},
          selectedCases: [GramCase.nom],
          includeArticle: false,
          catalog: catalog,
          currentNoun: prev,
          rng: rng,
        );
        expect(identical(q.noun, prev), isFalse);
        prev = q.noun;
      }
    });
  });

  group('Multiple Choice', () {
    test('liefert 4 eindeutige Optionen inkl. korrekter Antwort', () {
      final rng = Random(11);
      for (var i = 0; i < 100; i++) {
        final q = pickNext(
          filtered: catalog.nouns,
          errorCounts: {},
          selectedCases: GramCase.values,
          includeArticle: false,
          catalog: catalog,
          rng: rng,
        );
        final options = buildChoices(q,
            catalog: catalog, includeArticle: false, rng: rng);
        expect(options.length, 4);
        expect(options.toSet().length, 4);
        expect(options, contains(q.correctAnswer));
        // Keine fremden Wörter: alle Optionen sind Formen desselben Lemmas.
        final lemmaForms = {
          for (final n in GramNumber.values)
            for (final c in GramCase.values) q.noun.form(n, c),
        };
        for (final o in options) {
          expect(lemmaForms, contains(o));
        }
      }
    });

    test('alle Lemmas/Formen liefern 4 Optionen nur aus dem eigenen Paradigma', () {
      final rng = Random(5);
      for (final noun in catalog.nouns) {
        final lemmaForms = {
          for (final n in GramNumber.values)
            for (final c in GramCase.values) noun.form(n, c),
        };
        for (final number in GramNumber.values) {
          for (final gramCase in GramCase.values) {
            final form = noun.form(number, gramCase);
            if (form == null || form.isEmpty) continue;
            for (final includeArticle in [false, true]) {
              final art = includeArticle && gramCase != GramCase.voc
                  ? catalog.articles.article(noun.gender, number, gramCase)
                  : null;
              final correct =
                  (art != null && art.isNotEmpty) ? '$art $form' : form;
              final options = buildChoices(
                Question(
                  noun: noun,
                  gramCase: gramCase,
                  number: number,
                  correctAnswer: correct,
                ),
                catalog: catalog,
                includeArticle: includeArticle,
                rng: rng,
              );
              expect(options.length, 4,
                  reason: '${noun.lemma} $number $gramCase Artikel=$includeArticle');
              expect(options, contains(correct));
              for (final o in options) {
                final base =
                    o.contains(' ') ? o.split(' ').skip(1).join(' ') : o;
                expect(lemmaForms, contains(base),
                    reason: 'fremde Form $o bei ${noun.lemma}');
              }
            }
          }
        }
      }
    });

    test('alle Distraktoren vom selben Lemma (keine fremden Wörter)', () {
      final psy = catalog.nouns.firstWhere((n) => n.lemma == 'ψυχή');
      final options = buildChoices(
        Question(
          noun: psy,
          gramCase: GramCase.gen,
          number: GramNumber.sg,
          correctAnswer: 'ψυχῆς',
        ),
        catalog: catalog,
        includeArticle: false,
        rng: Random(42),
      );
      expect(options.length, 4);
      expect(options, contains('ψυχῆς'));
      final sameLemmaForms = {
        for (final n in GramNumber.values)
          for (final c in GramCase.values) psy.form(n, c),
      };
      final fromSameLemma = options
          .where((o) => o != 'ψυχῆς' && sameLemmaForms.contains(o))
          .length;
      expect(fromSameLemma, 3);
    });

    test('mit Artikel tragen alle Optionen (außer Vokativ) einen Artikel', () {
      final psy = catalog.nouns.firstWhere((n) => n.lemma == 'ψυχή');
      final gen = buildChoices(
        Question(
          noun: psy,
          gramCase: GramCase.gen,
          number: GramNumber.sg,
          correctAnswer: 'τῆς ψυχῆς',
        ),
        catalog: catalog,
        includeArticle: true,
        rng: Random(1),
      );
      expect(gen.length, 4);
      // Jede Option trägt einen Artikel (zum eigenen Kasus/Numerus passend).
      expect(gen.every((o) => o.contains(' ')), isTrue);
      expect(gen, contains('τῆς ψυχῆς'));

      final voc = buildChoices(
        Question(
          noun: psy,
          gramCase: GramCase.voc,
          number: GramNumber.sg,
          correctAnswer: 'ψυχή',
        ),
        catalog: catalog,
        includeArticle: true,
        rng: Random(1),
      );
      expect(voc.length, 4);
      expect(voc.every((o) => !o.contains(' ')), isTrue);
    });

    test('Fallback mit Mini-Katalog liefert trotzdem 4 Optionen', () {
      final psy = catalog.nouns.firstWhere((n) => n.lemma == 'ψυχή');
      final mini =
          NounCatalog(nouns: [psy], articles: catalog.articles);
      final options = buildChoices(
        Question(
          noun: psy,
          gramCase: GramCase.gen,
          number: GramNumber.sg,
          correctAnswer: 'ψυχῆς',
        ),
        catalog: mini,
        includeArticle: false,
        rng: Random(3),
      );
      expect(options.length, 4);
      expect(options.toSet().length, 4);
      expect(options, contains('ψυχῆς'));
    });
  });

  group('Umgekehrter Modus', () {
    test('validCombos: ἔργον (Nom. Sg.) = Nom/Akk/Vok Sg.', () {
      final ergon = catalog.nouns.firstWhere((n) => n.lemma == 'ἔργον');
      expect(
        validCombos(ergon, GramNumber.sg, GramCase.nom),
        [
          (GramNumber.sg, GramCase.nom),
          (GramNumber.sg, GramCase.acc),
          (GramNumber.sg, GramCase.voc),
        ],
      );
    });

    test('validCombos: ψυχή (Nom. Sg.) = Nom/Vok Sg.', () {
      final psy = catalog.nouns.firstWhere((n) => n.lemma == 'ψυχή');
      expect(
        validCombos(psy, GramNumber.sg, GramCase.nom),
        [(GramNumber.sg, GramCase.nom), (GramNumber.sg, GramCase.voc)],
      );
    });

    test('validCombos: eindeutige Form hat genau eine Kombination', () {
      final psy = catalog.nouns.firstWhere((n) => n.lemma == 'ψυχή');
      expect(validCombos(psy, GramNumber.sg, GramCase.gen),
          [(GramNumber.sg, GramCase.gen)]);
      expect(validCombos(psy, GramNumber.pl, GramCase.dat),
          [(GramNumber.pl, GramCase.dat)]);
    });

    test('gradeReverse: Vok. Pl. gilt für λόγοι als richtig', () {
      final logos = catalog.nouns.firstWhere((n) => n.lemma == 'λόγος');
      expect(
        gradeReverse(logos, GramNumber.pl, GramCase.nom,
            GramNumber.pl, GramCase.voc, GramGender.m),
        GradeResult.correct,
      );
      expect(
        gradeReverse(logos, GramNumber.pl, GramCase.nom,
            GramNumber.pl, GramCase.dat, GramGender.m),
        GradeResult.wrong,
      );
    });

    test('gradeReverse: falsches Genus ist falsch', () {
      final logos = catalog.nouns.firstWhere((n) => n.lemma == 'λόγος');
      expect(
        gradeReverse(logos, GramNumber.pl, GramCase.nom,
            GramNumber.pl, GramCase.nom, GramGender.f),
        GradeResult.wrong,
      );
    });
  });

  group('settings', () {
    test('Sprache ist standardmäßig System und wird gespeichert', () {
      final s = AppSettings();
      expect(s.language, systemLanguageCode);
      expect(s.locale, isNull);

      s.language = 'en';
      final back = AppSettings.fromJson(s.toJson());
      expect(back.language, 'en');
      expect(back.locale?.languageCode, 'en');
    });

    test('unbekannte Sprache fällt auf System zurück', () {
      final back = AppSettings.fromJson({'language': 'fr'});
      expect(back.language, systemLanguageCode);
      expect(back.locale, isNull);
    });

    test('reverseMode ist standardmäßig aus und wird gespeichert', () {
      final fresh = AppSettings.fromJson(<String, dynamic>{});
      expect(fresh.reverseMode, isFalse);
      final s = AppSettings()..reverseMode = true;
      expect(AppSettings.fromJson(s.toJson()).reverseMode, isTrue);
    });

    test('multipleChoice ist standardmäßig aus und wird gespeichert', () {
      final fresh = AppSettings.fromJson(<String, dynamic>{});
      expect(fresh.multipleChoice, isFalse);
      final s = AppSettings()..multipleChoice = true;
      expect(AppSettings.fromJson(s.toJson()).multipleChoice, isTrue);
    });
  });

  group('stats', () {
    test('applyGrade und applySkip', () {
      final s = Stats();
      final e = <String, double>{};
      applyGrade(s, e, 'ψυχή', '1_eta', GradeResult.correct);
      expect(s.correct, 1);
      expect(s.streak, 1);
      expect(s.bestStreak, 1);
      expect(e.containsKey('ψυχή'), isFalse);
      applyGrade(s, e, 'ψυχή', '1_eta', GradeResult.wrong);
      expect(s.wrong, 1);
      expect(s.streak, 0);
      expect(e['ψυχή'], 1.0);
      applyGrade(s, e, 'ψυχή', '1_eta', GradeResult.partial);
      expect(s.partial, 1);
      expect(e['ψυχή'], 1.5);
      applyGrade(s, e, 'ψυχή', '1_eta', GradeResult.correct);
      expect(e['ψυχή'], 0.5);
      expect(s.bestStreak, 1);
      applySkip(s);
      expect(s.skipped, 1);
      expect(s.streak, 0);
      expect(s.pct, 67);
    });

    test('applyGrade zählt pro Deklinationstyp mit', () {
      final s = Stats();
      final e = <String, double>{};
      applyGrade(s, e, 'ψυχή', '1_eta', GradeResult.correct);
      applyGrade(s, e, 'ψυχή', '1_eta', GradeResult.correct);
      applyGrade(s, e, 'ψυχή', '1_eta', GradeResult.wrong);
      applyGrade(s, e, 'λόγος', '2_masc', GradeResult.correct);
      expect(s.typeStats['1_eta']!.correct, 2);
      expect(s.typeStats['1_eta']!.wrong, 1);
      expect(s.typeStats['1_eta']!.pct, 67);
      expect(s.typeStats['2_masc']!.correct, 1);
      expect(s.typeStats['2_masc']!.pct, 100);
    });

    test('applyGrade und applySkip schreiben Tageszähler', () {
      final s = Stats();
      final e = <String, double>{};
      final now = DateTime(2026, 12, 9);
      applyGrade(s, e, 'ψυχή', '1_eta', GradeResult.correct, now: now);
      applyGrade(s, e, 'ψυχή', '1_eta', GradeResult.wrong, now: now);
      applySkip(s, now: now);
      final day = s.history['2026-12-09']!;
      expect(day.correct, 1);
      expect(day.wrong, 1);
      expect(day.skipped, 1);
      expect(day.answers, 2);
      // Anderer Tag bekommt einen eigenen Eintrag
      applyGrade(s, e, 'ψυχή', '1_eta', GradeResult.correct,
          now: DateTime(2026, 12, 8));
      expect(s.history['2026-12-08']!.correct, 1);
      expect(s.history.length, 2);
    });

    test('Stats-JSON rundet sich', () {
      final s = Stats(correct: 2, wrong: 1, streak: 0, bestStreak: 3, skipped: 1, partial: 1);
      final back = Stats.fromJson(s.toJson());
      expect(back.correct, 2);
      expect(back.bestStreak, 3);
      expect(back.pct, 67);
    });

    test('Stats-JSON mit typeStats und history rundet sich', () {
      final s = Stats();
      applyGrade(s, <String, double>{}, 'ψυχή', '1_eta', GradeResult.correct,
          now: DateTime(2026, 12, 9));
      applyGrade(s, <String, double>{}, 'ψυχή', '1_eta', GradeResult.partial,
          now: DateTime(2026, 12, 9));
      final back = Stats.fromJson(s.toJson());
      expect(back.typeStats['1_eta']!.correct, 1);
      expect(back.typeStats['1_eta']!.partial, 1);
      expect(back.history['2026-12-09']!.answers, 2);
    });

    test('altes Stats-JSON ohne typeStats/history bleibt kompatibel', () {
      final back = Stats.fromJson({
        'correct': 5,
        'wrong': 2,
        'streak': 3,
        'bestStreak': 4,
        'skipped': 0,
      });
      expect(back.correct, 5);
      expect(back.typeStats, isEmpty);
      expect(back.history, isEmpty);
    });
  });
}
