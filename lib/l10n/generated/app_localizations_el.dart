// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Modern Greek (`el`).
class AppLocalizationsEl extends AppLocalizations {
  AppLocalizationsEl([String locale = 'el']) : super(locale);

  @override
  String get appTitle => 'Εκπαιδευτής κλίσεων';

  @override
  String appSubtitle(int count, String version) {
    return 'Αρχαία ελληνικά · $count ουσιαστικά v$version';
  }

  @override
  String get settingsTooltip => 'Ρυθμίσεις';

  @override
  String get statsCorrect => 'Σωστό';

  @override
  String get statsPartial => 'Τονισμός';

  @override
  String get statsWrong => 'Λάθος';

  @override
  String get statsStreak => 'Σειρά';

  @override
  String get statsAccuracy => 'Ακρίβεια';

  @override
  String get statsSkipped => 'Παράλειψη';

  @override
  String get statsDetailTitle => 'Λεπτομερή στατιστικά';

  @override
  String get statsByTypeSection => 'Ανά τύπο κλίσης';

  @override
  String get statsHistorySection => 'Ιστορικό · τελευταίες 30 ημέρες';

  @override
  String statsAnswers(int count) {
    return '$count απαντήσεις';
  }

  @override
  String get statsEmpty =>
      'Δεν υπάρχουν ακόμη αποτελέσματα – απάντησε πρώτα μερικές ερωτήσεις.';

  @override
  String feedbackCorrect(String answer) {
    return '✓ Σωστό! $answer';
  }

  @override
  String feedbackPartial(String answer) {
    return '◐ Σχεδόν! Η κλίση είναι σωστή, αλλά ο τονισμός είναι λάθος.\nΣωστό: $answer';
  }

  @override
  String feedbackWrong(String answer) {
    return '✗ Λάθος. Η σωστή απάντηση είναι: $answer';
  }

  @override
  String feedbackSkipped(String answer) {
    return '» Παραλείφθηκε. Η απάντηση θα ήταν: $answer';
  }

  @override
  String get fullParadigm => 'Πλήρες παράδειγμα';

  @override
  String get singular => 'Ενικός';

  @override
  String get plural => 'Πληθυντικός';

  @override
  String get reverseTooltip => 'Εναλλαγή αντίστροφης λειτουργίας';

  @override
  String get reversePrompt => 'Προσδιόρισε πτώση, αριθμό και γένος:';

  @override
  String get or => 'ή';

  @override
  String get insertLemma => 'Εισαγωγή λήμματος';

  @override
  String get answerHint => 'Η απάντησή σου…';

  @override
  String get check => 'Έλεγχος';

  @override
  String get skip => 'Παράλειψη »';

  @override
  String get hideTable => 'Απόκρυψη πίνακα';

  @override
  String get fullDeclension => 'Πλήρης κλίση';

  @override
  String get nextWord => 'Επόμενη λέξη →';

  @override
  String buildForm(String number, String articleHint, String gramCase) {
    return 'Σχημάτισε την πτώση $gramCase, $number$articleHint:';
  }

  @override
  String get withArticleSuffix => ' (με άρθρο)';

  @override
  String get vocabTooltip => 'Λεξιλόγιο';

  @override
  String get vocabTitle => 'Λεξιλόγιο';

  @override
  String get searchHint => 'Αναζήτηση λήμματος, σημασίας ή τύπου…';

  @override
  String get noResults => 'Δεν βρέθηκαν αποτελέσματα';

  @override
  String get settingsTitle => 'Ρυθμίσεις';

  @override
  String get declensionsSection => 'Κλίσεις';

  @override
  String declChip(String n) {
    String _temp0 = intl.Intl.selectLogic(
      n,
      {
        '1': '1η κλίση',
        '2': '2η κλίση',
        '3': '3η κλίση',
        'other': '$n. κλίση',
      },
    );
    return '$_temp0';
  }

  @override
  String get casesSection => 'Πτώσεις';

  @override
  String get articleToggle => 'Να ζητείται και το άρθρο';

  @override
  String get strictAccentsToggle => 'Αυστηροί τόνοι';

  @override
  String get strictAccentsSubtitle =>
      'Οι λανθασμένοι τόνοι μετρούν ως λάθος απάντηση';

  @override
  String get multipleChoiceToggle => 'Πολλαπλή επιλογή';

  @override
  String get multipleChoiceSubtitle =>
      'Διάλεξε τη σωστή μορφή από τέσσερις επιλογές';

  @override
  String get fullKeyboardToggle => 'Πλήρες ελληνικό πληκτρολόγιο';

  @override
  String get themeSection => 'Θέμα';

