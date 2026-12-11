#!/usr/bin/env bash
# Korda gauntlet: the single verification command. The same script runs on a
# developer machine and in CI (.github/workflows), so "green" means the same
# thing everywhere. See AGENTS.md.
set -euo pipefail
cd "$(dirname "$0")/.."

echo '== 1/3 dart format =='
dart format --output=none --set-exit-if-changed .

echo '== 2/3 flutter analyze (infos and warnings are fatal) =='
flutter analyze --fatal-infos --fatal-warnings

echo '== 3/3 flutter test =='
flutter test

echo 'GAUNTLET OK'
