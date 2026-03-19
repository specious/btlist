#!/usr/bin/env bash

# test-btlist — automated regression tests for btlist
#
# Tests btlist against recorded system_profiler fixtures, comparing output
# against expected snapshots. Can be run from anywhere:
#
#   bash test/test-btlist.sh       # from repo root
#   ./test-btlist.sh               # from test/ directory
#   bash /path/to/test-btlist.sh   # from anywhere
#
# To regenerate snapshots after an intentional output change:
#
#   REGEN=1 bash test/test-btlist.sh

set -euo pipefail

#
# Resolve all paths relative to this script's own location so the test
# runner works regardless of the caller's working directory.
#

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BTLIST="${SCRIPT_DIR}/../btlist"
FIXTURES_DIR="${SCRIPT_DIR}/fixtures"
SNAPSHOTS_DIR="${SCRIPT_DIR}/snapshots"
PASS=0
FAIL=0
REGEN="${REGEN:-0}"

#
# Colours — only when stdout is a terminal
#

if [ -t 1 ]; then
  RED='\033[0;31m'; GREEN='\033[0;32m'; BOLD='\033[1m'; RESET='\033[0m'
else
  RED=''; GREEN=''; BOLD=''; RESET=''
fi

#
# Verify btlist itself exists before running any tests
#

if [ ! -f "$BTLIST" ]; then
  printf "error: btlist not found at %s\n" "$BTLIST" >&2
  exit 1
fi

#
# describe <label>
#
# Prints a group heading. Pure cosmetic — no state change.
#

describe() {
  printf "\n  %s\n" "$1"
}

#
# _report <ok> <description>
#
# Shared pass/fail printer used by both run_test and run_error_test.
#

_report() {
  local ok="$1"
  local description="$2"
  if [ "$ok" = true ]; then
    printf "    ${GREEN}PASS${RESET}  %s\n" "$description"
    PASS=$(( PASS + 1 ))
  else
    printf "    ${RED}FAIL${RESET}  %s\n" "$description"
    FAIL=$(( FAIL + 1 ))
  fi
}

#
# run_test <description> <fixture_name>
#
# Runs btlist with a system_profiler stub that serves the named fixture, then
# compares output against the saved snapshot for that fixture name.
# Fixture:  test/fixtures/<name>.txt
# Snapshot: test/snapshots/<name>.txt
#

run_test() {
  local description="$1"
  local name="$2"
  local fixture="${FIXTURES_DIR}/${name}.txt"
  local snapshot="${SNAPSHOTS_DIR}/${name}.txt"

  if [ ! -f "$fixture" ]; then
    printf "    ${RED}MISSING${RESET}  %s  (fixture not found: %s)\n" "$description" "$fixture"
    FAIL=$(( FAIL + 1 ))
    return
  fi

  local tmpdir
  tmpdir=$(mktemp -d)
  printf '#!/bin/sh\ncat "%s"\n' "$fixture" > "${tmpdir}/system_profiler"
  chmod +x "${tmpdir}/system_profiler"

  local actual
  actual=$(PATH="${tmpdir}:${PATH}" bash "$BTLIST")
  rm -rf "$tmpdir"

  if [ "$REGEN" = "1" ]; then
    mkdir -p "$SNAPSHOTS_DIR"
    printf "%s\n" "$actual" > "$snapshot"
    printf "    ${BOLD}REGEN${RESET}  %s\n" "$description"
    PASS=$(( PASS + 1 ))
    return
  fi

  if [ ! -f "$snapshot" ]; then
    printf "    ${RED}MISSING${RESET}  %s  (snapshot not found — run REGEN=1 to create it)\n" "$description"
    FAIL=$(( FAIL + 1 ))
    return
  fi

  local expected ok=true
  expected=$(cat "$snapshot")
  [ "$actual" != "$expected" ] && ok=false

  _report "$ok" "$description"

  if [ "$ok" = false ]; then
    diff <(printf "%s\n" "$expected") <(printf "%s\n" "$actual") | sed 's/^/           /'
  fi
}

