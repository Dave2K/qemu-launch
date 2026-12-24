#!/bin/bash
# Gestione centralizzata degli errori e della chiusura degli script.

SCRIPT_MAIN_PID=$$
SCRIPT_CLEANUP_READY=false
SCRIPT_CLEANUP_DONE=false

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

    if (( status != 0 )) && [[ -t 0 ]]; then
        local key

        printf '\n'
        # Durante l'attesa Ctrl+C non deve chiudere lo script: l'unico tasto
        # che conferma la chiusura è q.
        trap '' INT
        while true; do
            if ! IFS= read -r -n 1 -s -p "Premi 'q' per chiudere... " key; then
                # Evita un'attesa infinita se lo standard input viene chiuso.
                break
            fi
            [[ "$key" == "q" ]] && break
        done
        printf '\n'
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
