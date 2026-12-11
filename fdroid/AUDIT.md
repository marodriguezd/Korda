# F-Droid viability audit — Korda (2026-12-11, against v1.0.0 / 15d52e9)

## Verdict

**Viable.** The only blocking change was not technical: the source
repository was private and F-Droid requires public source. The
maintainer decided to make Korda public on 2026-12-11. Everything
else was already clean or is prepared in this branch.

## License

- Project: GPL-3.0. `LICENSE` verified byte-for-byte against the
  canonical text from gnu.org (2026-12-11). SPDX: `GPL-3.0-only`.
- Dependencies (87 packages in `pubspec.lock`): every one is free
  software under a GPL-compatible permissive license (MIT, BSD-2/3,
  Apache-2.0, Zlib, Unlicense). Direct dependencies: flutter_riverpod
  (MIT), sqflite + sqflite_common_ffi (MIT), path_provider + path +
  shared_preferences (BSD-3), audioplayers (MIT), cupertino_icons
  (MIT). Android side: Kotlin/AndroidX (Apache-2.0) via google() /
  mavenCentral() only. No proprietary SDK, no Google Play Services,
  no Firebase, no ads, no analytics, no tracker of any kind.

## Permissions & network

- `AndroidManifest.xml` declares **zero permissions** — no INTERNET,
  no RECORD_AUDIO, nothing. The app is fully offline at runtime.
  (`http` appears in `pubspec.lock` only as a transitive dependency of
  dev/test tooling; the app cannot use the network without the
  INTERNET permission it does not request.)

## Build from source (F-Droid build servers)

- Standard Flutter recipe shape: `srclibs flutter@3.47.7` (the version
  CI pins), `flutter pub get`, `flutter build apk --release`. The
  pubspec Dart constraint (`^3.13.5`) matches the Dart shipped by
  Flutter 3.47.7 — CI already builds with exactly that toolchain.
- No codegen, no build_runner, no generated files to reproduce.
- No binary assets in the repo at all (beads are procedural, audio is
  synthesized), so there is nothing non-free to strip.
- Known consequences, same as any F-Droid Flutter app:
  - F-Droid builds and signs with **its own key**: the F-Droid build
    will not update (or be updated by) the GitHub-release APK signed
    with the maintainer's key, and vice versa. Users pick one channel.
  - `versionCode` comes from `pubspec.yaml` (`1.0.0+1` → code 1) and
    `UpdateCheckMode: Tags` follows the maintainer's release tags.

## Prepared in this branch

- `fastlane/metadata/android/{en-US,es-ES}/` — title, short and full
  descriptions (the two languages the app itself ships) + launcher
  icon. Screenshots are not included yet; F-Droid accepts listings
  without them, and they can be added later from a real device.
- `fdroid/com.marodriguezd.korda.yml` — draft fdroiddata recipe
  (this file's sibling), with TODOs marked inline.

## Submission

Making the repository public was the maintainer's call, taken on
2026-12-11. Submission to fdroiddata is the remaining step and is
out of scope of this preparation.
