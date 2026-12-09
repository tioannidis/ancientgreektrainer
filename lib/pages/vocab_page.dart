import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../l10n/grammar_labels.dart';
import '../logic/grading.dart';
import '../models/noun.dart';

class VocabPage extends StatefulWidget {
  final NounCatalog catalog;

  const VocabPage({super.key, required this.catalog});

  @override
  State<VocabPage> createState() => _VocabPageState();
}

class _VocabPageState extends State<VocabPage> {
  final TextEditingController search = TextEditingController();

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  /// Normalisierter Suchraum eines Worts: Lemma, Bedeutung (UI-Sprache)
  /// und alle deklinierten Formen – akzentunempfindlich.
  String _haystack(Noun noun, String languageCode) {
    final parts = <String>[
      noun.lemma,
      noun.meaningFor(languageCode),
      for (final byCase in noun.forms.values)
        for (final form in byCase.values) form,
    ];
    return stripAccents(parts.join(' '));
  }

  bool _matches(Noun noun, String query, String languageCode) =>
      query.isEmpty || _haystack(noun, languageCode).contains(query);

  Widget _paradigm(Noun noun) {
    final l10n = AppLocalizations.of(context);
    final art = widget.catalog.articles;
    String withArt(String? f, GramNumber n, GramCase c) {
      if (f == null) return '—';
      final a = c == GramCase.voc ? null : art.article(noun.gender, n, c);
      return (a != null && a.isNotEmpty) ? '$a $f' : f;
    }

    return Table(
      columnWidths: const {
        0: IntrinsicColumnWidth(),
        1: FlexColumnWidth(),
        2: FlexColumnWidth(),
      },
      children: [
        TableRow(
          children: ['', l10n.singular, l10n.plural]
              .map((h) => Padding(
                    padding: const EdgeInsets.all(4),
                    child: Text(h,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ))
              .toList(),
        ),
        for (final c in GramCase.values)
          TableRow(
            children: [
              Padding(
                padding: const EdgeInsets.all(4),
                child: Text(caseAbbr(l10n, c)),
              ),
              Padding(
                padding: const EdgeInsets.all(4),
                child:
                    Text(withArt(noun.form(GramNumber.sg, c), GramNumber.sg, c)),
              ),
              Padding(
                padding: const EdgeInsets.all(4),
                child:
                    Text(withArt(noun.form(GramNumber.pl, c), GramNumber.pl, c)),
              ),
            ],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final query = stripAccents(search.text);
    final nouns = [
      for (final n in widget.catalog.nouns)
        if (_matches(n, query, languageCode)) n
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.vocabTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: search,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                hintText: l10n.searchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          search.clear();
                          setState(() {});
                        },
                      ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (nouns.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l10n.noResults,
                  style: TextStyle(color: cs.onSurfaceVariant)),
            )
          else
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  for (final n in nouns)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ExpansionTile(
                        title: Text(
                          '${genderArticle[n.gender]} ${n.lemma}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                        subtitle: Text(
                          '»${n.meaningFor(languageCode)}« · '
                          '${declensionLabel(l10n, n.type)} · '
                          '${genderName(l10n, n.gender)}',
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: _paradigm(n),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
