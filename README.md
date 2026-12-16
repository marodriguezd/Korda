# Korda

[![License](https://img.shields.io/github/license/marodriguezd/Korda?style=flat)](LICENSE) [![CI](https://img.shields.io/github/actions/workflow/status/marodriguezd/Korda/ci.yml?style=flat&label=CI)](https://github.com/marodriguezd/Korda/actions/workflows/ci.yml)

Offline-first, multiplatform contemplative bead counter and prayer/mantra engine.
**Linux · Windows · macOS · Android**, built with Flutter.

**English** · [Español](README_ES.md) · [Deutsch](README_DE.md) · [Français](README_FR.md) · [Italiano](README_IT.md) · [中文](README_ZH.md)

Korda counts *instrument graphs*, not integers. A Hindu japa mala turns itself
around at the Guru bead instead of crossing it; a Catholic rosary branches from a
pendant cross into five decades whose mysteries follow the weekday; a tasbih
walks three phases of 33 dhikr; a Stoic focus rope cycles four blocks of five
reflections.

## Download

Prebuilt binaries are on the [releases page](https://github.com/marodriguezd/Korda/releases):
a signed Android APK, a Windows x64 zip, a macOS arm64 zip and a Linux x64
tar.gz, each with its own `.sha256`. The desktop binaries are unsigned, so
Windows SmartScreen and macOS Gatekeeper will warn on first launch. Every
release so far is marked as a pre-release.

## Screenshots

![Counting session (desktop)](docs/screenshots/desktop-session-counting.png)

## Build from source

Requires the Flutter SDK (CI pins Flutter 3.47.7; the pubspec requires
Dart ^3.13.5).

```bash
flutter pub get
flutter analyze          # must be 100% clean
flutter test             # the full test suite
flutter run -d linux     # or windows / macos / android
```

### Desktop Linux prerequisite

`audioplayers_linux` links against GStreamer, so the desktop build needs its
development headers (not installed by default):

```bash
sudo dnf install gstreamer1-devel gstreamer1-plugins-base-devel   # Fedora
sudo apt install libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev  # Debian/Ubuntu
```

`flutter test` and `flutter analyze` do **not** need it.

## Design constraints

1. **Zero codegen.** No `build_runner`, no `freezed`, no `json_serializable`, no
   `riverpod_generator`, no `drift`. Every model is a handwritten immutable class
   with explicit `toMap` / `fromMap` serialization; state is plain
   `flutter_riverpod` `Notifier` / `AsyncNotifier`; persistence is raw SQL through
   `sqflite` (+ `sqflite_common_ffi` on desktop).
2. **Zero external binary assets.** No `.png` or `.mp3` ships as app content;
   the only raster files in the repository are the platform launcher icons.
   * Beads (rudraksha lobes, sandalwood/olive grain, mother-of-pearl nacre,
     amber facets, matte basalt pitting, lapis pyrite flecks, the Guru tassel,
     the beveled cross, the elongated Imam bead, the Stoic keystone) are drawn
     procedurally with `CustomPainter`.
   * Clicks, chimes and bells are synthesized in memory as valid 44.1 kHz 16-bit
     mono RIFF/WAVE byte buffers and played from memory via `BytesSource`.
3. **A graph/state-machine sequence engine**, not a `count++`. See
   `lib/domain/services/sequence_engine.dart` for the canonical traversal rules.

## Layout

```
lib/
├── main.dart                    boot: FFI factory → schema+seed → ProviderScope
├── app.dart                     MaterialApp + 3-destination shell
├── domain/                      contract layer (models + engine + storage interface)
├── data/                        SQLite repository, six-language seed catalog, JSON backup
├── theme/                       Chameleon themes + ES/EN/DE/FR/IT/ZH vocabulary engine
├── canvas/                      bead physics, procedural bead painter, topology mini-map
├── sensory/                     PCM WAV synth, haptics, hardware input, voice-cadence VAD
└── presentation/                Riverpod graph, screens, shared widgets
```

## Canonical traversal semantics

### `circularLoop` (japa mala, tasbih, focus rope)

Node `0` is the head terminal (Guru / Imam / Cross); the counting beads are
`1 … lastIndex`. Finishing `lastIndex` closes the round and bumps `currentRound`.

* With `reverseOnLoop: true` the engine does **not** cross the head bead: it
  flips `isReversedDirection`, steps back to `lastIndex - 1` and fires a
  `GuruTurnaroundEvent` (the *Sumeru turnaround*). Arriving back at the first
  counting bead flips forward again, so the cord ping-pongs and the head bead is
  never re-counted.
* With `reverseOnLoop: false` the round restarts at the first counting bead.
* A headless loop (the 33-bead misbaha) seats the practitioner on bead 1, so a
  full 33-bead round is 32 touches.

### `branchedRosary` (rosary, chotki)

Strict linear traversal. Landing on the final node sets `isCompleted` and fires
`instrumentCompleted`.

`totalBeadsInSession` increments by one for every transition onto a new node and
decrements (floored at zero) for every `stepBack`.

## Notes and deviations

* `lib/canvas/bead_Physics_controller.dart` from the original sketch is named
  `bead_physics_controller.dart`: the leading capital trips the analyzer's
  `file_names` lint, and this project gates on a 100% clean `flutter analyze`.
* `flutter_localizations` (a Flutter **SDK** dependency, not a third-party
  package) was added. Without its delegates, any non-English `locale` makes every
  Material widget assert with `No MaterialLocalizations found`. The app
  ships in six languages (ES/EN/DE/FR/IT/ZH) by design, so this is required,
  not optional. Korda's own copy is
  still hand-authored in `lib/theme/localization_strings.dart`.
* No microphone plugin is bundled (it would add a native dependency outside the
  agreed minimal set). `VoiceCadenceDetector` consumes a pluggable
  `Stream<double>` of RMS dB values, and the session screen feeds it the
  deterministic `CadenceSimulator` so the feature stays calibratable and testable
  everywhere. Dropping in a real mic adapter is a one-line `attachSource` call.
* `StorageRepository.loadCompletionLogs(limit: 0)` means *no limit*; the JSON
  export relies on it. Documented in `lib/domain/services/storage_repository.dart`.

## Test suite

| Suite | Covers |
| --- | --- |
| `sequence_engine_test.dart` | 108-bead mala + turnaround, reversed round, `stepBack` inversion, rosary intro/5 decades/mystery headers, tasbih 33×3 phases, chotki, Stoic rope |
| `seed_catalog_test.dart` | catalog integrity, every referenced prayer resolves, completeness in all six shipped languages, original scripts |
| `json_portability_test.dart` | bundle codec round-trip, malformed-document rejection, export/import, `replaceExisting` |
| `sqlite_storage_repository_test.dart` | real `sqflite_common_ffi` database: schema, seeding, upserts, cursor resume, history limits, settings, JSON export, seed refresh and Rosary mystery rotation |
| `sensory_test.dart` | RIFF/WAVE header validity + durations, VAD state machine determinism, live retune and attach races |
| `presentation_smoke_test.dart` | app boots, catalog browsing, tradition switching, bead advance/step-back persistence, goal crediting, real-SQLite provider graph |
| `guardrails_test.dart` | house guardrails: app identity standard, signing hygiene, no bundled assets, gauntlet and CI are the same script |

## License

Korda is free software under the GNU General Public License v3.0. See
[LICENSE](LICENSE) for the full text.
