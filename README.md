# MyMedz v0.1

Medikamenten-Tracker für Android (Flutter). Alle Daten liegen lokal auf dem Handy (SQLite).

## Funktionen

- **Heute-Ansicht**: Fortschrittsring, nächste Einnahme mit Countdown, Wochenleiste, Zeitleiste nach Tageszeit.
  Wischen nach rechts = genommen, nach links = auslassen.
- **Einnahmepläne**: täglich, an Wochentagen, alle X Tage/Wochen/Monate/Stunden, bei Bedarf. Start-/Enddatum
  oder „für X Tage“.
- **Digitale 3D-Pillenbox**: 7 Tage × Früh/Mittag/Abend/Nacht, Deckel in Tagesfarben, Pillen im Farbcode.
  Wischen dreht die Box, Tippen öffnet ein Fach.
- **Farbe + Label** pro Medikament, mit drehender 3D-Pillenvorschau.
- **Erinnerungen** mit den Aktionen „Genommen“, „Später“ und „Überspringen“ direkt in der Benachrichtigung,
  dazu eine „Vergessen?“-Nachfrage.
- **Vergessene Einnahmen** werden nach einer einstellbaren Frist automatisch vermerkt (eigene Liste, Nachtragen,
  Notizen).
- **Optional**: Vorrat mit Nachfüllerinnerung, Tageshöchstdosis, Höchstmenge im Zeitraum (z. B. 10× in 30 Tagen),
  Mindestabstand, Ausschleichen in Stufen.
- **Statistik**: Einnahmetreue, Serien, Tagesverlauf, 12-Wochen-Kalender, Auswertung pro Medikament, Uhrzeiten
  vergessener Einnahmen.
- **PDF-Bericht** für den Arzt.
- **Infos on demand**: Wikipedia (deutsch), openFDA-Beipackzettel (englisch), Links zu Gelbe Liste, PharmNet.Bund
  und EMA. Beipackzettel-PDFs lassen sich per Link oder Datei offline speichern.
- **Übertragung**: verschlüsselte Backup-Datei (Passwort, AES-256-GCM) oder direkt per QR-Code im selben WLAN.
- **Profile** (z. B. für Kinder oder Eltern), **App-Sperre** per Fingerabdruck, **Homescreen-Widget**, Dark Mode.

## Entwicklung

```
flutter pub get
flutter test
flutter run
flutter build apk --release
```

Die Datumslogik liegt in `lib/logic/schedule_engine.dart` und ist in `test/` abgedeckt.
