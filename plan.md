# Erweiterungsideen – Ancient Greek Trainer

Stand: 2026-12-08

## Ausgangslage

Die App trainiert aktuell die Deklination von 122 Substantiven (14 Typen der 1.–3. Dekl.)
mit fehlergewichteter Wortauswahl, Akzent-Toleranz (partial), optionalem Artikel,
Statistik mit Streak, Paradigma-Anzeige, griechischer Bildschirmtastatur und DE/EN-UI.

## Ideen nach Kategorie

### Lernstoff erweitern

| Idee | Kurzbeschreibung | Aufwand | Status |
|---|---|---|---|
| Verben konjugieren | Eigenes `verbs.json` analog zu `nouns.json`; Modi (Ind./Inf./Partizip), Zeiten (Präsens, Imperfekt, Aorist, Futur) für häufige Verben (λύω, είμί, οἶδα) | groß | offen |
| Adjektive | 3-endige Adjektive (ἀγαθός, -ή, -όν) + Komparation; Deklination wie Substantive, drei Geschlechter pro Lemma | mittel | offen |
| Pronomen & Artikel isoliert | Personal-, Demonstrativ-, Indefinita-Pronomen; Artikeltabelle als eigener kleiner Trainer | klein–mittel | offen |
| Satzmodus | Echte Sätze (z. B. Athenaze, NT) mit Lücke an deklinierter Form; Form einsetzen oder Kasus/Numerus bestimmen | mittel | offen |

### Lernmechanik

| Idee | Kurzbeschreibung | Aufwand | Status |
|---|---|---|---|
| Spaced Repetition | SM-2 oder Leitner pro Lemma/Kasus statt nur Fehlergewichtung; Felder `nextDue`, `interval`, `ease` | mittel | offen |
| Umgekehrter Modus | Form gegeben → Kasus/Numerus/Geschlecht bestimmen (statt Lemma → Form) | klein | umgesetzt |
| Multiple Choice | 4 Antwortoptionen pro Frage, gut für unterwegs | klein–mittel | offen |
| Strenger Akzent-Modus | Schalter: Akzente zwingend, „partial" entfällt | klein | umgesetzt |
| Zeitdruck-Modus | Optionaler Timer pro Frage mit Bonus für Schnelligkeit | klein | offen |
| Schwachstellen-Training | Filter: nur Lemmas mit höchsten errorCounts üben | klein | offen |

### Motivation & Statistik

| Idee | Kurzbeschreibung | Aufwand | Status |
|---|---|---|---|
| Statistik pro Deklinationstyp | Aufschlüsselung z. B. „3. Dekl. σ-Stämme: 82 %"; Daten liegen schon in `errorCounts` + `Noun.type` | klein–mittel | umgesetzt |
| Verlauf/Charts | Antworten pro Tag (30 Tage) als Balkendiagramm, z. B. mit `fl_chart` | mittel | umgesetzt |
| Achievements | „10 Wörter fehlerfrei", „7-Tage-Streak", „alle Lemmas einmal richtig" | mittel | offen |
| Wort des Tages + Widget | Tageswort inkl. Android-Homescreen-Widget | mittel | offen |
| Lernplan nach Lehrbuch | Vokabelpakete nach Kapiteln (z. B. Athenaze Lektion 1–5), Fortschritt pro Paket | mittel | offen |

### UX & Technik

| Idee | Kurzbeschreibung | Aufwand | Status |
|---|---|---|---|
| Vokabelliste/Browser | Alle Wörter durchsuchbar mit Paradigma-Ansicht, nur UI über vorhandenem Katalog | klein | umgesetzt |
| Eigene Wortlisten | Benutzerdefinierte Vokabeln anlegen + JSON Import/Export (auch Statistik-Backup) | mittel | offen |
| Text-to-Speech | `flutter_tts` mit griechischer Stimme für Aussprache | klein | offen |
| Autocomplete bei Eingabe | Formvorschläge ab erstem Buchstaben | klein–mittel | offen |
| Material You / Dynamic Color | System-Akzentfarbe auf Android 12+ | klein | offen |
| Weitere Shortcuts | z. B. „P" für Paradigma ein/ausblenden | trivial | offen |

## Priorisierte Roadmap

1. **Umgekehrter Modus** — klein, großer Lerneffekt (Formen im Text erkennen).
2. **Statistik pro Deklinationstyp + Verlauf-Chart** — motiviert, Daten sind vorhanden.
3. **Verben** — größtes Feature, natürlicher nächster Schritt; eigenes `verbs.json`.
4. Danach: Spaced Repetition, Satzmodus, Adjektive, eigene Wortlisten.

## Offene Fragen

- Soll SRS das bestehende Fehlergewichtungs-System ersetzen oder parallel laufen?
- Welche Verben zuerst (nur -ω-Verben im Präsens/Aorist oder direkt gemischte Themen)?
- Satzmodus: eigene kuratierte Sätze oder Import fremder Texte?
