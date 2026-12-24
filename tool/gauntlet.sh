#!/usr/bin/env bash
# Korda gauntlet: the single verification command. The same script runs on a
# developer machine and in CI (.github/workflows), so "green" means the same
# thing everywhere. See AGENTS.md.
#
# The script also writes gauntlet.log (repo root, gitignored): one
# timestamped line at the start and end of every phase and a closing line
# with the exit code, so a long or failed run is never a black box — the
# log's last timestamp is its proof of life. CI uploads the log as an
# artifact on every run, pass or fail. The checks, their order and the
# verdict are unchanged by the logging.
set -euo pipefail
cd "$(dirname "$0")/.."

LOG_FILE="gauntlet.log"
: >"$LOG_FILE"

stamp() { date '+%Y-%m-%dT%H:%M:%S%z'; }

# Phase lines go to stdout (the console / CI log) and to the log file.
log() {
  local line="[$(stamp)] $*"
  echo "$line"
  echo "$line" >>"$LOG_FILE"
}

GAUNTLET_START=$SECONDS
trap 'rc=$?; log "== gauntlet exit $rc after $((SECONDS - GAUNTLET_START))s =="; exit $rc' EXIT

log '== gauntlet start =='

PHASE_START=$SECONDS
log '== 1/3 dart format =='
dart format --output=none --set-exit-if-changed .
log "== 1/3 done in $((SECONDS - PHASE_START))s =="

PHASE_START=$SECONDS
log '== 2/3 flutter analyze (infos and warnings are fatal) =='
flutter analyze --fatal-infos --fatal-warnings
log "== 2/3 done in $((SECONDS - PHASE_START))s =="

PHASE_START=$SECONDS
log '== 3/3 flutter test =='
flutter test
log "== 3/3 done in $((SECONDS - PHASE_START))s =="

echo 'GAUNTLET OK'
