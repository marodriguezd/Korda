# Korda — reglas

Contador contemplativo offline-first (Flutter): sin red, sin cuentas, sin assets; cuentas procedurales y audio sintetizado.

## El guantelete

Un solo comando, idéntico en local y en CI: `./tool/gauntlet.sh`
Formato oficial → `flutter analyze --fatal-infos --fatal-warnings` → `flutter test` completo.
Nada se da por bueno sin el guantelete en verde; la CI de cada PR y la de release ejecutan ese mismo script.

## Reglas mecanizadas (mecanismos, no prosa)

- Formato y estilo: `dart format` y los lints estrictos de `analysis_options.yaml` (strict-casts, strict-inference, strict-raw-types). Los hace cumplir el guantelete.
- Identidad `com.marodriguezd.korda`, firma desde `android/key.properties`, keystore fuera de git, release que rechaza la firma debug y publica solo como pre-release: `test/guardrails_test.dart`.
- Catálogo e instrumentos (9 semillas, completo en los seis idiomas ES/EN/DE/FR/IT/ZH, invariantes del motor de cuentas): la suite, empezando por `test/seed_catalog_test.dart`.
- El tag de una release debe coincidir con la versión del `pubspec.yaml`: lo comprueba `build-release.yml` y aborta si difieren.

## Set de skills del proyecto

El set bajo `skills/` (en la raíz del repo) es parte del proyecto, no un extra externo (procedencia y revisiones fijadas: `skills/PROVENANCE.md`). Se aplica como práctica permanente:

- Trabajo Flutter y Dart: `flutter-add-widget-test`, `flutter-apply-architecture-best-practices`, `flutter-build-responsive-layout`, `flutter-fix-layout-issues`, `flutter-implement-json-serialization`, `flutter-setup-localization`, `flutter-animations`, `dart-use-pattern-matching`, `dart-run-static-analysis`. Adaptaciones locales: la localización de Korda es `AppStrings` escrita a mano (no ARB/gen-l10n) y la copia JSON se serializa a mano; las skills mandan en el enfoque, el mecanismo concreto es el del repo.
- Material 3 Expressive: `material-expressive-skill`, contrastada contra la identidad propia de abajo; donde discrepe de ella, manda la identidad propia. Korda NO adopta la capa Verdigrís de la flota.
- Identidad propia: `korda-procedural-identity` es la referencia de la casa — tema Camaleón por tradición, cuentas procedurales con `CustomPainter` y audio sintetizado PCM/WAV; sin assets, nunca (lo vigila el guardarraíl).

El set se actualiza revendiendo desde upstream y subiendo la revisión en `skills/PROVENANCE.md`; nunca se edita una skill vendida en sitio. Las adaptaciones locales viven en este fichero o en una skill propia con otro nombre. `skills/**` está excluido del analizador en `analysis_options.yaml`: el set es documentación de trabajo, no código del paquete.

## Previews y goldens

Los prototipos de interfaz son renders reales del código (estándar de flota, 21 dic 2026), nunca imágenes generadas. La infraestructura es la del SDK — `@Preview` de `package:flutter/widget_previews.dart`, sin dependencias nuevas — y el catálogo vive en `lib/previews/`:

- `flutter widget-preview start` sirve el catálogo: el shell real y las tres pantallas en los estados que cambian su render (sesión en reposo, en curso y completada; catálogo en la tradición por defecto y en la cristiana), a 412×915, la talla lógica del A059. Todo renderiza con el tema Camaleón y el catálogo de semillas real, sobre `InMemoryStorageRepository` (en `lib/data/`, compartido con los tests): sin base de datos, sin dispositivo y sin compilar la app.
- `test/preview_goldens_test.dart` fija esos mismos renders como PNG en `test/goldens/`, sembrando por el mismo harness (`lib/previews/preview_harness.dart`): preview y golden no pueden divergir. Regenerar solo a propósito: `flutter test --update-goldens test/preview_goldens_test.dart`, y revisar el diff de imágenes como código.
- Pantalla o estado nuevo = entrada nueva en el catálogo y su golden en el mismo cambio. Los diálogos de confirmación no son pantallas y no se catalogan.

## Solo disciplina (no mecanizable)

- Fusionar una PR y pasar una pre-release a Latest: solo con el OK expreso de Miguel, tras probarla en persona.
- Guardar copia del keystore de release fuera del repo: sin él no hay actualizaciones firmables.
- Textos de oración y mantra: fidelidad a su tradición de origen al editar las semillas; la revisión es humana.
