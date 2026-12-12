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

## Solo disciplina (no mecanizable)

- Fusionar una PR y pasar una pre-release a Latest: solo con el OK expreso de Miguel, tras probarla en persona.
- Guardar copia del keystore de release fuera del repo: sin él no hay actualizaciones firmables.
- Textos de oración y mantra: fidelidad a su tradición de origen al editar las semillas; la revisión es humana.
