import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/generated/app_localizations.dart';
import '../l10n/grammar_labels.dart';
import '../logic/filters.dart';
import '../logic/grading.dart';
import '../logic/picker.dart';
import '../logic/stats.dart';
import '../models/noun.dart';
import '../settings/app_settings.dart';
import '../storage/prefs.dart';
import '../theme/app_theme.dart';
import '../widgets/greek_keyboard.dart';
import '../widgets/stats_detail_sheet.dart';

class QuizPage extends StatefulWidget {
  final NounCatalog catalog;
  final PrefsService prefs;
  final AppSettings settings;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenVocab;
  final String appVersion;

  const QuizPage({
    super.key,
    required this.catalog,
    required this.prefs,
    required this.settings,
    required this.onOpenSettings,
    required this.onOpenVocab,
    required this.appVersion,
  });

  @override
  State<QuizPage> createState() => QuizPageState();
}

class QuizPageState extends State<QuizPage> {
  late Stats stats;
  late Map<String, double> errorCounts;
  late List<Noun> filtered;
  Question? question;
  GradeResult? gradeResult;
  bool skipped = false;
  bool showParadigm = false;
  final TextEditingController input = TextEditingController();
  final FocusNode inputFocus = FocusNode();
  final FocusNode keysFocus = FocusNode();
  GramCase? selCase;
  GramNumber? selNumber;
  GramGender? selGender;
  List<String> choices = const [];
  String? selectedChoice;

  bool get answered => gradeResult != null || skipped;
  bool get _reverseComplete =>
      selCase != null && selNumber != null && selGender != null;

  @override
  void initState() {
    super.initState();
    stats = widget.prefs.loadStats();
    errorCounts = widget.prefs.loadErrors();
    filtered = applyFilters(widget.catalog.nouns, widget.settings.selectedDecl);
    _next();
  }

  @override
  void dispose() {
    input.dispose();
    inputFocus.dispose();
    keysFocus.dispose();
    super.dispose();
  }

  void refreshFilters() {
    setState(() {
      filtered = applyFilters(widget.catalog.nouns, widget.settings.selectedDecl);
      if (!answered) _regenChoices();
    });
  }

  void _regenChoices() {
    final q = question;
    if (q == null ||
        !widget.settings.multipleChoice ||
        widget.settings.reverseMode) {
      choices = const [];
    } else {
      choices = buildChoices(
        q,
        catalog: widget.catalog,
        includeArticle: widget.settings.includeArticle,
      );
    }
    selectedChoice = null;
  }

  void resetStats() {
    setState(() {
      stats = Stats();
      errorCounts = {};
    });
    _persist();
  }

  void _persist() {
    widget.prefs.saveStats(stats);
    widget.prefs.saveErrors(errorCounts);
  }

  void _toggleReverse() {
    setState(() {
      widget.settings.reverseMode = !widget.settings.reverseMode;
      gradeResult = null;
      skipped = false;
      showParadigm = false;
      input.clear();
      selCase = null;
      selNumber = null;
      selGender = null;
      _regenChoices();
    });
    widget.prefs.saveSettings(widget.settings);
  }

  void _next() {
    setState(() {
      question = pickNext(
        filtered: filtered,
        errorCounts: errorCounts,
        selectedCases: widget.settings.selectedCases,
        includeArticle: widget.settings.includeArticle,
        catalog: widget.catalog,
        currentNoun: question?.noun,
      );
      input.clear();
      gradeResult = null;
      skipped = false;
      showParadigm = false;
      selCase = null;
      selNumber = null;
      selGender = null;
      _regenChoices();
    });
  }

  void _answerChoice(String choice) {
    final q = question;
    if (q == null || answered) return;
    final r = choice == q.correctAnswer
        ? GradeResult.correct
        : GradeResult.wrong;
    applyGrade(stats, errorCounts, q.noun.lemma, q.noun.type, r);
    setState(() {
      gradeResult = r;
      selectedChoice = choice;
    });
    _persist();
  }

