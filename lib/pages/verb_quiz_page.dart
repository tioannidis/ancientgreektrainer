import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/generated/app_localizations.dart';
import '../l10n/grammar_labels.dart';
import '../logic/grading.dart';
import '../logic/stats.dart';
import '../logic/verb_picker.dart';
import '../models/verb.dart';
import '../settings/app_settings.dart';
import '../storage/prefs.dart';
import '../theme/app_theme.dart';
import '../widgets/greek_keyboard.dart';
import '../widgets/verb_paradigm_sheet.dart';

class VerbQuizPage extends StatefulWidget {
  final VerbCatalog catalog;
  final PrefsService prefs;
  final AppSettings settings;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenVerbList;
  final String appVersion;

  const VerbQuizPage({
    super.key,
    required this.catalog,
    required this.prefs,
    required this.settings,
    required this.onOpenSettings,
    required this.onOpenVerbList,
    required this.appVersion,
  });

  @override
  State<VerbQuizPage> createState() => VerbQuizPageState();
}

class VerbQuizPageState extends State<VerbQuizPage> {
  late Stats stats;
  late Map<String, double> errorCounts;
  VerbQuestion? question;
  GradeResult? gradeResult;
  bool skipped = false;
  bool showParadigm = false;
  final TextEditingController input = TextEditingController();
  final FocusNode inputFocus = FocusNode();
  final FocusNode keysFocus = FocusNode();

  bool get answered => gradeResult != null || skipped;

  Set<VerbTense> get _tenseFilter => {
        for (final id in widget.settings.verbTenses) VerbTenseX.fromId(id),
      };

  Set<VerbVoice> get _voiceFilter => {
        for (final id in widget.settings.verbVoices) VerbVoiceX.fromId(id),
      };

  @override
  void initState() {
    super.initState();
    stats = widget.prefs.loadVerbStats();
    errorCounts = widget.prefs.loadVerbErrors();
    _next();
  }

  @override
  void dispose() {
    input.dispose();
    inputFocus.dispose();
    keysFocus.dispose();
    super.dispose();
  }

  void resetStats() {
    setState(() {
      stats = Stats();
      errorCounts = {};
    });
    _persist();
  }

  void _persist() {
    widget.prefs.saveVerbStats(stats);
    widget.prefs.saveVerbErrors(errorCounts);
  }

  void _next() {
    setState(() {
      try {
        question = pickVerbQuestion(
          verbs: widget.catalog.verbs,
          errorCounts: errorCounts,
          tenses: _tenseFilter,
          voices: _voiceFilter,
          currentErrorKey: question?.errorKey,
        );
      } on ArgumentError {
        question = null;
      }
      input.clear();
      gradeResult = null;
      skipped = false;
      showParadigm = false;
    });
  }

  void _toggleFilter(Set<String> set, String id) {
    setState(() {
      widget.settings.toggleVerbFilter(set, id);
      gradeResult = null;
      skipped = false;
      showParadigm = false;
      input.clear();
    });
    widget.prefs.saveSettings(widget.settings);
    _next();
  }

  void _check() {
    final q = question;
    if (q == null) return;
    final v = input.text.trim();
    if (v.isEmpty) return;
    final r = grade(v, q.correctAnswer,
        strictAccents: widget.settings.strictAccents);
    applyGrade(stats, errorCounts, q.errorKey, q.cell.tense.id, r);
    setState(() => gradeResult = r);
    _persist();
  }

  void _skip() {
    applySkip(stats);
    setState(() => skipped = true);
    _persist();
  }

  void _insert(String ch) {
    if (answered) return;
    final sel = input.selection;
    final text = input.text;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    input.value = TextEditingValue(
      text: text.replaceRange(start, end, ch),
      selection: TextSelection.collapsed(offset: start + ch.length),
    );
  }

