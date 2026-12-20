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

## Solo disciplina (no mecanizable)

- Fusionar una PR y pasar una pre-release a Latest: solo con el OK expreso de Miguel, tras probarla en persona.
- Guardar copia del keystore de release fuera del repo: sin él no hay actualizaciones firmables.
- Textos de oración y mantra: fidelidad a su tradición de origen al editar las semillas; la revisión es humana.
