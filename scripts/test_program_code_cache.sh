#!/usr/bin/env bash
# The program-code job restores fs-ci from a cache keyed by the full workflow revision and installs only on a miss.
set -u
f="${1:-.github/workflows/check.yml}"
fail=0
need() { grep -qF -- "$1" "$f" || { echo "FAIL: check.yml lacks: $1"; fail=1; }; }
need "key: fsci-\${{ runner.os }}-\${{ runner.arch }}-\${{ steps.fsci-rev.outputs.rev }}"
need "if: steps.fsci-cache.outputs.cache-hit != 'true'"
need "path: \${{ runner.temp }}/fspc"
# the key never comes from a file of the caller
if grep -n 'hashFiles' "$f" | grep -q 'fsci-'; then echo "FAIL: cache key uses hashFiles"; fail=1; fi
[ "$fail" = 0 ] && echo "ok: program-code cache"
exit "$fail"