  void _backspace() {
    if (answered) return;
    final sel = input.selection;
    final text = input.text;
    if (sel.isValid && !sel.isCollapsed) {
      input.value = TextEditingValue(
        text: text.replaceRange(sel.start, sel.end, ''),
        selection: TextSelection.collapsed(offset: sel.start),
      );
    } else if (sel.isValid && sel.start > 0) {
      input.value = TextEditingValue(
        text: text.replaceRange(sel.start - 1, sel.start, ''),
        selection: TextSelection.collapsed(offset: sel.start - 1),
      );
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.enter) {
      if (!answered) {
        _check();
      } else {
        _next();
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape && answered) {
      setState(() => showParadigm = !showParadigm);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.tab && !answered) {
      _skip();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.space &&
        answered &&
        !inputFocus.hasFocus) {
      _next();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Widget _statItem(String value, String label, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value,
            style: TextStyle(
                fontWeight: FontWeight.bold, color: color, fontSize: 16)),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }

  Widget _statsBar(ColorScheme cs) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        child: Wrap(
          alignment: WrapAlignment.spaceAround,
          spacing: 12,
          runSpacing: 4,
          children: [
            _statItem('${stats.correct}', l10n.statsCorrect,
                isDark ? AppTheme.correctDark : AppTheme.correctLight),
            _statItem('${stats.partial}', l10n.statsPartial,
                isDark ? AppTheme.goldDark : AppTheme.goldLight),
            _statItem('${stats.wrong}', l10n.statsWrong,
                isDark ? AppTheme.wrongDark : AppTheme.wrongLight),
            _statItem('${stats.streak}', l10n.statsStreak,
                isDark ? AppTheme.blueDark : AppTheme.blueLight),
            _statItem('${stats.pct}%', l10n.statsAccuracy, cs.onSurface),
            if (stats.skipped > 0)
              _statItem(
                  '${stats.skipped}', l10n.statsSkipped, cs.onSurfaceVariant),
          ],
        ),
      ),
    );
  }

  Widget _filterRow(String label, List<Widget> chips) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(label,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
          Expanded(
              child: Wrap(spacing: 6, runSpacing: 6, children: chips)),
        ],
      ),
    );
  }

  Widget _feedbackBox(String text, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: TextStyle(color: color)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final q = question;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Focus(
      focusNode: keysFocus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.verbQuizTitle, style: const TextStyle(fontSize: 18)),
              Text(
                l10n.verbSubtitle(
                    widget.catalog.verbs.length, widget.appVersion),
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.menu_book),
              tooltip: l10n.vocabTooltip,
              onPressed: widget.onOpenVerbList,
            ),
            IconButton(
              icon: const Icon(Icons.settings),
              tooltip: l10n.settingsTooltip,
              onPressed: widget.onOpenSettings,
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _statsBar(cs),
                const SizedBox(height: 12),
                _filterRow(l10n.verbFilterTense, [
                  for (final t in VerbTense.values)
                    ChoiceChip(
                      label: Text(tenseName(l10n, t)),
                      selected: widget.settings.verbTenses.contains(t.id),
                      onSelected: (_) =>
                          _toggleFilter(widget.settings.verbTenses, t.id),
                    ),
                ]),
                _filterRow(l10n.verbFilterVoice, [
                  for (final v in VerbVoice.values)
                    ChoiceChip(
                      label: Text(voiceName(l10n, v)),
                      selected: widget.settings.verbVoices.contains(v.id),
                      onSelected: (_) =>
                          _toggleFilter(widget.settings.verbVoices, v.id),
                    ),
                ]),
                const SizedBox(height: 4),
                if (q != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${tenseName(l10n, q.cell.tense)} · '
                            '${voiceName(l10n, q.cell.voice)} · '
                            '${moodName(l10n, q.cell.mood)}',
                            style: TextStyle(
                                color: cs.onSurfaceVariant, fontSize: 13),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  q.verb.lemma,
                                  style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              IconButton(
                                tooltip: l10n.insertLemma,
                                icon: const Icon(Icons.copy),
                                onPressed: answered
                                    ? null
                                    : () =>
                                        setState(() => input.text = q.verb.lemma),
                              ),
                            ],
                          ),
                          Text('»${q.verb.meaningFor(languageCode)}«',
                              style:
                                  TextStyle(color: cs.onSurfaceVariant)),
                          const SizedBox(height: 12),
                          Text(
                            l10n.buildVerbForm(
                              tenseName(l10n, q.cell.tense),
                              voiceName(l10n, q.cell.voice),
                              moodName(l10n, q.cell.mood),
                              numberName(l10n, q.cell.number),
                              '${q.cell.person}',
                            ),
                            style: const TextStyle(fontSize: 16),
                          ),
                          if (!answered) ...[
                            const SizedBox(height: 8),
                            GreekKeyboardPad(
                              full: widget.settings.showFullKeyboard,
                              onInsert: _insert,
                              onBackspace: _backspace,
                            ),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: input,
                                  focusNode: inputFocus,
                                  readOnly: answered,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  decoration: InputDecoration(
                                      hintText: l10n.answerHint),
                                  onSubmitted: (_) =>
                                      answered ? _next() : _check(),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (!answered)
                                FilledButton(
                                    onPressed: _check,
                                    child: Text(l10n.check)),
                            ],
                          ),
                          if (!answered) ...[
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                  onPressed: _skip, child: Text(l10n.skip)),
                            ),
                          ],
                          if (answered) ...[
                            const SizedBox(height: 12),
                            if (gradeResult == GradeResult.correct)
                              _feedbackBox(
                                  l10n.feedbackCorrect(q.correctAnswer),
                                  isDark
                                      ? AppTheme.correctDark
                                      : AppTheme.correctLight)
                            else if (gradeResult == GradeResult.partial)
                              _feedbackBox(
                                  l10n.verbFeedbackPartial(q.correctAnswer),
                                  isDark
                                      ? AppTheme.goldDark
                                      : AppTheme.goldLight)
                            else if (gradeResult == GradeResult.wrong)
                              _feedbackBox(
                                  l10n.feedbackWrong(q.correctAnswer),
                                  isDark
                                      ? AppTheme.wrongDark
                                      : AppTheme.wrongLight)
                            else if (skipped)
                              _feedbackBox(
                                  l10n.feedbackSkipped(q.correctAnswer),
                                  cs.onSurfaceVariant),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => setState(
                                        () => showParadigm = !showParadigm),
                                    child: Text(showParadigm
                                        ? l10n.hideTable
                                        : l10n.fullParadigm),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: FilledButton(
                                    onPressed: _next,
                                    child: Text(l10n.nextForm),
                                  ),
                                ),
                              ],
                            ),
                            if (showParadigm)
                              VerbParadigmTable(
                                verb: q.verb,
                                initialTense: q.cell.tense,
                                highlightCellKey: q.cell.cellKey,
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