  @override
  String get themeDark => 'Σκούρο';

  @override
  String get themeLight => 'Ανοιχτό';

  @override
  String get themeSystem => 'Σύστημα';

  @override
  String get languageSection => 'Γλώσσα';

  @override
  String get languageSystem => 'Γλώσσα συστήματος';

  @override
  String get shortcutsSection => 'Συντομεύσεις πληκτρολογίου';

  @override
  String get shortcutsText =>
      'Enter: Έλεγχος / Επόμενη λέξη · Tab: Παράλειψη · Esc: Εναλλαγή παραδείγματος · Κενό: Επόμενη λέξη (μετά την απάντηση)';

  @override
  String get resetStatsButton => 'Επαναφορά στατιστικών';

  @override
  String get resetStatsTitle => 'Να γίνει επαναφορά των στατιστικών;';

  @override
  String get resetStatsBody =>
      'Όλοι οι μετρητές και η πρόοδος εκμάθησης θα διαγραφούν.';

  @override
  String get cancel => 'Ακύρωση';

  @override
  String get reset => 'Επαναφορά';

  @override
  String get caseNom => 'Ονομαστική';

  @override
  String get caseGen => 'Γενική';

  @override
  String get caseDat => 'Δοτική';

  @override
  String get caseAcc => 'Αιτιατική';

  @override
  String get caseVoc => 'Κλητική';

  @override
  String get caseAbbrNom => 'Ονομ.';

  @override
  String get caseAbbrGen => 'Γεν.';

  @override
  String get caseAbbrDat => 'Δοτ.';

  @override
  String get caseAbbrAcc => 'Αιτ.';

  @override
  String get caseAbbrVoc => 'Κλητ.';

  @override
  String get genderM => 'αρσενικό';

  @override
  String get genderF => 'θηλυκό';

  @override
  String get genderN => 'ουδέτερο';

  @override
  String get decl1Eta => '1η κλίση (η)';

  @override
  String get decl1AlphaLong => '1η κλίση (ᾱ)';

  @override
  String get decl1AlphaShort => '1η κλίση (ᾰ)';

  @override
  String get decl1MascHs => '1η κλίση αρσ. (ης)';

  @override
  String get decl1MascAs => '1η κλίση αρσ. (ας)';

  @override
  String get decl2Masc => '2η κλίση (ος)';

  @override
  String get decl2Neut => '2η κλίση (ον)';

  @override
  String get decl3Stop => '3η κλίση (κλειστό σύμφωνο)';

  @override
  String get decl3Nasal => '3η κλίση (ρινικό)';

  @override
  String get decl3Liquid => '3η κλίση (υγρό σύμφωνο)';

  @override
  String get decl3Sigma => '3η κλίση (σ-θέμα)';

  @override
  String get decl3VowelIs => '3η κλίση (ι-θέμα)';

  @override
  String get decl3VowelEus => '3η κλίση (ευ-θέμα)';

  @override
  String get decl3Nt => '3η κλίση (ντ-θέμα)';

  @override
  String get tabNouns => 'Ουσιαστικά';

  @override
  String get tabVerbs => 'Ρήματα';

  @override
  String get verbQuizTitle => 'Κλίση ρημάτων';

  @override
  String verbSubtitle(int count, String version) {
    return '$count ρήματα · v$version';
  }

  @override
  String verbFeedbackPartial(String answer) {
    return '◐ Σχεδόν! Ο τύπος είναι σωστός, αλλά ο τόνος είναι λάθος.\nΣωστό: $answer';
  }

  @override
  String get nextForm => 'Επόμενος τύπος →';

  @override
  String get verbFilterTense => 'Χρόνος';

  @override
  String get verbFilterVoice => 'Φωνή';

  @override
  String get verbAll => 'Όλα';

  @override
  String get tensePresent => 'ενέστωτας';

  @override
  String get tenseImperfect => 'παρατατικός';

  @override
  String get tenseFuture => 'μέλλοντας';

  @override
  String get tenseAorist => 'αόριστος';

  @override
  String get voiceActive => 'ενεργητική';

  @override
  String get voiceMiddlePassive => 'μέση-παθητική';

  @override
  String get voiceMiddle => 'μέση';

  @override
  String get voicePassive => 'παθητική';

  @override
  String get moodIndicative => 'οριστική';

  @override
  String get moodSubjunctive => 'υποτακτική';

  @override
  String get moodImperative => 'προστακτική';

  @override
  String buildVerbForm(
      String tense, String voice, String mood, String number, String person) {
    return 'Σχημάτισε $mood $tense, $voice φωνή, $personο πρόσωπο, $number:';
  }
}
