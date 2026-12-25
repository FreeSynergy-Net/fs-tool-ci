#!/usr/bin/env bash
# Pattern: none (test). Self test of scripts/check-twin-data.sh with a mock `gh` (no network): equal twin green; a changed twin, a missing twin file and an API error red.
set -uo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT; fails=0
mkdir "$tmp/bin" "$tmp/root" "$tmp/twin"; mkdir "$tmp/root/data"
printf '%s\n' '#!/usr/bin/env bash' 'case "$*" in *commits/main*) echo "${TWIN_SHA-0123456789abcdef0123456789abcdef01234567}"; exit 0 ;; esac' 'ref="${@: -1}"; ref="${ref##*ref=}"; f="${@: -1}"; f="${f##*/data/}"; f="${f%%\?*}"' '[ "$ref" = "${TWIN_SHA-0123456789abcdef0123456789abcdef01234567}" ] || { echo "HTTP 422 wrong ref $ref" >&2; exit 1; }' '[ -f "$TWIN/$f" ] || { echo "HTTP 404" >&2; exit 1; }' 'cat "$TWIN/$f"' > "$tmp/bin/gh"; chmod +x "$tmp/bin/gh"
for f in security-list.toml identity.toml signing-purposes.toml; do echo "# $f" > "$tmp/root/data/$f"; cp "$tmp/root/data/$f" "$tmp/twin/$f"; done
t() { local label="$1" want="$2" text="$3"; shift 3; env PATH="$tmp/bin:$PATH" TWIN="$tmp/twin" TWIN_PAUSE=0 "$@" bash "$repo/scripts/check-twin-data.sh" "$tmp/root" > "$tmp/out" 2>&1; local rc=$?
  if [ "$rc" = "$want" ] && grep -Fq -- "$text" "$tmp/out"; then echo "ok   $label"; else echo "FAIL $label (rc $rc): $(cat "$tmp/out")"; fails=$((fails + 1)); fi; }
t "equal twins are green and the twin sha is printed" 0 "equals FreeSynergy-Net/fs-tool-release main 0123456789abcdef0123456789abcdef01234567"
t "an unreadable twin head is red" 1 "cannot read the head" TWIN_SHA=""
echo "# changed" >> "$tmp/twin/identity.toml"
t "a changed twin is red and says which file" 1 "data/identity.toml DIFFERS"
cp "$tmp/root/data/identity.toml" "$tmp/twin/identity.toml"; rm "$tmp/twin/signing-purposes.toml"
t "a missing twin file is red (an unreadable twin never counts as equal)" 1 "cannot read data/signing-purposes.toml"
cp "$tmp/root/data/signing-purposes.toml" "$tmp/twin/"; rm "$tmp/root/data/security-list.toml"
t "a file missing in this repository is red" 1 "data/security-list.toml is missing"
echo "# security-list.toml" > "$tmp/root/data/security-list.toml"
t "all three equal again is green" 0 "data/security-list.toml equals"
[ "$fails" -eq 0 ] && echo "all ok" || { echo "$fails failed"; exit 1; }
