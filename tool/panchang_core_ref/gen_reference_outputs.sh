#!/bin/bash
# Regenerates test/fixtures/reference/* from a panchang-core checkout.
#   PANCHANG_CORE_DIR=/path/to/panchang-core EXPECT_COMMIT=<sha> tool/panchang_core_ref/gen_reference_outputs.sh
# The checkout must be at EXPECT_COMMIT with vendor/ installed. Outputs use the
# JPL engine on the astrology de440.bsp kernel (PANCHANG_JME_MODE=jpl).
set -euo pipefail
here=$(cd "$(dirname "$0")/../.." && pwd)
core=${PANCHANG_CORE_DIR:?set PANCHANG_CORE_DIR}
expect=${EXPECT_COMMIT:?set EXPECT_COMMIT}
ephe=${PANCHANG_EPHE_PATH:-$(cd "$here/../astrology/data" && pwd)}
head=$(git -C "$core" rev-parse HEAD)
case "$head" in
  "$expect"*) ;;
  *) echo "panchang-core HEAD $head is not $expect" >&2; exit 1 ;;
esac
if [ -n "$(git -C "$core" status --porcelain --untracked-files=no)" ]; then
  echo "panchang-core checkout has local changes" >&2; exit 1
fi
describe=$(git -C "$core" describe --tags --exact-match 2>/dev/null || echo none)
export PANCHANG_JME_MODE=jpl PANCHANG_EPHE_PATH="$ephe"
cd "$core"
for m in 01 02 03 04 05 06 07 08 09 10 11 12; do php scripts/panchang_month_output.php 2026 "$m"; done
php scripts/panchang_festivals.php 2026 bundle
php scripts/panchang_eclipses.php 2026 2032
php scripts/panchang_today.php
out="$core/scripts/output/amanta/en"
dst="$here/test/fixtures/reference"
for m in 01 02 03 04 05 06 07 08 09 10 11 12; do cp "$out/month_2026_$m.json" "$dst/"; done
cp "$out/festivals_2026.json" "$out/festivals_only_2026.json" "$out/vrats_2026.json" \
  "$out/eclipses_2026_2032.json" "$out/today.json" "$dst/"
cat > "$dst/SOURCE.json" <<JSON
{
  "panchang_core_commit": "$head",
  "panchang_core_tag": "$describe",
  "jme_mode": "jpl",
  "kernel": "de440.bsp",
  "generator": "tool/panchang_core_ref/gen_reference_outputs.sh"
}
JSON
echo "reference outputs from panchang-core $head ($describe)"
