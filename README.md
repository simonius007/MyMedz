# MyMedz v0.4.2

Medikamenten-Tracker für Android (Flutter). Alle Daten liegen lokal auf dem Handy (SQLite).

## Funktionen

- **Heute-Ansicht**: Fortschrittsring, nächste Einnahme mit Countdown, Wochenleiste, Zeitleiste nach Tageszeit.
  Wischen nach rechts = genommen, nach links = auslassen.
- **Einnahmepläne**: täglich, an Wochentagen, alle X Tage/Wochen/Monate/Stunden, bei Bedarf. Start-/Enddatum
  oder „für X Tage“.
- **Digitale Pillenbox**: 7 Tage × Früh/Mittag/Abend/Nacht, frontal, Deckel in Tagesfarben, Pillen im Farbcode.
  Tippen öffnet ein Fach (3D-Deckel).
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

- **Update-Suche**: Beim Start fragt die App die neueste GitHub-Release ab und bietet bei einer neueren Version
  einen direkten Download-Link an.
- **„Vergessen“** lässt sich direkt an jedem Eintrag vermerken. Die Liste „Vergessene Einnahmen“ sammelt nur
  unbestätigte Vorfälle.

## Neue Version veröffentlichen

1. Version in `pubspec.yaml` und `appVersion` in `lib/ui/theme.dart` anheben. Die Build-Nummer hinter dem `+`
   ergibt sich aus der Version: `10000 + MAJOR·10000 + MINOR·100 + PATCH`, also 0.4.1 → `0.4.1+10401`,
   1.2.3 → `1.2.3+20203`. So steigt sie immer, und mit dem ABI-Aufschlag von `--split-per-abi`
   (arm64 +2000) liegt jede Version über allen bisherigen Builds (höchster alter Wert: 4004).
2. `flutter build apk --release --split-per-abi` (Signatur aus `android/key.properties`).
3. Auf GitHub eine Release mit Tag `vX.Y.Z` anlegen und `app-arm64-v8a-release.apk` anhängen.

Die Update-Suche läuft ohne Anmeldung. Sie findet Releases daher nur, wenn sie öffentlich abrufbar sind:
bei einem privaten Repo antwortet GitHub mit 404 und die App zeigt nichts an.

## Entwicklung

```
flutter pub get
flutter test
flutter run
flutter build apk --release
```

Die Datumslogik liegt in `lib/logic/schedule_engine.dart` und ist in `test/` abgedeckt.
