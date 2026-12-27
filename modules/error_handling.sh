#!/bin/bash
# Gestione centralizzata degli errori e della chiusura degli script.

SCRIPT_MAIN_PID=$$
SCRIPT_CLEANUP_READY=false
SCRIPT_CLEANUP_DONE=false

script_report_captured_output() {
    local label="$1"
    local output_path="$2"
    local line

    if [[ -s "$output_path" ]]; then
        while IFS= read -r line || [[ -n "$line" ]]; do
            if declare -F log_error >/dev/null 2>&1; then
                log_error "$label: $line"
            else
                printf 'ERRORE: %s: %s\\n' "$label" "$line" >&2
            fi
        done < "$output_path"
    else
        if declare -F log_error >/dev/null 2>&1; then
            log_error "$label: nessun dettaglio prodotto; output catturato vuoto (file: $output_path)"
        else
            printf 'ERRORE: %s: nessun dettaglio prodotto; output catturato vuoto (file: %s)\\n' "$label" "$output_path" >&2
        fi
    fi
}

script_pause_on_error() {
    local status="${1:-1}"
    (( status != 0 )) || return 0
    if [[ -r /dev/tty && -w /dev/tty ]]; then
        printf '\nErrore: premi INVIO per chiudere...' > /dev/tty
        IFS= read -r _ < /dev/tty || true
    fi
}

script_handle_unexpected_error() {
    local status="$1"
    local failed_command="$2"
    local failed_line="$3"

    (( status != 0 )) || return 0
    trap - ERR

    # Gli errori nelle command substitution devono raggiungere la shell principale:
    # altrimenti un'assegnazione potrebbe nasconderli.
    if (( BASH_SUBSHELL > 0 )); then
        printf '\nERRORE: comando non riuscito (codice %s, riga %s):\n  %s\n' \
            "$status" "$failed_line" "$failed_command" >&2
        kill -s USR1 "$SCRIPT_MAIN_PID" 2>/dev/null || true
        exit "$status"
    fi

    printf '\nERRORE: comando non riuscito (codice %s, riga %s):\n  %s\n' \
        "$status" "$failed_line" "$failed_command" >&2
    exit "$status"
}

script_handle_exit() {
    local status="$1"

    trap - EXIT ERR INT TERM USR1

    if [[ "${SCRIPT_CLEANUP_READY:-false}" == true && "${SCRIPT_CLEANUP_DONE:-false}" != true ]] \
        && declare -F cleanup_all >/dev/null 2>&1; then
        SCRIPT_CLEANUP_DONE=true
        if ! cleanup_all; then
            printf '\nATTENZIONE: la pulizia finale non è riuscita completamente.\n' >&2
            (( status != 0 )) || status=1
        fi
    fi

    if declare -F cleanup_logging >/dev/null 2>&1; then
        cleanup_logging || true
    fi

    # Attende soltanto in presenza di un terminale interattivo e dopo il cleanup.
    if (( status != 0 )) && declare -F script_pause_on_error >/dev/null 2>&1; then
        script_pause_on_error "$status"
    fi

    exit "$status"
}

script_install_error_handling() {
    trap 'script_handle_exit "$?"' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM

    if [[ "${SCRIPT_ENABLE_ERR_TRAP:-true}" == true ]]; then
        set -E
        trap 'script_handle_unexpected_error "$?" "$BASH_COMMAND" "$LINENO"' ERR
    fi
}
