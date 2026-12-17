# Korda

[![Licencia](https://img.shields.io/github/license/marodriguezd/Korda?style=flat)](LICENSE) [![CI](https://img.shields.io/github/actions/workflow/status/marodriguezd/Korda/ci.yml?style=flat&label=CI)](https://github.com/marodriguezd/Korda/actions/workflows/ci.yml)

Contador contemplativo de cuentas y motor de oración/mantra, sin conexión y
multiplataforma. **Linux · Windows · macOS · Android**, hecho con Flutter.

[English](README.md) · **Español** · [Deutsch](README_DE.md) · [Français](README_FR.md) · [Italiano](README_IT.md) · [中文](README_ZH.md)

Korda cuenta *grafos de instrumento*, no enteros. Un mala de japa hindú se da la
vuelta en la cuenta Gurú en lugar de cruzarla; un rosario católico se ramifica
desde una cruz colgante en cinco decenas cuyos misterios siguen el día de la
semana; un tasbih recorre tres fases de 33 dhikr; una cuerda de enfoque estoica
cicla cuatro bloques de cinco reflexiones.

## Descarga

Los binarios preconstruidos están en la [página de releases](https://github.com/marodriguezd/Korda/releases):
un APK de Android firmado, un zip x64 de Windows, un zip arm64 de macOS y un
tar.gz x64 de Linux, cada uno con su `.sha256`. Los binarios de escritorio no
están firmados, así que Windows SmartScreen y macOS Gatekeeper avisarán en el
primer arranque. Todas las releases publicadas hasta ahora están marcadas como
pre-release.

## Capturas de pantalla

![Sesión de conteo (escritorio)](docs/screenshots/desktop-session-counting.png)

## Compilar desde el código

Requiere el SDK de Flutter (la CI fija Flutter 3.47.7; el pubspec exige
Dart ^3.13.5).

```bash
flutter pub get
flutter analyze          # debe salir 100% limpio
flutter test             # la suite completa de tests
flutter run -d linux     # o windows / macos / android
```

### Requisito previo en Linux de escritorio

`audioplayers_linux` se enlaza contra GStreamer, así que la compilación de
escritorio necesita sus cabeceras de desarrollo (no vienen instaladas por
defecto):

```bash
sudo dnf install gstreamer1-devel gstreamer1-plugins-base-devel   # Fedora
sudo apt install libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev  # Debian/Ubuntu
```

`flutter test` y `flutter analyze` **no** lo necesitan.

## Restricciones de diseño

1. **Cero generación de código.** Nada de `build_runner`, ni `freezed`, ni
   `json_serializable`, ni `riverpod_generator`, ni `drift`. Cada modelo es una
   clase inmutable escrita a mano con serialización explícita `toMap` / `fromMap`;
   el estado es `Notifier` / `AsyncNotifier` de `flutter_riverpod` a secas; la
   persistencia es SQL crudo a través de `sqflite` (+ `sqflite_common_ffi` en
   escritorio).
2. **Cero recursos binarios externos.** Ningún `.png` ni `.mp3` viaja como
   contenido de la app; los únicos ficheros ráster del repositorio son los
   iconos de lanzador de cada plataforma.
   * Las cuentas (lóbulos de rudraksha, vetas de sándalo y olivo, nácar de
     madreperla, facetas de ámbar, picaduras de basalto mate, motas de pirita en
     lapislázuli, la borla del Gurú, la cruz biselada, la cuenta Imán alargada,
     la piedra angular estoica) se dibujan de forma procedural con
     `CustomPainter`.
   * Los clics, tintineos y campanas se sintetizan en memoria como búferes
     RIFF/WAVE válidos de 44,1 kHz, 16 bits y mono, y se reproducen desde
     memoria con `BytesSource`.
3. **Un motor de secuencias de grafos y máquinas de estado**, no un `count++`.
   Las reglas canónicas de recorrido están en
   `lib/domain/services/sequence_engine.dart`.

## Estructura

```
lib/
├── main.dart                    arranque: fábrica FFI → esquema+semillas → ProviderScope
├── app.dart                     MaterialApp + shell de 3 destinos
├── domain/                      capa de contratos (modelos + motor + interfaz de almacenamiento)
├── data/                        repositorio SQLite, catálogo semilla en seis idiomas, backup JSON
├── theme/                       temas Chameleon + motor de vocabulario ES/EN/DE/FR/IT/ZH
├── canvas/                      física de cuentas, pintor procedural de cuentas, minimapa de topología
├── sensory/                     síntesis WAV PCM, háptica, entrada por hardware, VAD por cadencia de voz
└── presentation/                grafo Riverpod, pantallas, widgets compartidos
```

## Semántica canónica de recorrido

### `circularLoop` (mala de japa, tasbih, cuerda de enfoque)

El nodo `0` es el terminal de cabeza (Gurú / Imán / Cruz); las cuentas que
cuentan son `1 … lastIndex`. Terminar `lastIndex` cierra la vuelta y sube
`currentRound`.

* Con `reverseOnLoop: true` el motor **no** cruza la cuenta de cabeza: invierte
  `isReversedDirection`, retrocede a `lastIndex - 1` y emite un
  `GuruTurnaroundEvent` (la *vuelta Sumeru*). Al llegar de nuevo a la primera
  cuenta que cuenta, vuelve a avanzar, así que la cuerda va y viene y la cuenta
  de cabeza nunca se vuelve a contar.
* Con `reverseOnLoop: false` la vuelta reinicia en la primera cuenta que cuenta.
* Un bucle sin cabeza (la misbaha de 33) sienta al practicante en la cuenta 1,
  así que una vuelta completa de 33 cuentas son 32 toques.

### `branchedRosary` (rosario, chotki)

Recorrido lineal estricto. Aterrizar en el nodo final marca `isCompleted` y
emite `instrumentCompleted`.

`totalBeadsInSession` suma uno por cada transición a un nodo nuevo y resta uno
(con suelo en cero) por cada `stepBack`.

## Notas y desviaciones

* `lib/canvas/bead_Physics_controller.dart` del boceto original se llama
  `bead_physics_controller.dart`: la mayúscula inicial tropieza con el lint
  `file_names` del analizador, y este proyecto exige un `flutter analyze`
  100% limpio.
* Se añadió `flutter_localizations` (una dependencia del **SDK** de Flutter, no
  un paquete de terceros). Sin sus delegates, cualquier `locale` no inglés hace
  que cada widget de Material lance un assert con `No MaterialLocalizations found`.
  La app sale en seis idiomas (ES/EN/DE/FR/IT/ZH) por diseño, así que es
  requisito, no opción. Los textos propios de Korda siguen escritos a mano en
  `lib/theme/localization_strings.dart`.
* No se incluye ningún plugin de micrófono (añadiría una dependencia nativa
  fuera del conjunto mínimo acordado). `VoiceCadenceDetector` consume un
  `Stream<double>` enchufable de valores RMS en dB, y la pantalla de sesión lo
  alimenta con el `CadenceSimulator` determinista para que la función se pueda
  calibrar y probar en todas partes. Conectar un adaptador de micrófono real es
  una llamada de una línea a `attachSource`.
* `StorageRepository.loadCompletionLogs(limit: 0)` significa *sin límite*; la
  exportación JSON se apoya en ello. Documentado en
  `lib/domain/services/storage_repository.dart`.

## Suite de tests

| Suite | Cubre |
| --- | --- |
| `sequence_engine_test.dart` | mala de 108 cuentas + vuelta, vuelta invertida, inversión de `stepBack`, intro del rosario/5 decenas/encabezados de misterio, fases 33×3 del tasbih, chotki, cuerda estoica |
| `seed_catalog_test.dart` | integridad del catálogo, toda oración referenciada resuelve, completitud en los seis idiomas publicados, escrituras originales |
| `json_portability_test.dart` | ida y vuelta del códec de paquetes, rechazo de documentos malformados, exportar/importar, `replaceExisting` |
| `sqlite_storage_repository_test.dart` | base de datos real con `sqflite_common_ffi`: esquema, siembra, upserts, reanudación del cursor, límites de historial, ajustes, exportación JSON, refresco de semillas y rotación de misterios del Rosario |
| `sensory_test.dart` | validez de cabeceras RIFF/WAVE + duraciones, determinismo de la máquina de estados VAD, reajuste en vivo y carreras de attach |
| `presentation_smoke_test.dart` | la app arranca, navegación del catálogo, cambio de tradición, persistencia de avance/retroceso de cuentas, abono de metas, grafo de providers sobre SQLite real |
| `guardrails_test.dart` | guardarraíles de la casa: estándar de identidad de la app, higiene de firma, cero recursos empaquetados, el guantelete y la CI son el mismo script |

## Licencia

Korda es software libre bajo la Licencia Pública General de GNU v3.0. El texto
completo está en [LICENSE](LICENSE).
