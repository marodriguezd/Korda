# Provenance

Vendored 2026-12-20 by the maintainer's order: this set is part of
the project (see the "Set de skills del proyecto" section in
AGENTS.md), not an external extra. Licences were verified against
each source repository's own LICENSE file at vendoring time, and
every vendored file is byte-identical to the pinned revision.

| Skills | Source | Revision | Licence |
|---|---|---|---|
| flutter-add-widget-test, flutter-apply-architecture-best-practices, flutter-build-responsive-layout, flutter-fix-layout-issues, flutter-implement-json-serialization, flutter-setup-localization | https://github.com/flutter/agent-plugins (formerly flutter/skills; the repository was renamed and its history preserved — the old URL redirects) | 4525385100af3536abbe04230bcf2fea265ae56d | BSD-3-Clause (LICENSE.flutter-skills) |
| dart-use-pattern-matching, dart-run-static-analysis | https://github.com/dart-lang/skills | f8b0bb938461e87c0fd0bd440f9777b7febc6c76 | BSD-3-Clause (LICENSE.dart-lang-skills) |
| flutter-animations | https://github.com/madteacher/mad-agents-skills | 2fb67e384c6d91f32025bd96400d33b73f21bdc7 | MIT (LICENSE.mad-agents-skills) |
| material-expressive-skill (skill version 0.2.0) | https://github.com/asimawdah/material-expressive-skill | 626f534195c1699164db05b2c23ae078ff7d779f | MIT (material-expressive-skill/LICENSE) |
| korda-procedural-identity | Project-owned — authored in this repository from Korda's own Chameleon Theme, procedural bead painters and PCM/WAV synthesizer; no upstream exists | — | Project-owned |

Selection notes (audit of 2026-12-20 against this app's real stack —
Flutter/Dart, Riverpod without codegen, raw SQL over sqflite,
hand-rolled JSON backup, hand-rolled `AppStrings` localization in six
languages, fully offline): the set keeps only what fits this app.
Deliberately excluded: flutter-add-widget-preview and
flutter-add-integration-test (neither Widget Previews nor a Dart
integration-test suite are part of this project's workflow),
flutter-drift and dart-drift (this app persists raw SQL over sqflite,
not Drift), flutter-setup-declarative-routing and flutter-navigation
(the app navigates with its own tab shell, no router package),
flutter-use-http-package and flutter-networking (the app is offline
by design: no network at all), flutter-testing,
flutter-architecture, flutter-internationalization and
flutter-adaptive-ui from mad-agents-skills (each duplicates a skill
already in the set), and the remaining dart-* catalogue entries
(unit-test, mocks, coverage, CLI, FFI…) as situational utilities
rather than standing practice for this app.

Documented gaps — needs with **no** skill vendored, by design rather
than by oversight: no upstream skill with a verified licence covers
Riverpod state management, sqflite/raw-SQL persistence, procedural
`CustomPainter` rendering or synthesized audio in the catalogues
audited above. Those four are this app's core craft; they are covered
by the project-owned `korda-procedural-identity` skill and by
AGENTS.md, and the gap is recorded here instead of being papered over
with a near-miss skill.

Update by re-vendoring from upstream and bumping the revision here;
do not edit a vendored skill in place — local adaptations belong in
AGENTS.md or in a project-owned skill under a different name.
