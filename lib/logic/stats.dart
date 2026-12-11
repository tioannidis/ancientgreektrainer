import 'grading.dart';

class TypeStat {
  int correct;
  int partial;
  int wrong;

  TypeStat({
    this.correct = 0,
    this.partial = 0,
    this.wrong = 0,
  });

  int get total => correct + wrong;

  int get pct => total > 0 ? (correct / total * 100).round() : 0;

  Map<String, dynamic> toJson() => {
        'correct': correct,
        'partial': partial,
        'wrong': wrong,
      };

  factory TypeStat.fromJson(Map<String, dynamic> j) => TypeStat(
        correct: (j['correct'] as num?)?.toInt() ?? 0,
        partial: (j['partial'] as num?)?.toInt() ?? 0,
        wrong: (j['wrong'] as num?)?.toInt() ?? 0,
      );
}

class DayStat {
  int correct;
  int partial;
  int wrong;
  int skipped;

  DayStat({
    this.correct = 0,
    this.partial = 0,
    this.wrong = 0,
    this.skipped = 0,
  });

  int get answers => correct + partial + wrong;

  Map<String, dynamic> toJson() => {
        'correct': correct,
        'partial': partial,
        'wrong': wrong,
        'skipped': skipped,
      };

  factory DayStat.fromJson(Map<String, dynamic> j) => DayStat(
        correct: (j['correct'] as num?)?.toInt() ?? 0,
        partial: (j['partial'] as num?)?.toInt() ?? 0,
        wrong: (j['wrong'] as num?)?.toInt() ?? 0,
        skipped: (j['skipped'] as num?)?.toInt() ?? 0,
      );
}

String dayKey(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)}';
}

class Stats {
  int correct;
  int partial;
  int wrong;
  int streak;
  int bestStreak;
  int skipped;
  Map<String, TypeStat> typeStats;
  Map<String, DayStat> history;

  Stats({
    this.correct = 0,
    this.partial = 0,
    this.wrong = 0,
    this.streak = 0,
    this.bestStreak = 0,
    this.skipped = 0,
    Map<String, TypeStat>? typeStats,
    Map<String, DayStat>? history,
  })  : typeStats = typeStats ?? {},
        history = history ?? {};

  int get total => correct + wrong;

  int get pct => total > 0 ? (correct / total * 100).round() : 0;

  Map<String, dynamic> toJson() => {
        'correct': correct,
        'partial': partial,
        'wrong': wrong,
        'streak': streak,
        'bestStreak': bestStreak,
        'skipped': skipped,
        'typeStats':
            typeStats.map((k, v) => MapEntry(k, v.toJson())),
        'history': history.map((k, v) => MapEntry(k, v.toJson())),
      };

  factory Stats.fromJson(Map<String, dynamic> j) {
    Map<String, TypeStat> parseTypes(dynamic raw) {
      if (raw is! Map) return {};
      return raw.map((k, v) =>
          MapEntry(k as String, TypeStat.fromJson(v as Map<String, dynamic>)));
    }

    Map<String, DayStat> parseHistory(dynamic raw) {
      if (raw is! Map) return {};
      return raw.map((k, v) =>
          MapEntry(k as String, DayStat.fromJson(v as Map<String, dynamic>)));
    }

    return Stats(
      correct: (j['correct'] as num?)?.toInt() ?? 0,
      partial: (j['partial'] as num?)?.toInt() ?? 0,
      wrong: (j['wrong'] as num?)?.toInt() ?? 0,
      streak: (j['streak'] as num?)?.toInt() ?? 0,
      bestStreak: (j['bestStreak'] as num?)?.toInt() ?? 0,
      skipped: (j['skipped'] as num?)?.toInt() ?? 0,
      typeStats: parseTypes(j['typeStats']),
      history: parseHistory(j['history']),
    );
  }
}

void applyGrade(
  Stats stats,
  Map<String, double> errorCounts,
  String lemma,
  String type,
  GradeResult result, {
  DateTime? now,
}) {
  final today = dayKey(now ?? DateTime.now());
  final typeStat =
      stats.typeStats.putIfAbsent(type, () => TypeStat());
  final day = stats.history.putIfAbsent(today, () => DayStat());
  switch (result) {
    case GradeResult.correct:
      stats.correct++;
      stats.streak++;
      if (stats.streak > stats.bestStreak) stats.bestStreak = stats.streak;
      final c = errorCounts[lemma] ?? 0;
      if (c > 0) errorCounts[lemma] = c - 1;
      typeStat.correct++;
      day.correct++;
    case GradeResult.partial:
      stats.partial++;
      stats.streak = 0;
      errorCounts[lemma] = (errorCounts[lemma] ?? 0) + 0.5;
      typeStat.partial++;
      day.partial++;
    case GradeResult.wrong:
      stats.wrong++;
      stats.streak = 0;
      errorCounts[lemma] = (errorCounts[lemma] ?? 0) + 1;
      typeStat.wrong++;
      day.wrong++;
  }
}

void applySkip(Stats stats, {DateTime? now}) {
  stats.skipped++;
  stats.streak = 0;
  final today = dayKey(now ?? DateTime.now());
  stats.history.putIfAbsent(today, () => DayStat()).skipped++;
}
