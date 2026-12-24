#!/usr/bin/env bash
# check.yml runs the installed neutral check by the name of its [[bin]] / src/bin file, not by the crate name.
set -u
f="${1:-.github/workflows/check.yml}"
bin="$(ls crates/fs-tool-neutral-check/src/bin/*.rs | head -1 | xargs -n1 basename | sed 's/\.rs$//')"
[ -n "$bin" ] || { echo "FAIL: no bin file in crates/fs-tool-neutral-check/src/bin"; exit 1; }
if grep -qF "fsnc/bin/$bin\"" "$f"; then echo "ok: check.yml runs $bin"; else echo "FAIL: check.yml does not run fsnc/bin/$bin"; exit 1; fi
