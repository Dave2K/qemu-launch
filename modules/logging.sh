# File: modules/logging.sh
# Descrizione: Sistema di logging avanzato (file + console).

init_logging() {
    handle_die_signal() {
        log_error "Ricevuto segnale di terminazione da un subshell"
        cleanup_all
        exit 1
    }
    trap handle_die_signal USR1

    if [[ "$SCRIPT_LOG_ENABLED" == true ]]; then
        exec 3>&1 4>&2
        trap 'cleanup_logging' EXIT

        mkdir -p "$(dirname "$SCRIPT_LOG_PATHFILE")"
        : > "$SCRIPT_LOG_PATHFILE" 2>/dev/null || true
    fi
}

cleanup_logging() {
    if [[ "$SCRIPT_LOG_ENABLED" == true ]]; then
        exec 1>&3 2>&4
        exec 3>&- 4>&-
    fi
}

_log() {
    local level=$1
    local message=$2
    local timestamp
    timestamp=$(date +"%Y-%m-%d %T")
    local log_msg="[${FUNCNAME[2]}] $message"

    # Scrittura su file
    if [[ "$SCRIPT_LOG_ENABLED" == true && -n "$SCRIPT_LOG_PATHFILE" ]]; then
        echo "$log_msg" >> "$SCRIPT_LOG_PATHFILE"
    fi

    case $SCRIPT_LOG_LEVEL in
        trace) ;;  # mostra tutto
        debug) [[ "$level" == "trace" ]] && return ;;
        info)  [[ "$level" == "trace" || "$level" == "debug" ]] && return ;;
        warn)  [[ "$level" =~ ^(trace|debug|info)$ ]] && return ;;
        error) [[ "$level" != "error" ]] && return ;;
    esac

    if [[ "$SCRIPT_LOG_TO_CONSOLE" == true ]]; then
        case $level in
            trace)     echo -e "\033[0;90m${log_msg}\033[0m" >&2 ;;  # grigio
            debug)     echo -e "\033[0;34m${log_msg}\033[0m" >&2 ;;  # blu
            info)      echo -e "\033[0;32m${log_msg}\033[0m" >&2 ;;  # verde
            operation) echo -e "\033[0;36m${log_msg}\033[0m" >&2 ;;  # ciano
            warn)      echo -e "\033[0;33m${log_msg}\033[0m" >&2 ;;  # giallo
            error)     echo -e "\033[0;31m${log_msg}\033[0m" >&2 ;;  # rosso
            success)   echo -e "\033[1;32m${log_msg}\033[0m" >&2 ;;  # verde brillante
            *)         echo "$log_msg" >&2 ;;
        esac
    fi
}

log_operation() { _log "operation" "${1:-}"; }
log_trace()     { _log "trace" "    ${1:-}"; }
log_debug()     { _log "debug" "    ${1:-}"; }
log_info()      { _log "info" "     ${1:-}"; }
log_warn()      { _log "warn" "     ${1:-}"; }
log_error()     { _log "error" "    ${1:-}"; }
log_success()   { _log "success" "  ${1:-}"; }
