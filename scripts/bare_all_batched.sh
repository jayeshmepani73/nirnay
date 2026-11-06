#!/usr/bin/env bash
# Run bare_numbers_test one file per process so BARE_ALL does not OOM.
set -euo pipefail
ROOT="${NATAL_REPORT_GOLDEN:-test/fixtures/astro_report/tree}"
mapfile -t FILES < <(find "$ROOT" -name '*.json' | sort)
TOTAL=${#FILES[@]}
echo "bare_all_batched: $TOTAL files under $ROOT"
i=0
fail=0
while [[ $i -lt $TOTAL ]]; do
  echo "== offset $i / $TOTAL =="
  if ! BARE_ALL=1 BARE_BATCH=1 BARE_OFFSET=$i flutter test test/ui/bare_numbers_test.dart; then
    fail=$((fail+1))
    echo "FAIL at offset $i (${FILES[$i]})"
  fi
  i=$((i+1))
done
echo "done: $fail failures of $TOTAL"
exit "$fail"
