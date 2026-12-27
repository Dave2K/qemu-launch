#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT_DIR/modules/error_handling.sh"

run_exit_case() {
    local expected="$1"
    local cleanup_result="$2"
    local initial_status="$3"
    local actual=0

    set +e
    bash -c '
        source "$1"
        SCRIPT_CLEANUP_READY=true
        SCRIPT_CLEANUP_DONE=false
        cleanup_result="$2"
        cleanup_all() { return "$cleanup_result"; }
        cleanup_logging() { return 0; }
        script_handle_exit "$3"
    ' _ "$ROOT_DIR/modules/error_handling.sh" "$cleanup_result" "$initial_status" </dev/null >/dev/null 2>&1
    actual=$?
    set -e

    if [[ "$actual" -ne "$expected" ]]; then
        echo "FAIL: status iniziale=$initial_status cleanup=$cleanup_result atteso=$expected ottenuto=$actual"
        exit 1
    fi
}

run_exit_case 1 1 0
echo "PASS: errore cleanup rende non-zero l'uscita"

run_exit_case 7 1 7
echo "PASS: errore cleanup conserva il codice di errore originale"

run_exit_case 0 0 0
echo "PASS: cleanup riuscita conserva uscita zero"

# In assenza di terminale la pausa deve essere saltata senza bloccare lo script.
bash -c '
    source "$1"
    script_pause_on_error 1
' _ "$ROOT_DIR/modules/error_handling.sh" </dev/null >/dev/null 2>&1
echo "PASS: nessuna attesa in esecuzione non interattiva"

# Verifica che lo stderr catturato venga inoltrato al logger e che il caso vuoto
# produca una diagnostica esplicita invece di non mostrare nulla.
captured_output="$(mktemp)"
reported_output=""
log_error() { reported_output+="${1}"$'\n'; }
printf '%s\n' 'could not initialize display' > "$captured_output"
script_report_captured_output "QEMU" "$captured_output"
[[ "$reported_output" == *"QEMU: could not initialize display"* ]] || {
    echo "FAIL: output QEMU non inoltrato al logger"
    exit 1
}
: > "$captured_output"
reported_output=""
script_report_captured_output "QEMU" "$captured_output"
[[ "$reported_output" == *"output catturato vuoto"* ]] || {
    echo "FAIL: output QEMU vuoto non segnalato"
    exit 1
}
rm -f -- "$captured_output"
echo "PASS: diagnostica QEMU inoltrata al logger anche con output vuoto"

echo "Test error handling completato."
