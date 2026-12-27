#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${CAPTURE_URL:?Set CAPTURE_URL to the exact preview URL}"
: "${CAPTURE_DIR:?Set CAPTURE_DIR for screenshots}"
run_timed() {
  /usr/bin/time -p "$@"
}
run_timed mkdir -p "$CAPTURE_DIR"
run_timed env CAPTURE_URL="$CAPTURE_URL" CAPTURE_DIR="$CAPTURE_DIR" \
  CAPTURE_START_SELECTOR="${CAPTURE_START_SELECTOR:-#playBtn}" \
  node "${RUNTIME_DIR:?}/scripts/default-capture.mjs"
