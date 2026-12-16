# Korda

[![Licence](https://img.shields.io/github/license/marodriguezd/Korda?style=flat)](LICENSE) [![CI](https://img.shields.io/github/actions/workflow/status/marodriguezd/Korda/ci.yml?style=flat&label=CI)](https://github.com/marodriguezd/Korda/actions/workflows/ci.yml)

Compteur de grains contemplatif et moteur de prière/mantra, hors ligne d’abord,
multiplateforme. **Linux · Windows · macOS · Android**, construit avec Flutter.

[English](README.md) · [Español](README_ES.md) · [Deutsch](README_DE.md) · **Français** · [Italiano](README_IT.md) · [中文](README_ZH.md)

Korda compte des *graphes d’instruments*, pas des entiers. Un mala de japa
hindou fait demi-tour à la perle Guru au lieu de la franchir ; un chapelet
catholique se ramifie depuis une croix pendante en cinq dizaines dont les
mystères suivent le jour de la semaine ; un tasbih parcourt trois phases de
33 dhikr ; une corde de concentration stoïcienne cycle quatre blocs de cinq
réflexions.

## Téléchargement

Les binaires préconstruits sont sur la [page des releases](https://github.com/marodriguezd/Korda/releases) :
un APK Android signé, un zip Windows x64, un zip macOS arm64 et un tar.gz
Linux x64, chacun avec son `.sha256`. Les binaires de bureau ne sont pas
signés : Windows SmartScreen et macOS Gatekeeper avertiront donc au premier
lancement. Toutes les releases publiées jusqu’ici sont marquées comme
pre-release.

## Captures d'écran

![Session de comptage (bureau)](docs/screenshots/desktop-session-counting.png)

## Compiler depuis les sources

Requiert le SDK Flutter (la CI épingle Flutter 3.47.7 ; le pubspec exige
Dart ^3.13.5).

```bash
flutter pub get
flutter analyze          # doit être propre à 100 %
flutter test             # la suite de tests complète
flutter run -d linux     # ou windows / macos / android
```

### Prérequis Linux de bureau

`audioplayers_linux` se lie à GStreamer : la compilation de bureau a donc
besoin de ses en-têtes de développement (absents par défaut) :

```bash
sudo dnf install gstreamer1-devel gstreamer1-plugins-base-devel   # Fedora
sudo apt install libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev  # Debian/Ubuntu
```

`flutter test` et `flutter analyze` n’en ont **pas** besoin.

## Contraintes de conception

1. **Zéro génération de code.** Ni `build_runner`, ni `freezed`, ni
   `json_serializable`, ni `riverpod_generator`, ni `drift`. Chaque modèle est
   une classe immuable écrite à la main, avec une sérialisation explicite
   `toMap` / `fromMap` ; l’état est du `flutter_riverpod` ordinaire en
   `Notifier` / `AsyncNotifier` ; la persistance est du SQL brut via `sqflite`
   (+ `sqflite_common_ffi` sur le bureau).
2. **Zéro ressource binaire externe.** Aucun `.png` ni `.mp3` n’est livré
   comme contenu de l’app ; les seuls fichiers raster du dépôt sont les icônes
   de lanceur des plateformes.
   * Les grains (lobes de rudraksha, veines de santal et d’olivier, nacre de
     mère-perle, facettes d’ambre, piqûres de basalte mat, paillettes de pyrite
     du lapis, le gland du Guru, la croix biseautée, la perle Imam allongée, la
     clé de voûte stoïcienne) sont dessinés de façon procédurale avec
     `CustomPainter`.
   * Clics, tintements et cloches sont synthétisés en mémoire comme des
     tampons RIFF/WAVE valides à 44,1 kHz, 16 bits, mono, et lus depuis la
     mémoire via `BytesSource`.
3. **Un moteur de séquences en graphes et machines à états**, pas un `count++`.
   Les règles canoniques de parcours sont dans
   `lib/domain/services/sequence_engine.dart`.

## Arborescence

```
lib/
├── main.dart                    amorce : fabrique FFI → schéma+semences → ProviderScope
├── app.dart                     MaterialApp + coquille à 3 destinations
├── domain/                      couche contrats (modèles + moteur + interface de stockage)
├── data/                        dépôt SQLite, catalogue semence en six langues, sauvegarde JSON
├── theme/                       thèmes Chameleon + moteur de vocabulaire ES/EN/DE/FR/IT/ZH
├── canvas/                      physique des grains, peintre procédural de grains, mini-carte de topologie
├── sensory/                     synthèse WAV PCM, haptique, entrée matérielle, VAD par cadence vocale
└── presentation/                graphe Riverpod, écrans, widgets partagés
```

## Sémantique canonique de parcours

### `circularLoop` (mala de japa, tasbih, corde de concentration)

Le nœud `0` est le terminal de tête (Guru / Imam / Croix) ; les grains qui
comptent sont `1 … lastIndex`. Terminer `lastIndex` clôt le tour et incrémente
`currentRound`.

* Avec `reverseOnLoop: true`, le moteur ne franchit **pas** le grain de tête :
  il inverse `isReversedDirection`, recule à `lastIndex - 1` et émet un
  `GuruTurnaroundEvent` (le *demi-tour Sumeru*). Revenu au premier grain qui
  compte, il repart en avant : la corde fait l’aller-retour et le grain de tête
  n’est jamais recompté.
* Avec `reverseOnLoop: false`, le tour redémarre au premier grain qui compte.
* Une boucle sans tête (la misbaha de 33) assoit le pratiquant sur le grain 1 :
  un tour complet de 33 grains fait donc 32 touches.

### `branchedRosary` (chapelet, chotki)

Parcours strictement linéaire. Atterrir sur le nœud final pose `isCompleted`
et émet `instrumentCompleted`.

`totalBeadsInSession` s’incrémente d’un à chaque transition vers un nouveau
nœud et se décrémente (plancher à zéro) à chaque `stepBack`.

## Notes et écarts

* `lib/canvas/bead_Physics_controller.dart` de l’esquisse d’origine s’appelle
  `bead_physics_controller.dart` : la majuscule initiale heurte le lint
  `file_names` de l’analyseur, et ce projet exige un `flutter analyze` propre
  à 100 %.
* `flutter_localizations` a été ajouté (une dépendance du **SDK** Flutter, pas
  un paquet tiers). Sans ses delegates, toute `locale` non anglaise fait
  échouer chaque widget Material avec un assert `No MaterialLocalizations found`.
  L’app paraît en six langues (ES/EN/DE/FR/IT/ZH) par conception : c’est donc
  requis, pas optionnel. Les textes propres à Korda restent écrits à la main
  dans `lib/theme/localization_strings.dart`.
* Aucun plugin de microphone n’est inclus (il ajouterait une dépendance native
  hors de l’ensemble minimal convenu). `VoiceCadenceDetector` consomme un
  `Stream<double>` enfichable de valeurs RMS en dB, et l’écran de session
  l’alimente avec le `CadenceSimulator` déterministe pour que la fonction
  reste calibrable et testable partout. Brancher un vrai adaptateur micro
  tient en un appel `attachSource` d’une ligne.
* `StorageRepository.loadCompletionLogs(limit: 0)` signifie *aucune limite* ;
  l’export JSON s’appuie dessus. Documenté dans
  `lib/domain/services/storage_repository.dart`.

## Suite de tests

| Suite | Couvre |
| --- | --- |
| `sequence_engine_test.dart` | mala de 108 grains + demi-tour, tour inversé, inversion de `stepBack`, intro du chapelet/5 dizaines/en-têtes de mystères, phases 33×3 du tasbih, chotki, corde stoïcienne |
| `seed_catalog_test.dart` | intégrité du catalogue, chaque prière référencée se résout, complétude dans les six langues livrées, écritures d’origine |
| `json_portability_test.dart` | aller-retour du codec de bundle, rejet des documents malformés, export/import, `replaceExisting` |
| `sqlite_storage_repository_test.dart` | vraie base `sqflite_common_ffi` : schéma, semis, upserts, reprise du curseur, limites d’historique, réglages, export JSON, rafraîchissement des semences et rotation des mystères du Chapelet |
| `sensory_test.dart` | validité des en-têtes RIFF/WAVE + durées, déterminisme de la machine à états VAD, réaccordage en direct et courses d’attach |
| `presentation_smoke_test.dart` | l’app démarre, navigation dans le catalogue, changement de tradition, persistance de l’avance/recul des grains, crédit d’objectifs, graphe de providers sur SQLite réel |
| `guardrails_test.dart` | garde-fous de la maison : standard d’identité de l’app, hygiène de signature, zéro ressource embarquée, le gauntlet et la CI sont le même script |

## Licence

Korda est un logiciel libre sous licence publique générale GNU v3.0. Le texte
complet est dans [LICENSE](LICENSE).
