#!/usr/bin/env bash
# Take the store frames. Always in capture mode: a capture build seeds every
# shuffle and clock so two runs of the same tree produce identical frames.
# Run this, not flutter test directly - without the define the frames move.
set -euo pipefail
cd "$(dirname "$0")/.."
export STORE_SHOTS=1
export SHOT_LANGS="${SHOT_LANGS:-en}"
export SHOT_LOCALE="${SHOT_LOCALE:-en}"
exec flutter test test/store_screenshots_test.dart \
  --dart-define=SHOT_LANG="${SHOT_LANG:-en}" \
  --dart-define=CAPTURE_MODE=true
