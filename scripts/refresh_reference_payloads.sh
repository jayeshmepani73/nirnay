#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
REFERENCE_DIR="${APP_ROOT}/test/fixtures/reference"
PANCHANG_CORE_ROOT="${PANCHANG_CORE_ROOT:-${APP_ROOT}/../panchang-core}"
YEAR="${YEAR:-2026}"
ECLIPSE_END_YEAR="${ECLIPSE_END_YEAR:-2032}"

if [[ ! -d "${PANCHANG_CORE_ROOT}" ]]; then
  echo "panchang-core not found at: ${PANCHANG_CORE_ROOT}" >&2
  exit 1
fi

export PANCHANG_CALENDAR_TYPE=amanta
export PANCHANG_LOCALE=en
PHP_OUTPUT_DIR="${PANCHANG_CORE_ROOT}/scripts/output/${PANCHANG_CALENDAR_TYPE}/${PANCHANG_LOCALE}"
ECLIPSE_FILE="eclipses_${YEAR}_${ECLIPSE_END_YEAR}.json"

mkdir -p "${REFERENCE_DIR}"

echo "Refreshing reference payloads from ${PANCHANG_CORE_ROOT}"
echo "Target directory: ${REFERENCE_DIR}"
echo "Year=${YEAR} EclipseEndYear=${ECLIPSE_END_YEAR}"

for month_index in $(seq 1 12); do
  php "${PANCHANG_CORE_ROOT}/scripts/panchang_month_output.php" "${YEAR}" "${month_index}" \
    > "${REFERENCE_DIR}/month_${YEAR}_$(printf '%02d' "${month_index}").json"
done

for scope in all festivals vrats; do
  php "${PANCHANG_CORE_ROOT}/scripts/panchang_festivals.php" "${YEAR}" "${scope}"
done
php "${PANCHANG_CORE_ROOT}/scripts/panchang_today.php"
for file in today.json "festivals_${YEAR}.json" "festivals_only_${YEAR}.json" "vrats_${YEAR}.json"; do
  cp -f "${PHP_OUTPUT_DIR}/${file}" "${REFERENCE_DIR}/${file}"
done

# panchang-core keeps its own eclipse range under version control; generate the
# reference range into a scratch copy so its tracked outputs stay untouched.
ECLIPSE_BACKUP=""
if [[ -f "${PHP_OUTPUT_DIR}/${ECLIPSE_FILE}" ]]; then
  ECLIPSE_BACKUP="$(mktemp)"
  cp -f "${PHP_OUTPUT_DIR}/${ECLIPSE_FILE}" "${ECLIPSE_BACKUP}"
fi
php "${PANCHANG_CORE_ROOT}/scripts/panchang_eclipses.php" "${YEAR}" "${ECLIPSE_END_YEAR}"
cp -f "${PHP_OUTPUT_DIR}/${ECLIPSE_FILE}" "${REFERENCE_DIR}/${ECLIPSE_FILE}"
if [[ -n "${ECLIPSE_BACKUP}" ]]; then
  mv -f "${ECLIPSE_BACKUP}" "${PHP_OUTPUT_DIR}/${ECLIPSE_FILE}"
else
  rm -f "${PHP_OUTPUT_DIR}/${ECLIPSE_FILE}"
fi

echo "Reference payloads written to ${REFERENCE_DIR}:"
printf '  - %s\n' today.json "month_${YEAR}_01..12.json" "festivals_${YEAR}.json" \
  "festivals_only_${YEAR}.json" "vrats_${YEAR}.json" "${ECLIPSE_FILE}"
