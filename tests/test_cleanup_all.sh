#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
source "${ROOT}/modules/misc.sh"

fail() { echo "FAIL: $*" >&2; exit 1; }
pass() { echo "PASS: $*"; }
log_operation() { :; }
log_warn() { :; }
log_success() { :; }
log_debug() { :; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
QEMU_PID_PATHFILE="$tmp/qemu.pid"
SUDO_CMD=""
VM_NAME="test-vm"
QEMU_SHUTDOWN_TIMEOUT=0
MOCK_QEMU_MATCH_STATUS=1
HUGEPAGES_ENABLED=true
VIRTIOFS_ENABLED=true
SWTPM_ENABLED=true

qemu_process_matches_vm() { return "$MOCK_QEMU_MATCH_STATUS"; }
cleanup_hugepages() { ((HUGEPAGES_FAIL)) && return 1; return 0; }
cleanup_virtiofsd() { ((VIRTIOFS_FAIL)) && return 1; return 0; }
cleanup_swtpm() { ((SWTPM_FAIL)) && return 1; return 0; }

HUGEPAGES_FAIL=0 VIRTIOFS_FAIL=0 SWTPM_FAIL=0
printf '%s\n' "$$" > "$QEMU_PID_PATHFILE"
cleanup_all || fail "cleanup_all deve riuscire quando tutte le pulizie riescono"
[[ ! -e "$QEMU_PID_PATHFILE" ]] || fail "PID file non rimosso dopo arresto verificato"
pass "cleanup_all restituisce 0 quando tutte le pulizie riescono"

HUGEPAGES_FAIL=1 VIRTIOFS_FAIL=0 SWTPM_FAIL=0
printf '%s\n' "$$" > "$QEMU_PID_PATHFILE"
if cleanup_all; then
    fail "cleanup_all deve segnalare il fallimento HugePages"
fi
pass "cleanup_all propaga il fallimento HugePages"

HUGEPAGES_FAIL=0 VIRTIOFS_FAIL=1 SWTPM_FAIL=0
printf '%s\n' "$$" > "$QEMU_PID_PATHFILE"
if cleanup_all; then
    fail "cleanup_all deve segnalare il fallimento virtiofsd"
fi
pass "cleanup_all propaga il fallimento virtiofsd"

HUGEPAGES_FAIL=0 VIRTIOFS_FAIL=0 SWTPM_FAIL=1
printf '%s\n' "$$" > "$QEMU_PID_PATHFILE"
if cleanup_all; then
    fail "cleanup_all deve segnalare il fallimento TPM"
fi
pass "cleanup_all propaga il fallimento TPM"

HUGEPAGES_FAIL=0 VIRTIOFS_FAIL=0 SWTPM_FAIL=0
rm -f "$QEMU_PID_PATHFILE"
if cleanup_all; then
    fail "cleanup_all deve segnalare la pulizia rinviata senza PID file"
fi
pass "cleanup_all segnala le risorse conservate quando manca il PID file"

echo "Test cleanup_all completato."