  void _check() {
    final q = question;
    if (q == null) return;
    if (widget.settings.multipleChoice && !widget.settings.reverseMode) {
      return;
    }
    final GradeResult r;
    if (widget.settings.reverseMode) {
      final c = selCase;
      final n = selNumber;
      final g = selGender;
      if (c == null || n == null || g == null) return;
      r = gradeReverse(q.noun, q.number, q.gramCase, n, c, g);
    } else {
      final v = input.text.trim();
      if (v.isEmpty) return;
      r = grade(v, q.correctAnswer,
          strictAccents: widget.settings.strictAccents);
    }
    applyGrade(stats, errorCounts, q.noun.lemma, q.noun.type, r);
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
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 16)),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }

  Widget _statsBar(ColorScheme cs) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    return InkWell(
      onTap: () => showStatsDetailSheet(context, stats),
      borderRadius: BorderRadius.circular(12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          child: Wrap(
            alignment: WrapAlignment.spaceAround,
            spacing: 12,
            runSpacing: 4,
            children: [
              _statItem('${stats.correct}', l10n.statsCorrect, isDark ? AppTheme.correctDark : AppTheme.correctLight),
              _statItem('${stats.partial}', l10n.statsPartial, isDark ? AppTheme.goldDark : AppTheme.goldLight),
              _statItem('${stats.wrong}', l10n.statsWrong, isDark ? AppTheme.wrongDark : AppTheme.wrongLight),
              _statItem('${stats.streak}', l10n.statsStreak, isDark ? AppTheme.blueDark : AppTheme.blueLight),
              _statItem('${stats.pct}%', l10n.statsAccuracy, cs.onSurface),
              if (stats.skipped > 0) _statItem('${stats.skipped}', l10n.statsSkipped, cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }

  String _reverseAnswerText(Question q) {
    final l10n = AppLocalizations.of(context);
    final combos = validCombos(q.noun, q.number, q.gramCase);
    final nums = <GramNumber>[];
    for (final (n, _) in combos) {
      if (!nums.contains(n)) nums.add(n);
    }
    final String comboText;
    if (nums.length == 1) {
      final names = [
        for (final (_, c) in combos) caseName(l10n, c),
      ].join(' ${l10n.or} ');
      comboText = '$names ${numberName(l10n, nums.first)}';
    } else {
      comboText = [
        for (final (n, c) in combos)
          '${caseName(l10n, c)} ${numberName(l10n, n)}',
      ].join(' ${l10n.or} ');
    }
    final lemma = '${genderArticle[q.noun.gender]} ${q.noun.lemma}';
    return '$comboText ${genderName(l10n, q.noun.gender)} ($lemma)';
  }

  Widget _feedback(ColorScheme cs) {
    final q = question;
    if (q == null) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    final answer =
        widget.settings.reverseMode ? _reverseAnswerText(q) : q.correctAnswer;
    if (gradeResult == GradeResult.correct) {
      return _feedbackBox(l10n.feedbackCorrect(answer),
          isDark ? AppTheme.correctDark : AppTheme.correctLight);
    }
    if (gradeResult == GradeResult.partial) {
      return _feedbackBox(l10n.feedbackPartial(answer),
          isDark ? AppTheme.goldDark : AppTheme.goldLight);
    }
    if (gradeResult == GradeResult.wrong) {
      return _feedbackBox(l10n.feedbackWrong(answer),
          isDark ? AppTheme.wrongDark : AppTheme.wrongLight);
    }
    if (skipped) {
      return _feedbackBox(l10n.feedbackSkipped(answer), cs.onSurfaceVariant);
    }
    return const SizedBox.shrink();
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

  Widget _paradigm(Question q) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    final gold = isDark ? AppTheme.goldDark : AppTheme.goldLight;
    final art = widget.catalog.articles;
    TableRow row(GramCase c) {
      final isHl = c == q.gramCase;
      String withArt(String? f, GramNumber n) {
        if (f == null) return '—';
        final a = (widget.settings.includeArticle && c != GramCase.voc)
            ? art.article(q.noun.gender, n, c)
            : null;
        return (a != null && a.isNotEmpty) ? '$a $f' : f;
      }
      return TableRow(
        decoration: isHl ? BoxDecoration(color: gold.withValues(alpha: 0.15)) : null,
        children: [
          Padding(
            padding: const EdgeInsets.all(4),
            child: Text(caseAbbr(l10n, c)),
          ),
          Padding(
            padding: const EdgeInsets.all(4),
            child: Text(withArt(q.noun.form(GramNumber.sg, c), GramNumber.sg),
                style: TextStyle(
                    fontWeight: isHl && q.number == GramNumber.sg ? FontWeight.bold : null,
                    color: isHl && q.number == GramNumber.sg ? gold : cs.onSurface)),
          ),
          Padding(
            padding: const EdgeInsets.all(4),
            child: Text(withArt(q.noun.form(GramNumber.pl, c), GramNumber.pl),
                style: TextStyle(
                    fontWeight: isHl && q.number == GramNumber.pl ? FontWeight.bold : null,
                    color: isHl && q.number == GramNumber.pl ? gold : cs.onSurface)),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Text(l10n.fullParadigm, style: TextStyle(fontWeight: FontWeight.bold, color: cs.onSurface)),
        const SizedBox(height: 4),
        Table(
          columnWidths: const {0: IntrinsicColumnWidth(), 1: FlexColumnWidth(), 2: FlexColumnWidth()},
          children: [
            TableRow(
              children: ['', l10n.singular, l10n.plural]
                  .map((h) => Padding(
                        padding: const EdgeInsets.all(4),
                        child: Text(h, style: const TextStyle(fontWeight: FontWeight.bold)),
                      ))
                  .toList(),
            ),
            for (final c in GramCase.values) row(c),
          ],
        ),
      ],
    );
  }

  Widget _card(BuildContext context, Question q) =>
      widget.settings.reverseMode
          ? _reverseCard(q)
          : widget.settings.multipleChoice
              ? _mcCard(context, q)
              : _forwardCard(context, q);

  Widget _cardHeader(ColorScheme cs, String label) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(label,
              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
        ),
        IconButton(
          icon: const Icon(Icons.swap_horiz),
          tooltip: l10n.reverseTooltip,
          onPressed: _toggleReverse,
        ),
      ],
    );
  }

  List<Widget> _answeredSection(ColorScheme cs) {
    final l10n = AppLocalizations.of(context);
    return [
      const SizedBox(height: 12),
      _feedback(cs),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => setState(() => showParadigm = !showParadigm),
              child: Text(showParadigm ? l10n.hideTable : l10n.fullDeclension),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton(
              onPressed: _next,
              child: Text(l10n.nextWord),
            ),
          ),
        ],
      ),
    ];
  }

  Widget _forwardCard(BuildContext context, Question q) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final noun = q.noun;
    final declLabel = declensionLabel(l10n, noun.type);
    final articleHint = widget.settings.includeArticle && q.gramCase != GramCase.voc
        ? l10n.withArticleSuffix
        : '';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _cardHeader(cs, '$declLabel · ${genderName(l10n, noun.gender)}'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${genderArticle[noun.gender]} ${noun.lemma}',
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: l10n.insertLemma,
                  icon: const Icon(Icons.copy),
                  onPressed: answered ? null : () => setState(() => input.text = noun.lemma),
                ),
              ],
            ),
            Text('»${noun.meaningFor(languageCode)}«',
                style: TextStyle(color: cs.onSurfaceVariant)),
            const SizedBox(height: 12),
            Text(
              l10n.buildForm(
                numberName(l10n, q.number),
                articleHint,
                caseName(l10n, q.gramCase),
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
                    decoration: InputDecoration(hintText: l10n.answerHint),
                    onSubmitted: (_) => answered ? _next() : _check(),
                  ),
                ),
                const SizedBox(width: 8),
                if (!answered)
                  FilledButton(onPressed: _check, child: Text(l10n.check)),
              ],
            ),
            if (!answered) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: _skip, child: Text(l10n.skip)),
              ),
            ],
            if (answered) ..._answeredSection(cs),
            if (showParadigm) _paradigm(q),
          ],
        ),
      ),
    );
  }

  Widget _choiceButton(String choice, String correctAnswer, Color correctColor,
      Color wrongColor) {
    final Color? highlight = !answered
        ? null
        : choice == correctAnswer
            ? correctColor
            : choice == selectedChoice
                ? wrongColor
                : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: OutlinedButton(
        onPressed: answered ? null : () => _answerChoice(choice),
        style: OutlinedButton.styleFrom(
          foregroundColor: highlight,
          side: highlight != null ? BorderSide(color: highlight) : null,
          alignment: Alignment.centerLeft,
          minimumSize: const Size.fromHeight(48),
        ),
        child: Text(choice, style: const TextStyle(fontSize: 18)),
      ),
    );
  }

  Widget _mcCard(BuildContext context, Question q) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final noun = q.noun;
    final declLabel = declensionLabel(l10n, noun.type);
    final articleHint = widget.settings.includeArticle && q.gramCase != GramCase.voc
        ? l10n.withArticleSuffix
        : '';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final correctColor = isDark ? AppTheme.correctDark : AppTheme.correctLight;
    final wrongColor = isDark ? AppTheme.wrongDark : AppTheme.wrongLight;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _cardHeader(cs, '$declLabel · ${genderName(l10n, noun.gender)}'),
            const SizedBox(height: 8),
            Text(
              '${genderArticle[noun.gender]} ${noun.lemma}',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            Text('»${noun.meaningFor(languageCode)}«',
                style: TextStyle(color: cs.onSurfaceVariant)),
            const SizedBox(height: 12),
            Text(
              l10n.buildForm(
                numberName(l10n, q.number),
                articleHint,
                caseName(l10n, q.gramCase),
              ),
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 12),
            for (final choice in choices)
              _choiceButton(choice, q.correctAnswer, correctColor, wrongColor),
            if (!answered) ...[
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: _skip, child: Text(l10n.skip)),
              ),
            ],
            if (answered) ..._answeredSection(cs),
            if (showParadigm) _paradigm(q),
          ],
        ),
      ),
    );
  }

  Widget _reverseCard(Question q) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final noun = q.noun;
    final form = noun.form(q.number, q.gramCase) ?? '';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _cardHeader(cs, '»${noun.meaningFor(languageCode)}«'),
            const SizedBox(height: 8),
            Text(form,
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text(l10n.reversePrompt, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final c in GramCase.values)
                  ChoiceChip(
                    label: Text(caseAbbr(l10n, c)),
                    selected: selCase == c,
                    onSelected: answered
                        ? null
                        : (v) => setState(() => selCase = v ? c : null),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SegmentedButton<GramNumber>(
              emptySelectionAllowed: true,
              segments: [
                ButtonSegment(value: GramNumber.sg, label: Text(l10n.singular)),
                ButtonSegment(value: GramNumber.pl, label: Text(l10n.plural)),
              ],
              selected: {if (selNumber != null) selNumber!},
              onSelectionChanged: answered
                  ? null
                  : (sel) => setState(() => selNumber = sel.first),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final g in GramGender.values)
                  ChoiceChip(
                    label: Text(genderName(l10n, g)),
                    selected: selGender == g,
                    onSelected: answered
                        ? null
                        : (v) => setState(() => selGender = v ? g : null),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (!answered)
              FilledButton(
                onPressed: _reverseComplete ? _check : null,
                child: Text(l10n.check),
              ),
            if (!answered) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: _skip, child: Text(l10n.skip)),
              ),
            ],
            if (answered) ..._answeredSection(cs),
            if (showParadigm) _paradigm(q),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final q = question;
    return Focus(
      focusNode: keysFocus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.appTitle, style: const TextStyle(fontSize: 18)),
              Text(
                l10n.appSubtitle(filtered.length, widget.appVersion),
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.menu_book),
              tooltip: l10n.vocabTooltip,
              onPressed: widget.onOpenVocab,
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
                if (q != null) _card(context, q),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
