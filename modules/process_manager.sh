#!/usr/bin/env bash
# Identificazione rigorosa dei processi QEMU appartenenti alla VM configurata.

PROCESS_MANAGER_CMDLINE=()

process_manager_read_cmdline() {
    local pid="$1" arg
    local -a privilege=()
    PROCESS_MANAGER_CMDLINE=()
    [[ "$pid" =~ ^[0-9]+$ ]] || return 1
    [[ -n "${SUDO_CMD:-}" ]] && privilege=("$SUDO_CMD")

    while IFS= read -r -d '' arg; do
        PROCESS_MANAGER_CMDLINE+=("$arg")
    done < <("${privilege[@]}" cat "/proc/$pid/cmdline" 2>/dev/null)

    (("${#PROCESS_MANAGER_CMDLINE[@]}" > 0)) || return 2
    return 0
}

# Return: 0 = VM corrispondente; 1 = mismatch certo/processo assente;
#         2 = identità non verificabile.
qemu_process_matches_vm() {
    local pid="$1" exe base name="" pidfile="" i arg
    local -a privilege=()
    [[ "$pid" =~ ^[0-9]+$ ]] || return 1
    if ! ${SUDO_CMD:-} kill -0 "$pid" 2>/dev/null; then
        [[ -d "/proc/$pid" ]] && return 2
        return 1
    fi

    # Un processo zombie non esegue più QEMU: /proc può restare presente
    # finché il processo padre non lo raccoglie, ma le risorse guest sono rilasciate.
    if [[ -r "/proc/$pid/stat" ]]; then
        local proc_stat proc_state
        proc_stat="$(<"/proc/$pid/stat")" || return 2
        proc_state="${proc_stat##*) }"
        proc_state="${proc_state%% *}"
        [[ "$proc_state" == "Z" ]] && return 1
    fi
    [[ -n "${SUDO_CMD:-}" ]] && privilege=("$SUDO_CMD")

    exe="$("${privilege[@]}" readlink -f "/proc/$pid/exe" 2>/dev/null)" || return 2
    [[ -n "$exe" ]] || return 2
    base="${exe##*/}"
    [[ "$base" == qemu-system-* ]] || return 1
    process_manager_read_cmdline "$pid" || return 2

    for ((i=0; i<${#PROCESS_MANAGER_CMDLINE[@]}; i++)); do
        arg="${PROCESS_MANAGER_CMDLINE[$i]}"
        case "$arg" in
            -name)
                ((i + 1 < ${#PROCESS_MANAGER_CMDLINE[@]})) || return 2
                name="${PROCESS_MANAGER_CMDLINE[++i]}"
                name="${name%%,*}"
                name="${name#guest=}"
                ;;
            -pidfile)
                ((i + 1 < ${#PROCESS_MANAGER_CMDLINE[@]})) || return 2
                pidfile="${PROCESS_MANAGER_CMDLINE[++i]}"
                ;;
        esac
    done

    [[ -n "$name" && -n "$pidfile" &&
       -n "${VM_NAME_SANITIZED:-${VM_NAME:-}}" &&
       -n "${QEMU_PID_PATHFILE:-}" ]] || return 2

    [[ "$name" == "${VM_NAME_SANITIZED:-$VM_NAME}" &&
       "$pidfile" == "$QEMU_PID_PATHFILE" ]]
}
