import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../logic/grading.dart';
import '../models/verb.dart';
import '../widgets/verb_paradigm_sheet.dart';

class VerbVocabPage extends StatefulWidget {
  final VerbCatalog catalog;

  const VerbVocabPage({super.key, required this.catalog});

  @override
  State<VerbVocabPage> createState() => _VerbVocabPageState();
}

class _VerbVocabPageState extends State<VerbVocabPage> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(Verb verb, String query) {
    if (query.isEmpty) return true;
    final q = stripAccents(query);
    if (stripAccents(verb.lemma).contains(q)) return true;
    if (verb.meanings.values
        .any((m) => stripAccents(m).contains(q))) {
      return true;
    }
    return verb.cells.any((c) => stripAccents(c.form).contains(q));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final verbs = widget.catalog.verbs
        .where((v) => _matches(v, _query))
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.verbQuizTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _search,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                hintText: l10n.searchHint,
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() => _query = value.trim()),
            ),
          ),
          Expanded(
            child: verbs.isEmpty
                ? Center(child: Text(l10n.noResults))
                : ListView.builder(
                    itemCount: verbs.length,
                    itemBuilder: (context, index) {
                      final verb = verbs[index];
                      return ListTile(
                        title: Text(verb.lemma,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(verb.meaningFor(languageCode)),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () =>
                            showVerbParadigmSheet(context, verb),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
