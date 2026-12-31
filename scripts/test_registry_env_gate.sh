#!/usr/bin/env bash
# Self test of scripts/registry-env-gate.sh: the real repo is green, a line without the variable is red (mutant), a comment line is not looked at.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd); root=$(cd "$here/.." && pwd)
fails=0; ok() { echo "ok   $1"; }; bad() { echo "FAIL $1"; fails=$((fails + 1)); }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
bash "$here/registry-env-gate.sh" "$root" && ok "this repo is green" || bad "this repo is red"
mkdir -p "$tmp/.github/workflows"; cp "$root"/.github/workflows/*.yml "$tmp/.github/workflows/"
sed -i '0,/CARGO_REGISTRIES_FREESYNERGY_INDEX=[^ ]* cargo install/s//cargo install/' "$tmp/.github/workflows/check.yml"
if bash "$here/registry-env-gate.sh" "$tmp" 2>/dev/null; then bad "mutant (variable removed) stayed green"; else ok "mutant (variable removed) is red"; fi
# an install of the package fs-ci without the variable is red as well (the CI half of the tool, M3 of the split)
mkdir -p "$tmp/ci/.github/workflows"
printf '      - run: cargo install --git https://github.com/FreeSynergy-Net/fs-tool-ci --rev "$REV" --locked --root "$RUNNER_TEMP/x" fs-ci\n' >"$tmp/ci/.github/workflows/c.yml"
if bash "$here/registry-env-gate.sh" "$tmp/ci" 2>/dev/null; then bad "fs-ci install without the variable stayed green"; else ok "fs-ci install without the variable is red"; fi
# the closed set of two addresses: old green (the repo as it is), new green, every look-alike red
old='https://github.com/FreeSynergy-Net/fs-crates'; new='sparse+https://raw.githubusercontent.com/FreeSynergy-Net/Repository/main/crates/'
mkdir -p "$tmp/addr/.github/workflows"
try() { # <label> <expected rc> <address>
  printf '      - run: CARGO_REGISTRIES_FREESYNERGY_INDEX=%s cargo install --git https://github.com/FreeSynergy-Net/fs-tool-ci --rev "$REV" --locked fs-ci\n' "$3" >"$tmp/addr/.github/workflows/c.yml"
  rc=0; bash "$here/registry-env-gate.sh" "$tmp/addr" 2>/dev/null || rc=$?
  if [ "$rc" = "$2" ]; then ok "$1"; else bad "$1: rc=$rc, expected $2"; fi
}
try "the old address is green" 0 "$old"
try "the new address is green" 0 "$new"
try "look-alike: other repo is red" 1 "${new/Repository/Repository-x}"
try "look-alike: other branch is red" 1 "${new/main/dev}"
try "look-alike: other folder is red" 1 "${new/crates\//crates-x/}"
try "look-alike: foreign org is red" 1 "${new/FreeSynergy-Net/FreeSynergy-Net-evil}"
try "look-alike: http is red" 1 "${new/https/http}"
try "look-alike: git form of the new address is red" 1 "git+${new#sparse+}"
try "look-alike: the old address with .git is red" 1 "$old.git"
printf '      # cargo install --git https://github.com/FreeSynergy-Net/fs-release --rev x fs-blueprint\n' >"$tmp/.github/workflows/c.yml"
rm "$tmp/.github/workflows/check.yml"
for f in "$tmp"/.github/workflows/*.yml; do [ "$f" = "$tmp/.github/workflows/c.yml" ] || rm "$f"; done
bash "$here/registry-env-gate.sh" "$tmp" && ok "a comment line is not looked at" || bad "a comment line is red"
[ "$fails" -eq 0 ] && echo "test_registry_env_gate: all ok" || { echo "test_registry_env_gate: $fails failed"; exit 1; }
