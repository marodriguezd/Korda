/// Guardrail tests: every project standard that can be checked mechanically
/// lives here (or in analysis_options.yaml / CI), never only in prose.
/// See AGENTS.md.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync();

/// Text-like extensions worth scanning for identity remnants.
const _textExtensions = <String>{
  '.dart',
  '.kts',
  '.gradle',
  '.kt',
  '.swift',
  '.xml',
  '.plist',
  '.pbxproj',
  '.xcconfig',
  '.rc',
  '.cmake',
  '.txt',
  '.json',
  '.yaml',
  '.yml',
  '.md',
  '.sh',
  '.cpp',
  '.h',
};

/// Paths of the text files under [roots] whose contents contain [needle].
/// Files that cannot be read as text are skipped.
List<String> _filesContaining(List<String> roots, String needle) {
  final hits = <String>[];
  for (final root in roots) {
    for (final entity in Directory(root).listSync(recursive: true)) {
      if (entity is! File) continue;
      final dot = entity.path.lastIndexOf('.');
      if (dot < 0) continue;
      if (!_textExtensions.contains(entity.path.substring(dot))) continue;
      String contents;
      try {
        contents = entity.readAsStringSync();
      } on Object {
        continue;
      }
      if (contents.contains(needle)) hits.add(entity.path);
    }
  }
  return hits;
}

