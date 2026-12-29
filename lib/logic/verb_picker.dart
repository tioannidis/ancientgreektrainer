import 'dart:math';

import '../models/verb.dart';

class VerbQuestion {
  final Verb verb;
  final VerbCell cell;

  const VerbQuestion({required this.verb, required this.cell});

  String get correctAnswer => cell.form;

  /// Fehler-Schlüssel für Statistik/Fehlergewichtung (Lemma + Zelle).
  String get errorKey => '${verb.lemma}|${cell.cellKey}';
}

/// Wählt die nächste Verb-Zelle fehlergewichtet aus (wie der Nomen-Picker):
/// Zellen mit vielen Fehlern kommen häufiger dran.
/// [tenses]/[voices] filtern den Pool; leer = alle.
VerbQuestion pickVerbQuestion({
  required List<Verb> verbs,
  required Map<String, double> errorCounts,
  Set<VerbTense> tenses = const {},
  Set<VerbVoice> voices = const {},
  String? currentErrorKey,
  Random? rng,
}) {
  final r = rng ?? Random();
  final pool = <(Verb, VerbCell)>[];
  for (final verb in verbs) {
    for (final cell in verb.cells) {
      if (tenses.isNotEmpty && !tenses.contains(cell.tense)) continue;
      if (voices.isNotEmpty && !voices.contains(cell.voice)) continue;
      final errors = errorCounts['${verb.lemma}|${cell.cellKey}'] ?? 0;
      final weight = 1 + (errors < 5 ? errors.floor() : 5);
      for (var i = 0; i < weight; i++) {
        pool.add((verb, cell));
      }
    }
  }
  if (pool.isEmpty) {
    throw ArgumentError('no verb cells match the current filters');
  }
  (Verb, VerbCell) picked;
  var attempts = 0;
  do {
    picked = pool[r.nextInt(pool.length)];
    attempts++;
  } while (pool.length > 1 &&
      attempts < 10 &&
      '${picked.$1.lemma}|${picked.$2.cellKey}' == currentErrorKey);
  return VerbQuestion(verb: picked.$1, cell: picked.$2);
}
