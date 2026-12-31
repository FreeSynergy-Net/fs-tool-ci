#!/usr/bin/env bash
# Gate: every `cargo install ... FreeSynergy-Net/fs-tool-release ...` (any package of the tool: fs-ci, fs-release, fs-blueprint) in .github/workflows/*.yml (the tool is built in the CALLING repo, which does not name
# the registry `freesynergy`) must carry CARGO_REGISTRIES_FREESYNERGY_INDEX=<address> on the same line, where <address> is exactly one of the two strings below (a closed set; R6 deletes the old one when no repo names it any more):
# the new sparse index sparse+https://raw.githubusercontent.com/FreeSynergy-Net/Repository/main/crates/ and the old git index https://github.com/FreeSynergy-Net/fs-crates. Comments are skipped.
# Usage: registry-env-gate.sh [repo-root]; rc 1 = a line lacks it (named), rc 0 = all carry it.
set -euo pipefail
root=${1:-.}
want_old='CARGO_REGISTRIES_FREESYNERGY_INDEX=https://github.com/FreeSynergy-Net/fs-crates '
want_new='CARGO_REGISTRIES_FREESYNERGY_INDEX=sparse+https://raw.githubusercontent.com/FreeSynergy-Net/Repository/main/crates/ '
bad=0
for f in "$root"/.github/workflows/*.yml; do
  [ -f "$f" ] || continue
  while IFS=: read -r n line; do
    case "$line" in *"$want_old"*|*"$want_new"*) ;; *) echo "registry-env-gate: $f:$n: cargo install of the tool without CARGO_REGISTRIES_FREESYNERGY_INDEX=<the new or the old address>" >&2; bad=1 ;; esac
  done < <(grep -nE 'cargo install .*FreeSynergy-Net/fs-(tool-ci|tool-release|release)' "$f" | grep -vE '^[0-9]+:[[:space:]]*#' || true)
done
exit "$bad"
