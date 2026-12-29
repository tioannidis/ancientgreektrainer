import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../l10n/grammar_labels.dart';
import '../models/noun.dart';
import '../models/verb.dart';
import '../theme/app_theme.dart';

/// Zeigt das vollständige Paradigma eines Verbs als Bottom-Sheet
/// (Tempus-Umschalter, Tabellen je Stimme/Modus, Infinitiv und Partizip).
Future<void> showVerbParadigmSheet(
  BuildContext context,
  Verb verb, {
  VerbTense? initialTense,
  String? highlightCellKey,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder: (context, scrollController) => ListView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          VerbParadigmTable(
            verb: verb,
            initialTense: initialTense,
            highlightCellKey: highlightCellKey,
          ),
        ],
      ),
    ),
  );
}

class VerbParadigmTable extends StatefulWidget {
  final Verb verb;
  final VerbTense? initialTense;
  final String? highlightCellKey;

  const VerbParadigmTable({
    super.key,
    required this.verb,
    this.initialTense,
    this.highlightCellKey,
  });

  @override
  State<VerbParadigmTable> createState() => _VerbParadigmTableState();
}

class _VerbParadigmTableState extends State<VerbParadigmTable> {
  late VerbTense _tense;

  @override
  void initState() {
    super.initState();
    final available = [
      for (final t in VerbTense.values)
        if (widget.verb.hasTense(t))
          t,
    ];
    _tense = widget.initialTense != null &&
            available.contains(widget.initialTense)
        ? widget.initialTense!
        : (available.isNotEmpty ? available.first : VerbTense.present);
  }

  Widget _cell(String? form, bool highlight, Color highlightColor,
      {bool header = false}) {
    return Container(
      color: highlight ? highlightColor.withValues(alpha: 0.18) : null,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Text(
        form ?? '—',
        style: TextStyle(
          fontWeight: highlight || header ? FontWeight.bold : null,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _moodTable(AppLocalizations l10n, VerbVoice voice, VerbMood mood,
      Color highlightColor) {
    final verb = widget.verb;
    final persons = mood == VerbMood.imperative
        ? const [2, 3]
        : const [1, 2, 3];
    bool anyForm() => [
          for (final n in GramNumber.values)
            for (final p in persons)
              if (verb.formAt(_tense, voice, mood, n, p) != null) true,
        ].isNotEmpty;
    if (!anyForm()) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child: Text(
            '${voiceName(l10n, voice)} · ${moodName(l10n, mood)}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final n in GramNumber.values)
                if (persons.any((p) => verb.formAt(_tense, voice, mood, n, p) != null))
                  Table(
                    defaultColumnWidth: const IntrinsicColumnWidth(),
                    children: [
                      TableRow(
                        children: [
                          _cell('', false, highlightColor, header: true),
                          for (final p in persons)
                            _cell('$p', false, highlightColor, header: true),
                        ],
                      ),
                      TableRow(
                        children: [
                          _cell(numberName(l10n, n), false, highlightColor,
                              header: true),
                          for (final p in persons)
                            _cell(
                              verb.formAt(_tense, voice, mood, n, p),
                              widget.highlightCellKey ==
                                  '${_tense.id}.${voice.id}.${mood.id}.${n.name}.$p',
                              highlightColor,
                            ),
                        ],
                      ),
                    ],
                  ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final verb = widget.verb;
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highlightColor =
        isDark ? AppTheme.goldDark : AppTheme.goldLight;
    final l10n = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final tenses = [
      for (final t in VerbTense.values)
        if (verb.hasTense(t)) t,
    ];
    final voices = [
      for (final v in VerbVoice.values)
        if (verb.voicesFor(_tense).contains(v)) v,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(verb.lemma,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        if (verb.meaningFor(languageCode).isNotEmpty)
          Text('»${verb.meaningFor(languageCode)}«',
              style: TextStyle(color: cs.onSurfaceVariant)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            for (final t in tenses)
              ChoiceChip(
                label: Text(tenseName(l10n, t)),
                selected: _tense == t,
                onSelected: (_) => setState(() => _tense = t),
              ),
          ],
        ),
        for (final voice in voices) ...[
          for (final mood in VerbMood.values)
            _moodTable(l10n, voice, mood, highlightColor),
          Builder(builder: (context) {
            final inf = verb.infinitiveAt(_tense, voice);
            final parts = [
              verb.participleAt(_tense, voice, GramGender.m),
              verb.participleAt(_tense, voice, GramGender.f),
              verb.participleAt(_tense, voice, GramGender.n),
            ].whereType<String>().join(' · ');
            if (inf == null && parts.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                [
                  if (inf != null) 'Inf. $inf',
                  if (parts.isNotEmpty) 'Part. $parts',
                ].join('   '),
                style: const TextStyle(fontSize: 13),
              ),
            );
          }),
        ],
      ],
    );
  }
}
