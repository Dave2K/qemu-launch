#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
output="$(python3 "${ROOT}/config/load_defaults.py")"
grep -qx 'LOG_ENABLED=true' <<< "$output"
grep -qx 'QEMU_DAEMONIZE=false' <<< "$output"
grep -qx 'WORKSPACE_TEMP_PATH=/tmp' <<< "$output"
grep -qx 'QEMU_SHUTDOWN_TIMEOUT=15' <<< "$output"
echo "PASS: defaults.json validato e caricato"
