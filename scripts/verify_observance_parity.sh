#!/usr/bin/env bash
set -euo pipefail

dart run scripts/verify_observance_parity.dart "$@"
