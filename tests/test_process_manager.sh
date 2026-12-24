#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
source "${ROOT}/modules/process_manager.sh"

fail() { echo "FAIL: $*" >&2; exit 1; }
pass() { echo "PASS: $*"; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin"
VM_NAME="test-vm"
VM_NAME_SANITIZED="test-vm"
QEMU_PID_PATHFILE="$tmp/test-vm.pid"
SUDO_CMD=""
export TEST_PID="$$"

cat > "$tmp/bin/readlink" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' "/usr/bin/qemu-system-x86_64"
MOCK
cat > "$tmp/bin/cat" <<'MOCK'
#!/usr/bin/env bash
if [[ "${1:-}" == "/proc/${TEST_PID}/cmdline" ]]; then
    printf '%s\0' "qemu-system-x86_64" "-name" "${MOCK_VM_NAME:-test-vm}" "-pidfile" "${MOCK_PID_FILE}"
else
    exec /usr/bin/cat "$@"
fi
MOCK
chmod +x "$tmp/bin/readlink" "$tmp/bin/cat"
export MOCK_PID_FILE="$QEMU_PID_PATHFILE"
PATH="$tmp/bin:$PATH"

if ! qemu_process_matches_vm "$$"; then
    fail "accetta il processo QEMU con nome VM e PID file corrispondenti"
fi
pass "riconosce la VM corretta"

export MOCK_VM_NAME="other-vm"
if qemu_process_matches_vm "$"; then
    fail "rifiuta un processo QEMU con nome VM differente"
fi
pass "rifiuta una VM con nome differente"

export MOCK_VM_NAME="test-vm"
export MOCK_PID_FILE="$tmp/other-vm.pid"
if qemu_process_matches_vm "$"; then
    fail "rifiuta un processo QEMU con PID file differente"
fi
pass "rifiuta un PID file differente"

echo "Test identità completato."
