#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
REFERENCE_DIR="${APP_ROOT}/test/fixtures/reference"
PANCHANG_CORE_ROOT="${PANCHANG_CORE_ROOT:-${APP_ROOT}/../panchang-core}"
YEAR="${YEAR:-2026}"
MONTH="${MONTH:-6}"
ECLIPSE_END_YEAR="${ECLIPSE_END_YEAR:-2032}"

if [[ ! -d "${PANCHANG_CORE_ROOT}" ]]; then
  echo "panchang-core not found at: ${PANCHANG_CORE_ROOT}" >&2
  exit 1
fi

mkdir -p "${REFERENCE_DIR}"

echo "Refreshing reference payloads from ${PANCHANG_CORE_ROOT}"
echo "Target directory: ${REFERENCE_DIR}"
echo "Year=${YEAR} Month=${MONTH} EclipseEndYear=${ECLIPSE_END_YEAR}"

rm -f \
  "${REFERENCE_DIR}/today.json" \
  "${REFERENCE_DIR}/month_${YEAR}_$(printf '%02d' "${MONTH}").json" \
  "${REFERENCE_DIR}/festivals_${YEAR}.json" \
  "${REFERENCE_DIR}/festivals_only_${YEAR}.json" \
  "${REFERENCE_DIR}/vrats_${YEAR}.json" \
  "${REFERENCE_DIR}/eclipses_${YEAR}_${ECLIPSE_END_YEAR}.json"

php "${PANCHANG_CORE_ROOT}/scripts/panchang_month_output.php" "${YEAR}" "${MONTH}" \
  > "${REFERENCE_DIR}/month_${YEAR}_$(printf '%02d' "${MONTH}").json"

(
  cd "${REFERENCE_DIR}"
  php "${PANCHANG_CORE_ROOT}/scripts/panchang_festivals.php" "${YEAR}"
  php "${PANCHANG_CORE_ROOT}/scripts/panchang_festivals.php" "${YEAR}" festivals
  php "${PANCHANG_CORE_ROOT}/scripts/panchang_festivals.php" "${YEAR}" vrats
  php "${PANCHANG_CORE_ROOT}/scripts/panchang_eclipses.php" "${YEAR}" "${ECLIPSE_END_YEAR}"
  php "${PANCHANG_CORE_ROOT}/scripts/panchang_today.php"
  mv -f today_panchang.json today.json
)

echo "Reference payloads written to ${REFERENCE_DIR}:"
printf '  - %s\n' \
  "today.json" \
  "month_${YEAR}_$(printf '%02d' "${MONTH}").json" \
  "festivals_${YEAR}.json" \
  "festivals_only_${YEAR}.json" \
  "vrats_${YEAR}.json" \
  "eclipses_${YEAR}_${ECLIPSE_END_YEAR}.json"
