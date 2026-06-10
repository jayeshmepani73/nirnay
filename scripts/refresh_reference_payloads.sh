#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
REFERENCE_DIR="${APP_ROOT}/test/fixtures/reference"
PANCHANG_CORE_ROOT="${PANCHANG_CORE_ROOT:-${APP_ROOT}/../panchang-core}"

if [[ ! -d "${PANCHANG_CORE_ROOT}" ]]; then
  echo "panchang-core not found at: ${PANCHANG_CORE_ROOT}" >&2
  exit 1
fi

mkdir -p "${REFERENCE_DIR}"

echo "Refreshing reference payloads from ${PANCHANG_CORE_ROOT}"

php "${PANCHANG_CORE_ROOT}/scripts/panchang_month_output.php" 2026 6 \
  > "${REFERENCE_DIR}/month_2026_06.json"

(
  cd "${REFERENCE_DIR}"
  php "${PANCHANG_CORE_ROOT}/scripts/panchang_festivals.php" 2026 festivals
  php "${PANCHANG_CORE_ROOT}/scripts/panchang_festivals.php" 2026 vrats
  php "${PANCHANG_CORE_ROOT}/scripts/panchang_eclipses.php" 2026 2026
  php "${PANCHANG_CORE_ROOT}/scripts/panchang_today.php"
)

echo "Reference payloads written to ${REFERENCE_DIR}"
