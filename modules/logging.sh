# File: modules/logging.sh
# Descrizione: Sistema di logging avanzato (file + console).

# Funzione per terminazione immediata
die() {
    log_error "$1"
    # Disabilita temporaneamente gli handler di trap
    trap - EXIT INT TERM
    exit 1
}

init_logging() {
    if [[ "$LOGGING_ENABLED" == true ]]; then
        exec 3>&1 4>&2
        trap 'cleanup_logging' EXIT

        mkdir -p "$(dirname "$LOG_FILE")"
        : > "$LOG_FILE" 2>/dev/null || true
    fi
}

cleanup_logging() {
    if [[ "$LOGGING_ENABLED" == true ]]; then
        exec 1>&3 2>&4
        exec 3>&- 4>&-
    fi
}

_log() {
    local level=$1
    local message=$2
    local timestamp
    timestamp=$(date +"%Y-%m-%d %T")
    local log_msg="[$level] $message"

    # Filtra per livello di log
    case $LOG_LEVEL in
        debug) ;;
        info) [[ "$level" == "debug" ]] && return ;;
        warn) [[ "$level" == "debug" || "$level" == "info" ]] && return ;;
        error) [[ "$level" != "error" ]] && return ;;
    esac

    # Output su console
    if [[ "$CONSOLE_OUTPUT" == true ]]; then
        case $level in
            debug) echo -e "\033[0;34m${log_msg}\033[0m" ;;
            info) echo -e "\033[0;32m${log_msg}\033[0m" ;;
            operation) echo -e "\033[0;36m${log_msg}\033[0m" ;;
            warn) echo -e "\033[0;33m${log_msg}\033[0m" >&2 ;;
            error) echo -e "\033[0;31m${log_msg}\033[0m" >&2 ;;
            success) echo -e "\033[0;32m${log_msg}\033[0m" ;;
            *) echo "$log_msg" ;;
        esac
    fi

    # Scrittura su file
    if [[ "$LOGGING_ENABLED" == true && -n "$LOG_FILE" ]]; then
        echo "$log_msg" >> "$LOG_FILE"
    fi
}

log_operation() { _log "operation" "${1:-}"; }
log_debug()     { _log "debug" "    ${1:-}"; }
log_info()      { _log "info" "     ${1:-}"; }
log_warn()      { _log "warn" "     ${1:-}"; }
log_error()     { _log "error" "    ${1:-}"; }
log_success()   { _log "success" "  ${1:-}"; }
