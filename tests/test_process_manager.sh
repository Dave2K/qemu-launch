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
[[ "${MOCK_READLINK_FAIL:-false}" == true ]] && exit 1
printf '%s\n' "${MOCK_EXE:-/usr/bin/qemu-system-x86_64}"
MOCK
cat > "$tmp/bin/cat" <<'MOCK'
#!/usr/bin/env bash
if [[ "${1:-}" == "/proc/${TEST_PID}/stat" && "${MOCK_PROC_STATE:-}" == "Z" ]]; then
    printf '%s (qemu test) Z 1 1 1\n' "$TEST_PID"
elif [[ "${1:-}" == "/proc/${TEST_PID}/cmdline" ]]; then
    [[ "${MOCK_CAT_FAIL:-false}" == true ]] && exit 1
    printf '%s\0' "qemu-system-x86_64"
    if [[ "${MOCK_NO_NAME:-false}" != true ]]; then
        printf '%s\0' "-name" "${MOCK_VM_NAME:-test-vm}"
    fi
    if [[ "${MOCK_NO_PIDFILE:-false}" != true ]]; then
        printf '%s\0' "-pidfile" "${MOCK_PID_FILE}"
    fi
else
    exec /usr/bin/cat "$@"
fi
MOCK
cat > "$tmp/bin/pgrep" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' "$TEST_PID"
MOCK
chmod +x "$tmp/bin/readlink" "$tmp/bin/cat" "$tmp/bin/pgrep"
export MOCK_PID_FILE="$QEMU_PID_PATHFILE"
PATH="$tmp/bin:$PATH"

if ! qemu_process_matches_vm "$$"; then
    fail "accetta il processo QEMU con nome VM e PID file corrispondenti"
fi
pass "riconosce la VM corretta"

export MOCK_VM_NAME="other-vm"
if qemu_process_matches_vm "$$"; then
    fail "rifiuta un processo QEMU con nome VM differente"
fi
pass "rifiuta una VM con nome differente"

export MOCK_VM_NAME="test-vm"
export MOCK_PID_FILE="$tmp/other-vm.pid"
if qemu_process_matches_vm "$$"; then
    fail "rifiuta un processo QEMU con PID file differente"
fi
pass "rifiuta un PID file differente"

export MOCK_READLINK_FAIL=true
if qemu_process_matches_vm "$$"; then
    fail "rifiuta identità non verificabile"
else
    [[ $? -eq 2 ]] || fail "readlink non verificabile deve restituire status 2"
fi
pass "segnala identità non verificabile"

export MOCK_READLINK_FAIL=false MOCK_CAT_FAIL=true
if qemu_process_matches_vm "$$"; then
    fail "rifiuta command line non leggibile"
else
    [[ $? -eq 2 ]] || fail "command line non leggibile deve restituire status 2"
fi
pass "segnala command line non verificabile"

export MOCK_CAT_FAIL=false MOCK_NO_NAME=true
if qemu_process_matches_vm "$$"; then
    fail "accettato processo senza -name"
else
    [[ $? -eq 2 ]] || fail "assenza -name deve restituire status 2"
fi
pass "segnala nome VM non verificabile"

export MOCK_NO_NAME=false MOCK_NO_PIDFILE=true
if qemu_process_matches_vm "$$"; then
    fail "accettato processo senza -pidfile"
else
    [[ $? -eq 2 ]] || fail "assenza -pidfile deve restituire status 2"
fi
pass "segnala PID file non verificabile"

export MOCK_NO_PIDFILE=false MOCK_EXE=/usr/bin/bash
if qemu_process_matches_vm "$$"; then
    fail "rifiuta eseguibile estraneo"
else
    [[ $? -eq 1 ]] || fail "eseguibile estraneo deve restituire status 1"
fi
pass "rifiuta eseguibile estraneo"

if qemu_process_matches_vm "non-pid"; then
    fail "rifiuta PID non numerico"
else
    [[ $? -eq 1 ]] || fail "PID non numerico deve restituire status 1"
fi
pass "rifiuta PID non numerico"

export MOCK_PROC_STATE=Z
if qemu_process_matches_vm "$"; then
    fail "accetta un processo QEMU zombie come attivo"
else
    [[ $? -eq 1 ]] || fail "un processo zombie deve restituire status 1"
fi
pass "riconosce i processi zombie come terminati"
unset MOCK_PROC_STATE

export MOCK_EXE=/usr/bin/qemu-system-x86_64 MOCK_VM_NAME=test-vm MOCK_PID_FILE="$QEMU_PID_PATHFILE"
found_pids="$(qemu_find_vm_pids)"
[[ "$found_pids" == "$TEST_PID" ]] || fail "ricerca QEMU non ha recuperato il PID corretto: $found_pids"

pass "recupera la VM corretta anche senza fare affidamento sul PID file"

rm -f -- "$QEMU_PID_PATHFILE"
qemu_restore_pidfile "$TEST_PID" || fail "non ripristina il PID file per la VM verificata"
[[ "$(/usr/bin/cat "$QEMU_PID_PATHFILE")" == "$TEST_PID" ]] || fail "PID file ripristinato con valore errato"
pass "ripristina il PID file solo per il processo QEMU verificato"

printf '%s\\n' "999999" > "$QEMU_PID_PATHFILE"
if qemu_restore_pidfile "$TEST_PID"; then
    fail "sovrascrive un PID file con identità differente"
else
    [[ $? -eq 2 ]] || fail "PID file incoerente deve restituire status 2"
fi
[[ "$(/usr/bin/cat "$QEMU_PID_PATHFILE")" == "999999" ]] || fail "PID file estraneo è stato modificato"
pass "rifiuta di sovrascrivere un PID file appartenente a un'altra istanza"

rm -f -- "$QEMU_PID_PATHFILE"
ln -s "$tmp/target.pid" "$QEMU_PID_PATHFILE"
if qemu_restore_pidfile "$TEST_PID"; then
    fail "segue o sovrascrive un PID file simbolico"
else
    [[ $? -eq 2 ]] || fail "PID file simbolico deve restituire status 2"
fi
pass "rifiuta PID file simbolici"

echo "Test identità completato."
