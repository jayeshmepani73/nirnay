#!/usr/bin/env bash
# Run bare_numbers_test in small batches so BARE_ALL does not OOM.
set -euo pipefail
ROOT="${NATAL_REPORT_GOLDEN:-test/fixtures/astro_report/tree}"
BATCH="${BARE_BATCH_SIZE:-5}"
mapfile -t FILES < <(find "$ROOT" -name '*.json' | sort)
TOTAL=${#FILES[@]}
echo "bare_all_batched: $TOTAL files under $ROOT (batch=$BATCH)"
offset=0
fail=0
failed_paths=()
while [[ $offset -lt $TOTAL ]]; do
  echo "== offset $offset / $TOTAL =="
  if ! BARE_ALL=1 BARE_BATCH="$BATCH" BARE_OFFSET="$offset" \
      NATAL_REPORT_GOLDEN="$ROOT" \
      flutter test test/ui/bare_numbers_test.dart; then
    fail=$((fail + 1))
    # Re-run one-by-one in this window to name the culprit(s).
    end=$((offset + BATCH))
    [[ $end -gt $TOTAL ]] && end=$TOTAL
    for ((i=offset; i<end; i++)); do
      if ! BARE_ALL=1 BARE_BATCH=1 BARE_OFFSET="$i" \
          NATAL_REPORT_GOLDEN="$ROOT" \
          flutter test test/ui/bare_numbers_test.dart; then
        failed_paths+=("${FILES[$i]}")
        echo "FAIL: ${FILES[$i]}"
      fi
    done
  fi
  offset=$((offset + BATCH))
done
echo "done: ${#failed_paths[@]} file failures of $TOTAL"
printf '%s\n' "${failed_paths[@]:-}"
exit "${#failed_paths[@]}"
