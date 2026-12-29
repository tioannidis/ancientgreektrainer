import 'noun.dart';

enum VerbTense { present, imperfect, future, aorist }

extension VerbTenseX on VerbTense {
  String get id => name;

  static VerbTense fromId(String id) => VerbTense.values
      .firstWhere((e) => e.name == id, orElse: () => VerbTense.present);
}

enum VerbVoice { active, middlePassive, middle, passive }

extension VerbVoiceX on VerbVoice {
  String get id => name;

  static VerbVoice fromId(String id) => VerbVoice.values
      .firstWhere((e) => e.name == id, orElse: () => VerbVoice.active);
}

enum VerbMood { indicative, subjunctive, imperative }

extension VerbMoodX on VerbMood {
  String get id => name;

  static VerbMood fromId(String id) => VerbMood.values
      .firstWhere((e) => e.name == id, orElse: () => VerbMood.indicative);
}

/// Eine finite Verbform (Endung/Pronomen-Kombination) eines Verbs.
class VerbCell {
  final VerbTense tense;
  final VerbVoice voice;
  final VerbMood mood;
  final GramNumber number;
  final int person;
  final String form;

  const VerbCell({
    required this.tense,
    required this.voice,
    required this.mood,
    required this.number,
    required this.person,
    required this.form,
  });

  /// Eindeutiger Schlüssel, z. B. `λύω|aorist.active.indicative.sg.1`
  /// (wird zusammen mit dem Lemma als Fehler-/Statistik-Schlüssel genutzt).
  String get cellKey =>
      '${tense.id}.${voice.id}.${mood.id}.${number.name}.$person';

  @override
  String toString() => 'VerbCell($cellKey=$form)';
}

class Verb {
  final String lemma;
  final String type;
  final Map<String, String> meanings;
  final Map<VerbTense, Map<VerbVoice, Map<VerbMood, Map<String, String>>>>
      _finite;
  final Map<String, String> _infinitives;
  final Map<String, String> _participles;
  late final List<VerbCell> cells;

  Verb({
    required this.lemma,
    required this.type,
    required this.meanings,
    required Map<VerbTense, Map<VerbVoice, Map<VerbMood, Map<String, String>>>>
        finite,
    Map<String, String> infinitives = const {},
    Map<String, String> participles = const {},
  })  : _finite = finite,
        _infinitives = infinitives,
        _participles = participles {
    cells = [
      for (final tenseEntry in _finite.entries)
        for (final voiceEntry in tenseEntry.value.entries)
          for (final moodEntry in voiceEntry.value.entries)
            for (final e in moodEntry.value.entries)
              VerbCell(
                tense: tenseEntry.key,
                voice: voiceEntry.key,
                mood: moodEntry.key,
                number: GramNumber.values.firstWhere(
                    (n) => n.name == e.key.split('.').first),
                person: int.parse(e.key.split('.')[1]),
                form: e.value,
              ),
    ];
  }

  String? formAt(VerbTense tense, VerbVoice voice, VerbMood mood,
          GramNumber number, int person) =>
      _finite[tense]?[voice]?[mood]?['${number.name}.$person'];

  String? infinitiveAt(VerbTense tense, VerbVoice voice) =>
      _infinitives['${tense.id}.${voice.id}'];

  /// Partizip Nominativ Singular, z. B. für Geschlecht `GramGender.m`.
  String? participleAt(VerbTense tense, VerbVoice voice, GramGender gender) =>
      _participles['${tense.id}.${voice.id}.${gender.id}'];

  bool hasTense(VerbTense tense) => _finite.containsKey(tense);

  Set<VerbVoice> voicesFor(VerbTense tense) =>
      _finite[tense]?.keys.toSet() ?? {};

  String meaningFor(String languageCode) =>
      meanings[languageCode] ??
      meanings['en'] ??
      (meanings.isEmpty ? '' : meanings.values.first);

  factory Verb.fromJson(Map<String, dynamic> json) {
    final finite = <VerbTense,
        Map<VerbVoice, Map<VerbMood, Map<String, String>>>>{};
    final infinitives = <String, String>{};
    final participles = <String, String>{};
    final rawForms = (json['forms'] as Map<String, dynamic>?) ?? {};
    for (final tenseEntry in rawForms.entries) {
      final tense = VerbTenseX.fromId(tenseEntry.key);
      final byVoice = tenseEntry.value as Map<String, dynamic>;
      for (final voiceEntry in byVoice.entries) {
        final voice = VerbVoiceX.fromId(voiceEntry.key);
        final byMood = voiceEntry.value as Map<String, dynamic>;
        for (final moodEntry in byMood.entries) {
          if (moodEntry.key == 'infinitive') {
            infinitives['${tense.id}.${voice.id}'] =
                moodEntry.value as String;
          } else if (moodEntry.key == 'participle') {
            final nom = (moodEntry.value as Map<String, dynamic>)['nom']
                as Map<String, dynamic>;
            final sg = nom['sg'] as Map<String, dynamic>;
            for (final g in sg.entries) {
              participles['${tense.id}.${voice.id}.${g.key}'] =
                  g.value as String;
            }
          } else {
            final mood = VerbMoodX.fromId(moodEntry.key);
            final byNumber = moodEntry.value as Map<String, dynamic>;
            final flat = <String, String>{};
            for (final numberEntry in byNumber.entries) {
              final byPerson =
                  numberEntry.value as Map<String, dynamic>;
              for (final p in byPerson.entries) {
                flat['${numberEntry.key}.${p.key}'] = p.value as String;
              }
            }
            finite
                .putIfAbsent(tense, () => {})
                .putIfAbsent(voice, () => {})[mood] = flat;
          }
        }
      }
    }
    return Verb(
      lemma: json['lemma'] as String,
      type: json['type'] as String? ?? '',
      meanings: Verb._parseMeanings(json),
      finite: finite,
      infinitives: infinitives,
      participles: participles,
    );
  }

  static Map<String, String> _parseMeanings(Map<String, dynamic> json) {
    final raw = json['meanings'] ?? json['meaning'];
    if (raw is Map) {
      return raw.map((key, value) => MapEntry(key as String, value as String));
    }
    if (raw is String) return {'de': raw};
    return const {};
  }
}

class VerbCatalog {
  final List<Verb> verbs;

  const VerbCatalog({required this.verbs});

  factory VerbCatalog.fromJson(Map<String, dynamic> json) {
    final verbs = ((json['verbs'] as List<dynamic>?) ?? [])
        .map((e) => Verb.fromJson(e as Map<String, dynamic>))
        .toList();
    return VerbCatalog(verbs: verbs);
  }
}
