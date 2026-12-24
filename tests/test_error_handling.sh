#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

run_exit_case() {
    local expected="$1"
    local cleanup_result="$2"
    local initial_status="$3"
    local actual=0

    SCRIPT_CLEANUP_READY=true
    SCRIPT_CLEANUP_DONE=false
    SCRIPT_ENABLE_ERR_TRAP=false
    source "$ROOT_DIR/modules/error_handling.sh"

    cleanup_all() { return "$cleanup_result"; }
    cleanup_logging() { return 0; }

    set +e
    bash -c '
        SCRIPT_CLEANUP_READY=true
        SCRIPT_CLEANUP_DONE=false
        source "$1"
        cleanup_all() { return "$2"; }
        cleanup_logging() { return 0; }
        script_handle_exit "$3"
    ' _ "$ROOT_DIR/modules/error_handling.sh" "$cleanup_result" "$initial_status" >/dev/null 2>&1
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

echo "Test error handling completato."
