import 'dart:math';

import '../models/noun.dart';
import 'grading.dart';

class Question {
  final Noun noun;
  final GramCase gramCase;
  final GramNumber number;
  final String correctAnswer;

  const Question({
    required this.noun,
    required this.gramCase,
    required this.number,
    required this.correctAnswer,
  });
}

Question pickNext({
  required List<Noun> filtered,
  required Map<String, double> errorCounts,
  required List<GramCase> selectedCases,
  required bool includeArticle,
  required NounCatalog catalog,
  Noun? currentNoun,
  Random? rng,
}) {
  if (filtered.isEmpty) {
    throw ArgumentError('filtered must not be empty');
  }
  final r = rng ?? Random();
  final pool = <Noun>[];
  for (final n in filtered) {
    final errors = errorCounts[n.lemma] ?? 0;
    final weight = 1 + (errors < 5 ? errors : 5);
    for (var i = 0; i < weight; i++) {
      pool.add(n);
    }
  }
  var attempts = 0;
  Noun noun;
  do {
    noun = pool[r.nextInt(pool.length)];
    attempts++;
  } while (identical(noun, currentNoun) && pool.length > 1 && attempts < 10);

  for (var guard = 0; guard < 50; guard++) {
    final gramCase = selectedCases[r.nextInt(selectedCases.length)];
    final number = r.nextBool() ? GramNumber.sg : GramNumber.pl;
    final form = noun.form(number, gramCase);
    if (form == null || form.isEmpty) continue;
    final answer = _withArticle(noun, number, gramCase, form,
        includeArticle: includeArticle, catalog: catalog);
    return Question(
      noun: noun,
      gramCase: gramCase,
      number: number,
      correctAnswer: answer,
    );
  }
  throw StateError('no valid form found for noun $noun');
}

String _withArticle(
    Noun noun, GramNumber number, GramCase gramCase, String form,
    {required bool includeArticle, required NounCatalog catalog}) {
  if (!includeArticle || gramCase == GramCase.voc) return form;
  final art = catalog.articles.article(noun.gender, number, gramCase);
  return (art != null && art.isNotEmpty) ? '$art $form' : form;
}

/// Baut die Antwortoptionen für den Multiple-Choice-Modus: die korrekte
/// Antwort plus drei Distraktoren — ausschließlich andere Formen desselben
/// Lemmas (anderer Kasus/Numerus). Optionen sind eindeutig; nur wenn es im
/// eigenen Paradigma nicht genug eindeutige Formen gibt, werden auch
/// nur-akzentgleiche Formen desselben Lemmas als Distraktoren zugelassen.
List<String> buildChoices(
  Question q, {
  required NounCatalog catalog,
  required bool includeArticle,
  Random? rng,
}) {
  final r = rng ?? Random();
  final correct = q.correctAnswer;
  final correctStripped = stripAccents(correct);
  final seen = <String>{correct};
  final distractors = <String>[];

  // Einheitliche Formatierung aller Optionen nach der Ziel-Form:
  // mit Artikel (außer Vokativ-Ziel), sonst durchweg ohne.
  final withArticle = includeArticle && q.gramCase != GramCase.voc;

  String formatted(GramNumber number, GramCase gramCase) {
    final form = q.noun.form(number, gramCase);
    if (form == null || form.isEmpty) return '';
    return _withArticle(q.noun, number, gramCase, form,
        includeArticle: withArticle, catalog: catalog);
  }

  void takeFrom(List<String> pool, int max, {required bool allowAccentTwin}) {
    var taken = 0;
    for (final s in pool) {
      if (taken >= max || distractors.length >= 3) break;
      if (seen.contains(s)) continue;
      if (!allowAccentTwin && stripAccents(s) == correctStripped) continue;
      // Vokativ-Formen tragen nie einen Artikel -> im Artikel-Modus überspringen.
      if (withArticle && !s.contains(' ')) continue;
      seen.add(s);
      distractors.add(s);
      taken++;
    }
  }

  final sameLemma = [
    for (final n in GramNumber.values)
      for (final c in GramCase.values)
        if (n != q.number || c != q.gramCase) formatted(n, c),
  ].where((s) => s.isNotEmpty).toSet().toList()
    ..shuffle(r);

  takeFrom(sameLemma, 3, allowAccentTwin: false);
  takeFrom(sameLemma, 3 - distractors.length, allowAccentTwin: true);

  return [correct, ...distractors]..shuffle(r);
}

List<(GramNumber, GramCase)> validCombos(
    Noun noun, GramNumber number, GramCase gramCase) {
  final target = noun.form(number, gramCase);
  if (target == null || target.isEmpty) return const [];
  return [
    for (final n in GramNumber.values)
      for (final c in GramCase.values)
        if (noun.form(n, c) == target) (n, c),
  ];
}

GradeResult gradeReverse(
  Noun noun,
  GramNumber number,
  GramCase gramCase,
  GramNumber chosenNumber,
  GramCase chosenCase,
  GramGender chosenGender,
) {
  if (chosenGender != noun.gender) return GradeResult.wrong;
  for (final (n, c) in validCombos(noun, number, gramCase)) {
    if (n == chosenNumber && c == chosenCase) return GradeResult.correct;
  }
  return GradeResult.wrong;
}
