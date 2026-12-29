import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/generated/app_localizations.dart';
import 'logic/stats.dart';
import 'models/noun.dart';
import 'models/verb.dart';
import 'pages/quiz_page.dart';
import 'pages/settings_page.dart';
import 'pages/verb_quiz_page.dart';
import 'pages/verb_vocab_page.dart';
import 'pages/vocab_page.dart';
import 'settings/app_settings.dart';
import 'storage/prefs.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final service = PrefsService(prefs);
  final settings = service.loadSettings();
  final catalog = await loadCatalog();
  final verbCatalog = await loadVerbCatalog();
  final packageInfo = await PackageInfo.fromPlatform();
  runApp(TrainerApp(
    service: service,
    settings: settings,
    catalog: catalog,
    verbCatalog: verbCatalog,
    appVersion: packageInfo.version,
  ));
}

Future<NounCatalog> loadCatalog() async {
  final raw = await rootBundle.loadString('assets/nouns.json');
  return NounCatalog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}

Future<VerbCatalog> loadVerbCatalog() async {
  final raw = await rootBundle.loadString('assets/verbs.json');
  return VerbCatalog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}

class TrainerApp extends StatefulWidget {
  final PrefsService service;
  final AppSettings settings;
  final NounCatalog catalog;
  final VerbCatalog verbCatalog;
  final String appVersion;

  const TrainerApp({
    super.key,
    required this.service,
    required this.settings,
    required this.catalog,
    this.verbCatalog = const VerbCatalog(verbs: []),
    required this.appVersion,
  });

  @override
  State<TrainerApp> createState() => TrainerAppState();
}

class TrainerAppState extends State<TrainerApp> {
  late AppSettings settings;
  int _selectedTab = 0;
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  final GlobalKey<QuizPageState> quizKey = GlobalKey<QuizPageState>();
  final GlobalKey<VerbQuizPageState> verbQuizKey =
      GlobalKey<VerbQuizPageState>();

  @override
  void initState() {
    super.initState();
    settings = widget.settings;
  }

  void _openSettings() {
    final nav = navigatorKey.currentState;
    if (nav == null) return;
    nav
        .push(
          MaterialPageRoute(
            builder: (_) => SettingsPage(
              settings: settings,
              onChanged: () {
                setState(() {});
                widget.service.saveSettings(settings);
              },
              onResetStats: _resetAllStats,
            ),
          ),
        )
        .then((_) {
      setState(() {});
      widget.service.saveSettings(settings);
      quizKey.currentState?.refreshFilters();
    });
  }

  void _openVocab() {
    navigatorKey.currentState?.push(
      MaterialPageRoute(builder: (_) => VocabPage(catalog: widget.catalog)),
    );
  }

  void _openVerbList() {
    navigatorKey.currentState?.push(
      MaterialPageRoute(
          builder: (_) => VerbVocabPage(catalog: widget.verbCatalog)),
    );
  }

  void _resetAllStats() {
    quizKey.currentState?.resetStats();
    verbQuizKey.currentState?.resetStats();
    // Nicht eingehängte Seite (anderer Tab) direkt in den Prefs zurücksetzen.
    widget.service.saveStats(Stats());
    widget.service.saveErrors({});
    widget.service.saveVerbStats(Stats());
    widget.service.saveVerbErrors({});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      locale: settings.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      home: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context);
          return Scaffold(
            body: _selectedTab == 0
                ? QuizPage(
                    key: quizKey,
                    catalog: widget.catalog,
                    prefs: widget.service,
                    settings: settings,
                    onOpenSettings: _openSettings,
                    onOpenVocab: _openVocab,
                    appVersion: widget.appVersion,
                  )
                : VerbQuizPage(
                    key: verbQuizKey,
                    catalog: widget.verbCatalog,
                    prefs: widget.service,
                    settings: settings,
                    onOpenSettings: _openSettings,
                    onOpenVerbList: _openVerbList,
                    appVersion: widget.appVersion,
                  ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _selectedTab,
              onDestinationSelected: (index) =>
                  setState(() => _selectedTab = index),
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.auto_stories_outlined),
                  selectedIcon: const Icon(Icons.auto_stories),
                  label: l10n.tabNouns,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.transform_outlined),
                  selectedIcon: const Icon(Icons.transform),
                  label: l10n.tabVerbs,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
