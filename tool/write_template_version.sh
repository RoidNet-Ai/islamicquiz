#!/bin/bash
# Write tool/TEMPLATE_VERSION: which template commit this gate set came from, and the GATE_VERSION
# of every gate that carries one.
#
# Why this exists: until Dec 11 2026 the file read "template 35966e5 / 2026-12-10T21:57:23Z" in
# every repo, identical for a 228-line reader with no GATE_VERSION and for a 502-line gate at
# version 5. A record that reads the same string for two different implementations is worse than no
# record, because it looks like provenance. A repo's claim about which gate it runs has to be
# readable from the repo, not inferred by hashing files.
#
# Usage: write_template_version.sh [APP_DIR] ; TPL_COMMIT=<sha> names the template commit.
set -e
app="${1:-.}"
out="$app/tool/TEMPLATE_VERSION"
{
  echo "template ${TPL_COMMIT:-unknown} $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  for f in "$app"/tool/answer_key_gate.py "$app"/tool/count_claims_gate.py \
           "$app"/tool/block_owner_gate.py "$app"/tool/dup_defs_gate.py \
           "$app"/tool/sources_gate.py "$app"/tool/gate_pin_check.py; do
    [ -f "$f" ] || continue
    v=$(grep -m1 -o "GATE_VERSION = '[^']*'" "$f" | sed "s/.*'\(.*\)'/\1/" || true)
    [ -n "$v" ] && echo "$(basename "$f" .py) $v"
  done
} > "$out"
cat "$out"
