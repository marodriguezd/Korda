# Korda

[![Lizenz](https://img.shields.io/github/license/marodriguezd/Korda?style=flat)](LICENSE) [![CI](https://img.shields.io/github/actions/workflow/status/marodriguezd/Korda/ci.yml?style=flat&label=CI)](https://github.com/marodriguezd/Korda/actions/workflows/ci.yml)

Kontemplativer Perlenzähler und Gebets-/Mantra-Engine, offline-first und
multiplattform. **Linux · Windows · macOS · Android**, gebaut mit Flutter.

[English](README.md) · [Español](README_ES.md) · **Deutsch** · [Français](README_FR.md) · [Italiano](README_IT.md) · [中文](README_ZH.md)

Korda zählt *Instrumentengraphen*, keine Ganzzahlen. Eine hinduistische
Japa-Mala kehrt an der Guru-Perle um, statt sie zu überqueren; ein katholischer
Rosenkranz verzweigt sich von einem Anhängerkreuz in fünf Gesätze, deren
Geheimnisse dem Wochentag folgen; eine Tasbih durchläuft drei Phasen zu je
33 Dhikr; ein stoischer Fokusknoten durchläuft vier Blöcke zu je fünf
Betrachtungen.

## Download

Fertige Binärdateien liegen auf der [Releases-Seite](https://github.com/marodriguezd/Korda/releases):
eine signierte Android-APK, ein Windows-x64-Zip, ein macOS-arm64-Zip und ein
Linux-x64-tar.gz, jedes mit seiner eigenen `.sha256`. Die Desktop-Binärdateien
sind unsigniert, daher warnen Windows SmartScreen und macOS Gatekeeper beim
ersten Start. Alle bisherigen Releases sind als Pre-release markiert.

## Screenshots

![Zählsitzung (Desktop)](docs/screenshots/desktop-session-counting.png)

## Aus dem Quellcode bauen

Erfordert das Flutter-SDK (die CI pinnt Flutter 3.47.7; das Pubspec verlangt
Dart ^3.13.5).

```bash
flutter pub get
flutter analyze          # muss 100 % sauber sein
flutter test             # die vollständige Testsuite
flutter run -d linux     # oder windows / macos / android
```

### Voraussetzung unter Desktop-Linux

`audioplayers_linux` linkt gegen GStreamer, daher braucht der Desktop-Build
dessen Entwicklungs-Header (standardmäßig nicht installiert):

```bash
sudo dnf install gstreamer1-devel gstreamer1-plugins-base-devel   # Fedora
sudo apt install libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev  # Debian/Ubuntu
```

`flutter test` und `flutter analyze` brauchen sie **nicht**.

## Designvorgaben

1. **Null Codegenerierung.** Kein `build_runner`, kein `freezed`, kein
   `json_serializable`, kein `riverpod_generator`, kein `drift`. Jedes Modell
   ist eine handgeschriebene, unveränderliche Klasse mit expliziter
   `toMap`- / `fromMap`-Serialisierung; der Zustand ist schlichtes
   `flutter_riverpod` mit `Notifier` / `AsyncNotifier`; die Persistenz ist rohes
   SQL über `sqflite` (+ `sqflite_common_ffi` auf dem Desktop).
2. **Null externe Binär-Assets.** Kein `.png` oder `.mp3` wird als
   App-Inhalt ausgeliefert; die einzigen Rasterdateien im Repository sind die
   Launcher-Icons der Plattformen.
   * Perlen (Rudraksha-Loben, Sandelholz-/Olivenmaserung, Perlmutt-Nacre,
     Bernsteinfacetten, matte Basalt-Poren, Lapislazuli-Pyritflecken, die
     Guru-Quaste, das abgeschrägte Kreuz, die längliche Imam-Perle, der
     stoische Schlussstein) werden prozedural mit `CustomPainter` gezeichnet.
   * Klicks, Glöckchen und Glocken werden im Speicher als gültige
     RIFF/WAVE-Puffer (44,1 kHz, 16 Bit, Mono) synthetisiert und per
     `BytesSource` aus dem Speicher abgespielt.
3. **Eine Sequenz-Engine aus Graphen und Zustandsmaschinen**, kein `count++`.
   Die kanonischen Durchlaufregeln stehen in
   `lib/domain/services/sequence_engine.dart`.

## Aufbau

```
lib/
├── main.dart                    Boot: FFI-Factory → Schema+Seeds → ProviderScope
├── app.dart                     MaterialApp + Shell mit 3 Zielen
├── domain/                      Vertragsschicht (Modelle + Engine + Storage-Interface)
├── data/                        SQLite-Repository, Seed-Katalog in sechs Sprachen, JSON-Backup
├── theme/                       Chameleon-Themes + Vokabel-Engine ES/EN/DE/FR/IT/ZH
├── canvas/                      Perlenphysik, prozeduraler Perlen-Painter, Topologie-Minikarte
├── sensory/                     PCM-WAV-Synthese, Haptik, Hardware-Eingabe, Sprachkadenz-VAD
└── presentation/                Riverpod-Graph, Screens, gemeinsame Widgets
```

## Kanonische Durchlaufsemantik

### `circularLoop` (Japa-Mala, Tasbih, Fokusknoten)

Knoten `0` ist das Kopfende (Guru / Imam / Kreuz); die Zählperlen sind
`1 … lastIndex`. Wer `lastIndex` vollendet, schließt die Runde und erhöht
`currentRound`.

* Mit `reverseOnLoop: true` überquert die Engine die Kopfperle **nicht**: Sie
  kippt `isReversedDirection`, geht auf `lastIndex - 1` zurück und feuert ein
  `GuruTurnaroundEvent` (die *Sumeru-Umkehr*). An der ersten Zählperle angekommen,
  geht es wieder vorwärts; die Schnur pendelt, und die Kopfperle wird nie erneut
  gezählt.
* Mit `reverseOnLoop: false` beginnt die Runde wieder an der ersten Zählperle.
* Eine kopflose Schleife (die Misbaha mit 33) setzt den Übenden auf Perle 1,
  sodass eine volle Runde mit 33 Perlen 32 Berührungen hat.

### `branchedRosary` (Rosenkranz, Chotki)

Strikt linearer Durchlauf. Das Landen auf dem letzten Knoten setzt
`isCompleted` und feuert `instrumentCompleted`.

`totalBeadsInSession` steigt um eins bei jedem Übergang auf einen neuen Knoten
und sinkt (mit Boden bei null) bei jedem `stepBack`.

## Hinweise und Abweichungen

* `lib/canvas/bead_Physics_controller.dart` aus der ursprünglichen Skizze heißt
  `bead_physics_controller.dart`: Der führende Großbuchstabe stolpert über den
  `file_names`-Lint des Analyzers, und dieses Projekt verlangt ein zu 100 %
  sauberes `flutter analyze`.
* `flutter_localizations` wurde hinzugefügt (eine Abhängigkeit des
  **Flutter-SDK**, kein Drittanbieter-Paket). Ohne seine Delegates löst jede
  nicht-englische `locale` bei jedem Material-Widget einen Assert mit
  `No MaterialLocalizations found` aus. Die App erscheint konstruktionsbedingt
  in sechs Sprachen (ES/EN/DE/FR/IT/ZH), also ist es Pflicht, keine Option.
  Kordas eigene Texte bleiben handgeschrieben in
  `lib/theme/localization_strings.dart`.
* Kein Mikrofon-Plugin ist an Bord (es würde eine native Abhängigkeit außerhalb
  des vereinbarten Minimalsets hinzufügen). `VoiceCadenceDetector` konsumiert
  einen steckbaren `Stream<double>` mit RMS-dB-Werten, und der Sitzungs-Screen
  füttert ihn mit dem deterministischen `CadenceSimulator`, damit die Funktion
  überall kalibrier- und testbar bleibt. Einen echten Mikrofonadapter
  anzuschließen ist ein einzeiliger `attachSource`-Aufruf.
* `StorageRepository.loadCompletionLogs(limit: 0)` bedeutet *kein Limit*; der
  JSON-Export verlässt sich darauf. Dokumentiert in
  `lib/domain/services/storage_repository.dart`.

## Testsuite

| Suite | Abdeckung |
| --- | --- |
| `sequence_engine_test.dart` | Mala mit 108 Perlen + Umkehr, umgekehrte Runde, `stepBack`-Inversion, Rosenkranz-Intro/5 Gesätze/Geheimnis-Köpfe, Tasbih-Phasen 33×3, Chotki, stoischer Knoten |
| `seed_catalog_test.dart` | Katalogintegrität, jedes referenzierte Gebet löst auf, Vollständigkeit in allen sechs ausgelieferten Sprachen, Originalschriften |
| `json_portability_test.dart` | Bundle-Codec-Roundtrip, Zurückweisung fehlerhafter Dokumente, Export/Import, `replaceExisting` |
| `sqlite_storage_repository_test.dart` | echte `sqflite_common_ffi`-Datenbank: Schema, Seeding, Upserts, Cursor-Fortsetzung, Verlaufslimits, Einstellungen, JSON-Export, Seed-Auffrischung und Rosenkranz-Geheimnisrotation |
| `sensory_test.dart` | Gültigkeit der RIFF/WAVE-Header + Dauern, Determinismus der VAD-Zustandsmaschine, Live-Nachstimmung und Attach-Rennen |
| `presentation_smoke_test.dart` | App startet, Katalog durchsuchen, Traditionswechsel, Persistenz von Perlen-Vor/Rück, Zielgutschrift, Provider-Graph auf echtem SQLite |
| `guardrails_test.dart` | Haus-Leitplanken: Identitätsstandard der App, Signaturhygiene, keine gepackten Assets, Gauntlet und CI sind dasselbe Skript |

## Lizenz

Korda ist freie Software unter der GNU General Public License v3.0. Der
vollständige Text steht in [LICENSE](LICENSE).