#
# run_error_test <description> <expected_exit_code> <expected_stderr_substring> <override_path>
#
# Runs btlist with PATH set to exactly <override_path> (fully replaced, not
# prepended) and verifies the exit code and that stderr contains the expected
# substring. Callers are responsible for constructing a PATH that still has
# bash and standard utilities available.
#

run_error_test() {
  local description="$1"
  local expected_exit="$2"
  local expected_msg="$3"
  local override_path="$4"

  local actual_output actual_exit ok=true
  actual_output=$(PATH="$override_path" bash "$BTLIST" 2>&1) && actual_exit=0 || actual_exit=$?

  [ "$actual_exit" != "$expected_exit" ] && ok=false
  case "$actual_output" in *"$expected_msg"*) ;; *) ok=false ;; esac

  _report "$ok" "$description"

  if [ "$ok" = false ]; then
    printf "           expected exit %s, got %s\n" "$expected_exit" "$actual_exit"
    printf "           expected output to contain: %s\n" "$expected_msg"
    printf "           actual output: %s\n" "$actual_output"
  fi
}

#
# path_without_system_profiler
#
# Returns the current PATH with any directory containing a system_profiler
# binary removed. Used to simulate "system_profiler not installed" on a real
# macOS system where /usr/bin/system_profiler would otherwise still be reachable.
#

path_without_system_profiler() {
  local result="" dir
  while IFS= read -r -d: dir; do
    [ -z "$dir" ] && continue
    [ -x "${dir}/system_profiler" ] && continue
    result="${result:+${result}:}${dir}"
  done <<< "${PATH}:"
  echo "$result"
}

#
# Test suite
#
# To add a new fixture test:
#   1. Add the recorded system_profiler output as test/fixtures/<name>.txt
#   2. Run REGEN=1 bash test/test-btlist.sh to generate the snapshot
#   3. Add a run_test line in the appropriate describe block below
#   4. Commit both the fixture and the snapshot
#

printf "\n${BOLD}btlist test suite${RESET}"

# ---- Modern schema (macOS 12 Monterey and later) ----------------------------

describe "Modern schema — macOS 12 Monterey and later"

run_test \
  "Sequoia: connected devices with battery, nearby and away devices" \
  "sequoia"

# ---- Legacy schema (macOS 11 Big Sur and earlier) ---------------------------

describe "Legacy schema — macOS 11 Big Sur and earlier"

run_test \
  "Big Sur: no paired devices, all services disabled" \
  "bigsur-no-devices"

run_test \
  "Big Sur: one paired device out of range (Away), services decoded" \
  "bigsur-has-away"

run_test \
  "Big Sur: one paired device connected with RSSI, services decoded" \
  "bigsur-has-connected"

# ---- Error handling ----------------------------------------------------------

describe "Error handling"

run_error_test \
  "system_profiler absent from PATH → exits 1 with macOS-only message" \
  "1" "This utility is for macOS only" \
  "$(path_without_system_profiler)"

_fail_dir=$(mktemp -d)
printf '#!/bin/sh\nexit 1\n' > "${_fail_dir}/system_profiler"
chmod +x "${_fail_dir}/system_profiler"
run_error_test \
  "system_profiler exits non-zero → exits 1 with failure message" \
  "1" "Failed to retrieve Bluetooth data" \
  "${_fail_dir}:${PATH}"
rm -rf "$_fail_dir"

# ---- Summary -----------------------------------------------------------------

printf "\n"
total=$(( PASS + FAIL ))
if [ "$FAIL" -eq 0 ]; then
  printf "${GREEN}${BOLD}All ${total} tests passed.${RESET}\n\n"
else
  printf "${RED}${BOLD}${FAIL} of ${total} tests failed.${RESET}\n\n"
  exit 1
fi
