#!/usr/bin/env bash
# Pattern: Specification - the three data files that BOTH tool repos carry (security list, identity, signing purposes) must be byte-equal to their twin
# in fs-tool-release main, until the files have ONE owner (bridge: dies with the tool split at caller count 0). A difference, a missing twin or an API error is RED
# (fail closed: an unreadable twin never counts as equal).
#   bash scripts/check-twin-data.sh [<repo root>]       needs `gh` (GH_TOKEN) in the CI; a test puts a mock `gh` in PATH
set -uo pipefail
root="$(cd "${1:-.}" && pwd)"
twin_repo="FreeSynergy-Net/fs-tool-release"
files=(security-list.toml identity.toml signing-purposes.toml)
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
red=0
for f in "${files[@]}"; do
  [ -f "$root/data/$f" ] || { echo "twin data: data/$f is missing in this repository"; red=1; continue; }
  # one retry: the API answers a 502/503 now and then; a second failure is red
  ok=0
  for _ in 1 2; do
    if gh api -H 'Accept: application/vnd.github.raw+json' "repos/$twin_repo/contents/data/$f?ref=main" > "$tmp/$f" 2> "$tmp/err"; then ok=1; break; fi
    sleep "${TWIN_PAUSE:-5}"
  done
  if [ "$ok" != 1 ]; then echo "twin data: cannot read data/$f of $twin_repo main ($(head -c 200 "$tmp/err" | tr '\n' ' ')): red"; red=1; continue; fi
  if cmp -s "$tmp/$f" "$root/data/$f"; then echo "twin data: data/$f equals $twin_repo main"; else
    echo "twin data: data/$f DIFFERS from $twin_repo main (a change of this file lands in both repositories in the same wave):"
    diff <(cat "$tmp/$f") "$root/data/$f" | head -20
    red=1
  fi
done
exit "$red"