void main() {
  group('Identity guardrails', () {
    test('Android namespace and applicationId follow the house standard', () {
      final gradle = _read('android/app/build.gradle.kts');
      expect(gradle, contains('namespace = "com.marodriguezd.korda"'));
      expect(gradle, contains('applicationId = "com.marodriguezd.korda"'));
    });

    test('Kotlin entry point lives in the renamed package', () {
      expect(
        File(
          'android/app/src/main/kotlin/com/marodriguezd/korda/MainActivity.kt',
        ).existsSync(),
        isTrue,
      );
    });

    test('no remnant of the pre-standard identity in tracked sources', () {
      // Built dynamically so this file does not flag itself.
      const oldIdentity = 'com.${'korda'}';
      // Scope note: this scan covers the app sources only. .github/ and
      // tool/ are excluded on purpose — the release notes in
      // build-release.yml quote the old identity in their upgrade
      // instructions for users coming from pre-standard builds, and that
      // remnant is intentional. The next test pins it as the only one.
      final offenders = _filesContaining(<String>[
        'lib',
        'test',
        'android',
        'linux',
        'macos',
        'windows',
      ], oldIdentity);
      expect(offenders, isEmpty, reason: 'old identity in: $offenders');
    });

    test('the only old-identity remnant outside the scan is documented', () {
      // Built dynamically so this file does not flag itself.
      const oldIdentity = 'com.${'korda'}';
      final offenders = _filesContaining(<String>[
        '.github',
        'tool',
      ], oldIdentity);
      expect(
        offenders,
        <String>['.github/workflows/build-release.yml'],
        reason:
            'the release notes may quote the old identity in their '
            'upgrade instructions; a remnant anywhere else under .github/ '
            'or tool/ is a real leftover: $offenders',
      );
    });
  });

  group('Signing guardrails', () {
    test('release signing comes from key.properties, never hardcoded', () {
      final gradle = _read('android/app/build.gradle.kts');
      expect(gradle, contains('rootProject.file("key.properties")'));
      expect(gradle, contains('signingConfigs.getByName("release")'));
    });

    test('keystore material is git-ignored', () {
      final gitignore = _read('.gitignore');
      expect(gitignore, contains('**/android/key.properties'));
      expect(gitignore, contains('*.jks'));
      expect(gitignore, contains('*.keystore'));
    });

    test('release workflow refuses debug signing and stays pre-release', () {
      final workflow = _read('.github/workflows/build-release.yml');
      expect(workflow, contains('CN=Android Debug'));
      expect(workflow, contains('prerelease: true'));
      for (final secret in <String>[
        'KEYSTORE_BASE64',
        'KEYSTORE_PASSWORD',
        'KEY_PASSWORD',
        'KEY_ALIAS',
      ]) {
        expect(workflow, contains('secrets.$secret'), reason: secret);
      }
    });
  });

  group('Project shape guardrails', () {
    test('pubspec keeps the package name and a semver+build version', () {
      final pubspec = _read('pubspec.yaml');
      expect(pubspec, contains('name: korda'));
      expect(
        RegExp(
          r'^version: \d+\.\d+\.\d+\+\d+$',
          multiLine: true,
        ).hasMatch(pubspec),
        isTrue,
      );
    });

    test('no bundled assets: beads and audio are procedural by design', () {
      final pubspec = _read('pubspec.yaml');
      expect(
        RegExp(r'^\s+assets:', multiLine: true).hasMatch(pubspec),
        isFalse,
      );
      expect(Directory('assets').existsSync(), isFalse);
    });

    test('the gauntlet is one script and CI runs exactly that script', () {
      final script = _read('tool/gauntlet.sh');
      final formatAt = script.indexOf(
        'dart format --output=none --set-exit-if-changed',
      );
      final analyzeAt = script.indexOf(
        'flutter analyze --fatal-infos --fatal-warnings',
      );
      final testAt = script.indexOf('flutter test');
      expect(formatAt, isNonNegative);
      expect(analyzeAt, greaterThan(formatAt));
      expect(testAt, greaterThan(analyzeAt));
      expect(_read('.github/workflows/ci.yml'), contains('tool/gauntlet.sh'));
      expect(
        _read('.github/workflows/build-release.yml'),
        contains('tool/gauntlet.sh'),
      );
    });

    test('AGENTS.md points at the gauntlet instead of restating rules', () {
      final agents = _read('AGENTS.md');
      expect(agents, contains('tool/gauntlet.sh'));
    });
  });

  group('Workflow invariants', () {
    String? flutterVersionOf(String workflow) {
      final match = RegExp(r'FLUTTER_VERSION:\s*(\S+)').firstMatch(workflow);
      return match?.group(1)?.replaceAll("'", '').replaceAll('"', '');
    }

    test('FLUTTER_VERSION is identical in the CI and release workflows', () {
      final ci = flutterVersionOf(_read('.github/workflows/ci.yml'));
      final release = flutterVersionOf(
        _read('.github/workflows/build-release.yml'),
      );
      expect(ci, isNotNull, reason: 'FLUTTER_VERSION missing from ci.yml');
      expect(
        release,
        isNotNull,
        reason: 'FLUTTER_VERSION missing from build-release.yml',
      );
      expect(
        release,
        ci,
        reason:
            'FLUTTER_VERSION diverged between ci.yml and '
            'build-release.yml; bump both together',
      );
    });

    test('every gauntlet run in the workflows uploads gauntlet.log', () {
      final script = _read('tool/gauntlet.sh');
      expect(
        script,
        contains('gauntlet.log'),
        reason: 'tool/gauntlet.sh must write gauntlet.log',
      );

      final ci = _read('.github/workflows/ci.yml');
      expect(ci, contains('name: Upload gauntlet log'));
      expect(ci, contains('path: gauntlet.log'));
      expect(ci, contains('if-no-files-found: ignore'));

      final release = _read('.github/workflows/build-release.yml');
      final gauntletRuns = 'run: ./tool/gauntlet.sh'.allMatches(release).length;
      expect(gauntletRuns, greaterThan(0));
      expect(
        'name: Upload gauntlet log'.allMatches(release).length,
        gauntletRuns,
        reason:
            'every job that runs the gauntlet in build-release.yml '
            'must upload gauntlet.log',
      );
      expect(
        'if-no-files-found: ignore'.allMatches(release).length,
        gauntletRuns,
        reason:
            'each gauntlet log upload in build-release.yml must '
            'tolerate a missing log',
      );
      // Each release job uploads under its own artifact name.
      for (final name in <String>[
        'gauntlet-log-build',
        'gauntlet-log-build-windows',
        'gauntlet-log-build-macos',
        'gauntlet-log-build-linux',
      ]) {
        expect(release, contains('name: $name'), reason: name);
      }
    });
  });
}
