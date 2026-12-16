# Korda

[![Licenza](https://img.shields.io/github/license/marodriguezd/Korda?style=flat)](LICENSE) [![CI](https://img.shields.io/github/actions/workflow/status/marodriguezd/Korda/ci.yml?style=flat&label=CI)](https://github.com/marodriguezd/Korda/actions/workflows/ci.yml)

Contatore contemplativo di grani e motore di preghiera/mantra, offline-first e
multipiattaforma. **Linux · Windows · macOS · Android**, costruito con Flutter.

[English](README.md) · [Español](README_ES.md) · [Deutsch](README_DE.md) · [Français](README_FR.md) · **Italiano** · [中文](README_ZH.md)

Korda conta *grafi di strumenti*, non interi. Un mala di japa indù si gira al
grano Guru invece di attraversarlo; un rosario cattolico si dirama da una croce
pendente in cinque decine i cui misteri seguono il giorno della settimana; un
tasbih percorre tre fasi da 33 dhikr; una corda di concentrazione stoica cicla
quattro blocchi da cinque riflessioni.

## Download

I binari preconfezionati sono nella [pagina delle release](https://github.com/marodriguezd/Korda/releases):
un APK Android firmato, uno zip Windows x64, uno zip macOS arm64 e un tar.gz
Linux x64, ciascuno con il suo `.sha256`. I binari desktop non sono firmati,
quindi Windows SmartScreen e macOS Gatekeeper avviseranno al primo avvio.
Tutte le release pubblicate finora sono marcate come pre-release.

## Schermate

![Sessione di conteggio (desktop)](docs/screenshots/desktop-session-counting.png)

## Compilare dai sorgenti

Richiede l’SDK di Flutter (la CI fissa Flutter 3.47.7; il pubspec richiede
Dart ^3.13.5).

```bash
flutter pub get
flutter analyze          # deve essere pulito al 100%
flutter test             # la suite completa di test
flutter run -d linux     # oppure windows / macos / android
```

### Prerequisito su Linux desktop

`audioplayers_linux` si collega a GStreamer, quindi la compilazione desktop
ha bisogno dei suoi header di sviluppo (non installati di default):

```bash
sudo dnf install gstreamer1-devel gstreamer1-plugins-base-devel   # Fedora
sudo apt install libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev  # Debian/Ubuntu
```

`flutter test` e `flutter analyze` **non** ne hanno bisogno.

## Vincoli di progettazione

1. **Zero generazione di codice.** Niente `build_runner`, niente `freezed`,
   niente `json_serializable`, niente `riverpod_generator`, niente `drift`.
   Ogni modello è una classe immutabile scritta a mano, con serializzazione
   esplicita `toMap` / `fromMap`; lo stato è semplice `flutter_riverpod` con
   `Notifier` / `AsyncNotifier`; la persistenza è SQL grezzo tramite `sqflite`
   (+ `sqflite_common_ffi` su desktop).
2. **Zero asset binari esterni.** Nessun `.png` né `.mp3` viene distribuito
   come contenuto dell’app; gli unici file raster nel repository sono le icone
   di avvio delle piattaforme.
   * I grani (lobi di rudraksha, venature di sandalo e ulivo, madreperla,
     sfaccettature d’ambra, butteratura di basalto opaco, pagliuzze di pirite
     nel lapislazzuli, la nappa del Guru, la croce smussata, il grano Imam
     allungato, la chiave di volta stoica) sono disegnati in modo procedurale
     con `CustomPainter`.
   * Clic, tintinnii e campane sono sintetizzati in memoria come buffer
     RIFF/WAVE validi a 44,1 kHz, 16 bit, mono, e riprodotti dalla memoria
     tramite `BytesSource`.
3. **Un motore di sequenze a grafi e macchine a stati**, non un `count++`. Le
   regole canoniche di percorrenza sono in
   `lib/domain/services/sequence_engine.dart`.

## Struttura

```
lib/
├── main.dart                    avvio: factory FFI → schema+semi → ProviderScope
├── app.dart                     MaterialApp + shell a 3 destinazioni
├── domain/                      strato dei contratti (modelli + motore + interfaccia di archiviazione)
├── data/                        repository SQLite, catalogo seme in sei lingue, backup JSON
├── theme/                       temi Chameleon + motore di vocabolario ES/EN/DE/FR/IT/ZH
├── canvas/                      fisica dei grani, pittore procedurale dei grani, minimappa della topologia
├── sensory/                     sintesi WAV PCM, aptica, input hardware, VAD a cadenza vocale
└── presentation/                grafo Riverpod, schermate, widget condivisi
```

## Semantica canonica di percorrenza

### `circularLoop` (mala di japa, tasbih, corda di concentrazione)

Il nodo `0` è il terminale di testa (Guru / Imam / Croce); i grani che contano
sono `1 … lastIndex`. Completare `lastIndex` chiude il giro e aumenta
`currentRound`.

* Con `reverseOnLoop: true` il motore **non** attraversa il grano di testa:
  inverte `isReversedDirection`, torna indietro a `lastIndex - 1` ed emette un
  `GuruTurnaroundEvent` (la *svolta Sumeru*). Tornato al primo grano che conta,
  riparte in avanti: la corda va avanti e indietro e il grano di testa non
  viene mai ricontato.
* Con `reverseOnLoop: false` il giro riparte dal primo grano che conta.
* Un ciclo senza testa (la misbaha da 33) siede il praticante sul grano 1,
  quindi un giro completo da 33 grani sono 32 tocchi.

### `branchedRosary` (rosario, chotki)

Percorrenza strettamente lineare. Arrivare sul nodo finale imposta
`isCompleted` ed emette `instrumentCompleted`.

`totalBeadsInSession` aumenta di uno a ogni transizione su un nodo nuovo e
diminuisce (con pavimento a zero) a ogni `stepBack`.

## Note e deviazioni

* `lib/canvas/bead_Physics_controller.dart` dello schizzo originale si chiama
  `bead_physics_controller.dart`: la maiuscola iniziale inciampa nel lint
  `file_names` dell’analizzatore, e questo progetto richiede un
  `flutter analyze` pulito al 100%.
* È stato aggiunto `flutter_localizations` (una dipendenza dell’**SDK** di
  Flutter, non un pacchetto di terze parti). Senza i suoi delegate, qualsiasi
  `locale` non inglese fa fallire ogni widget Material con l’assert
  `No MaterialLocalizations found`. L’app esce in sei lingue (ES/EN/DE/FR/IT/ZH)
  per progettazione, quindi è un requisito, non un’opzione. I testi propri di
  Korda restano scritti a mano in `lib/theme/localization_strings.dart`.
* Non è incluso alcun plugin per il microfono (aggiungerebbe una dipendenza
  nativa fuori dall’insieme minimo concordato). `VoiceCadenceDetector` consuma
  uno `Stream<double>` innestabile di valori RMS in dB, e la schermata di
  sessione lo alimenta con il `CadenceSimulator` deterministico, così la
  funzione resta calibrabile e testabile ovunque. Collegare un vero adattatore
  microfono è una chiamata `attachSource` di una riga.
* `StorageRepository.loadCompletionLogs(limit: 0)` significa *nessun limite*;
  l’esportazione JSON ci si appoggia. Documentato in
  `lib/domain/services/storage_repository.dart`.

## Suite di test

| Suite | Copre |
| --- | --- |
| `sequence_engine_test.dart` | mala da 108 grani + svolta, giro inverso, inversione di `stepBack`, intro del rosario/5 decine/intestazioni dei misteri, fasi 33×3 del tasbih, chotki, corda stoica |
| `seed_catalog_test.dart` | integrità del catalogo, ogni preghiera referenziata si risolve, completezza in tutte e sei le lingue distribuite, scritture originali |
| `json_portability_test.dart` | andata e ritorno del codec dei bundle, rifiuto dei documenti malformati, export/import, `replaceExisting` |
| `sqlite_storage_repository_test.dart` | database reale `sqflite_common_ffi`: schema, semina, upsert, ripresa del cursore, limiti della cronologia, impostazioni, export JSON, aggiornamento dei semi e rotazione dei misteri del Rosario |
| `sensory_test.dart` | validità degli header RIFF/WAVE + durate, determinismo della macchina a stati VAD, riaccordatura in tempo reale e corse di attach |
| `presentation_smoke_test.dart` | l’app si avvia, navigazione del catalogo, cambio di tradizione, persistenza di avanzamento/arretramento dei grani, accredito degli obiettivi, grafo dei provider su SQLite reale |
| `guardrails_test.dart` | guardrail di casa: standard di identità dell’app, igiene della firma, zero asset impacchettati, il gauntlet e la CI sono lo stesso script |

## Licenza

Korda è software libero sotto la GNU General Public License v3.0. Il testo
completo è in [LICENSE](LICENSE).
