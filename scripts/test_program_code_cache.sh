#!/usr/bin/env bash
# The program-code job restores fs-ci from a cache keyed by the full workflow revision, installs only on a miss, and saves
# explicitly right after the install and BEFORE the checkout (an implicit post-step save would cache a binary that ran on caller files).
set -u
f="${1:-.github/workflows/check.yml}"
fail=0
need() { grep -qF -- "$1" "$f" || { echo "FAIL: check.yml lacks: $1"; fail=1; }; }
need "key: fsci-\${{ runner.os }}-\${{ runner.arch }}-\${{ steps.fsci-rev.outputs.rev }}"
need "if: steps.fsci-cache.outputs.cache-hit != 'true'"
need "path: \${{ runner.temp }}/fspc"
need "uses: actions/cache/restore@"
need "uses: actions/cache/save@"
if grep -n 'hashFiles' "$f" | grep -q 'fsci-'; then echo "FAIL: cache key uses hashFiles"; fail=1; fi
# order inside the program-code job: restore < install < save < checkout
job="$(awk '/^  program-code:/{p=1;next} /^  [a-z-]+:$/{p=0} p' "$f")"
if printf '%s\n' "$job" | grep -qE 'uses: actions/cache@'; then echo "FAIL: implicit-save actions/cache@ in program-code"; fail=1; fi
pos() { printf '%s\n' "$job" | grep -nF -- "$1" | head -1 | cut -d: -f1; }
r="$(pos 'actions/cache/restore@')"; i="$(pos 'name: Install fs-ci')"; s="$(pos 'actions/cache/save@')"; c="$(pos 'uses: actions/checkout@')"
if [ -z "$r" ] || [ -z "$i" ] || [ -z "$s" ] || [ -z "$c" ] || ! [ "$r" -lt "$i" ] || ! [ "$i" -lt "$s" ] || ! [ "$s" -lt "$c" ]; then echo "FAIL: order must be restore < install < save < checkout ($r $i $s $c)"; fail=1; fi
[ "$fail" = 0 ] && echo "ok: program-code cache"
exit "$fail"
