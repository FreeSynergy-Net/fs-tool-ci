#!/usr/bin/env bash
# Pattern: none (test).
# Self test of the tag check in scripts/lib_gates_guard.sh: equal tags pass; a tag only here and a tag under another object are refused; a tag only the origin
# has passes (a plain clone of a tagged origin is the prescribed clone: case "the prescribed clone"); no origin passes; an unreadable origin passes with a note
# (the check did not run). Mutant: the check always passes -> the refusal cases must fail.
#   bash scripts/test_gates_tags.sh
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p "$here/../.test-tmp"; tmp="$(TMPDIR="${TEST_TMPDIR:-$here/../.test-tmp}" mktemp -d)" # never /tmp (RAM)
trap '[ -n "${KEEP:-}" ] || { rm -rf "$tmp"; rmdir "$here/../.test-tmp" 2>/dev/null; }' EXIT
fails=0
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fails=$((fails + 1)); }
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
# shellcheck source=scripts/lib_gates_guard.sh
. "$here/lib_gates_guard.sh"
git init -q "$tmp/seed" && git -C "$tmp/seed" commit -q --allow-empty -m one && git -C "$tmp/seed" tag v0.1.0
git clone -q --bare "$tmp/seed" "$tmp/origin.git"
git clone -q "$tmp/origin.git" "$tmp/clone"
expect() { # expect <name> <rc> <text in stderr or empty>
  local name="$1" want="$2" text="$3" err rc
  err="$(gates_tags_check "$tmp/clone" 2>&1 >/dev/null)"; rc=$?
  if [ "$rc" = "$want" ] && { [ -z "$text" ] || printf '%s' "$err" | grep -qF "$text"; }; then ok "$name"; else bad "$name (rc $rc: $err)"; fi
}
expect "equal tags pass" 0 ""
git -C "$tmp/clone" tag old-local
expect "a tag only here is refused and named" 1 "only here or other object: old-local"
git -C "$tmp/clone" tag -d old-local >/dev/null
git -C "$tmp/seed" tag v0.2.0 && git -C "$tmp/seed" push -q "$tmp/origin.git" v0.2.0
expect "a tag only the origin has passes" 0 ""
git -C "$tmp/clone" fetch -q --tags origin
git -C "$tmp/seed" commit -q --allow-empty -m two; git -C "$tmp/clone" tag -f -m x v0.2.0 >/dev/null 2>&1
expect "a tag under another object than the origin's is refused" 1 "v0.2.0"
git -C "$tmp/clone" tag -d v0.2.0 >/dev/null; git -C "$tmp/clone" fetch -q --tags origin
git clone -q "$tmp/origin.git" "$tmp/plain"
err="$(gates_tags_check "$tmp/plain" 2>&1 >/dev/null)"; rc=$?
if [ "$rc" = 0 ] && [ -z "$err" ]; then ok "the prescribed clone of a tagged origin passes"; else bad "the prescribed clone of a tagged origin (rc $rc: $err)"; fi
git -C "$tmp/clone" remote set-url origin "$tmp/missing.git"
expect "an unreadable origin passes with a note" 0 "tag check not run"
git -C "$tmp/clone" remote remove origin
expect "no origin passes" 0 ""
# mutant: the function always passes -> the refusal cases must turn red
mutant="$tmp/mutant.sh"; sed 's/^  \[ -z "[$]diff_out" \] \&\& return 0$/  return 0/' "$here/lib_gates_guard.sh" >"$mutant"
if cmp -s "$mutant" "$here/lib_gates_guard.sh"; then bad "mutant was not applied"; else
  git -C "$tmp/clone" remote add origin "$tmp/origin.git"; git -C "$tmp/clone" tag old-local
  # shellcheck source=/dev/null
  . "$mutant"; if gates_tags_check "$tmp/clone" >/dev/null 2>&1; then ok "mutant makes the refusal case pass (so the test above bites)"; else bad "mutant still refused"; fi
fi
if [ "$fails" = 0 ]; then echo "all ok"; else echo "$fails failed"; exit 1; fi
