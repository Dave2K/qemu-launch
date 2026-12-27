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

# Return: 0 = processo zombie (terminato); 1 = processo non zombie; 2 = stato non verificabile.
process_is_zombie() {
    local pid="$1" proc_stat proc_state
    local -a privilege=()
    [[ "$pid" =~ ^[0-9]+$ ]] || return 2
    [[ -n "${SUDO_CMD:-}" ]] && privilege=("$SUDO_CMD")
    proc_stat="$("${privilege[@]}" cat "/proc/$pid/stat" 2>/dev/null)" || return 2
    proc_state="${proc_stat##*) }"
    proc_state="${proc_state%% *}"
    [[ "$proc_state" == "Z" ]]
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

    # Un processo zombie non esegue più QEMU: le risorse guest sono rilasciate.
    if process_is_zombie "$pid"; then
        return 1
    else
        local zombie_status=$?
        (( zombie_status == 2 )) && return 2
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


# Ripristina il PID file solo dopo aver verificato l'identità del processo.
# Return: 0 = PID file coerente; 1 = QEMU già terminato; 2 = identità/percorso non sicuro.
qemu_restore_pidfile() {
    local pid="$1" pidfile="${QEMU_PID_PATHFILE:-}" existing_pid=""
    local -a privilege=()
    [[ "$pid" =~ ^[0-9]+$ && -n "$pidfile" ]] || return 2
    qemu_process_matches_vm "$pid" || return $?
    [[ -n "${SUDO_CMD:-}" ]] && privilege=("$SUDO_CMD")

    [[ ! -L "$pidfile" ]] || return 2
    if [[ -e "$pidfile" ]]; then
        existing_pid="$("${privilege[@]}" cat "$pidfile" 2>/dev/null)" || return 2
        [[ "$existing_pid" == "$pid" ]] || return 2
    else
        "${privilege[@]}" mkdir -p -- "$(dirname -- "$pidfile")" || return 2
        printf '%s\n' "$pid" | "${privilege[@]}" tee "$pidfile" >/dev/null || return 2
    fi

    qemu_process_matches_vm "$pid" || return $?
    return 0
}


# Richiede lo spegnimento ACPI del guest tramite QMP.
# Non termina direttamente QEMU: il guest deve poter completare lo shutdown.
qemu_request_powerdown() {
    local qmp_socket="${QEMU_QMP_SOCKET_PATHFILE:-}"
    local -a privilege=()
    [[ -n "$qmp_socket" && -S "$qmp_socket" ]] || return 1
    [[ -n "${SUDO_CMD:-}" ]] && privilege=("$SUDO_CMD")

    "${privilege[@]}" python3 - "$qmp_socket" <<'PY'
import json
import socket
import sys

def read_message(stream):
    line = stream.readline()
    if not line:
        raise RuntimeError("connessione QMP chiusa")
    return json.loads(line)

def execute(stream, command):
    stream.write((json.dumps({"execute": command}) + "\r\n").encode("utf-8"))
    stream.flush()
    while True:
        response = read_message(stream)
        if "event" in response:
            continue
        if "error" in response:
            raise RuntimeError(response["error"].get("desc", "errore QMP"))
        if "return" in response:
            return response["return"]

try:
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as connection:
        connection.settimeout(4)
        connection.connect(sys.argv[1])
        with connection.makefile("rwb") as stream:
            greeting = read_message(stream)
            if "QMP" not in greeting:
                raise RuntimeError("saluto QMP non valido")
            execute(stream, "qmp_capabilities")
            execute(stream, "system_powerdown")
except Exception as exc:
    print(f"QMP powerdown: {exc}", file=sys.stderr)
    raise SystemExit(1)
PY
}

# Restituisce lo stato del guest tramite QMP (es. running, paused, shutdown).
# Output vuoto + codice 1 se QMP non è disponibile o la risposta non è verificabile.
qemu_query_status() {
    local qmp_socket="${QEMU_QMP_SOCKET_PATHFILE:-}"
    local -a privilege=()
    [[ -n "$qmp_socket" && -S "$qmp_socket" ]] || return 1
    [[ -n "${SUDO_CMD:-}" ]] && privilege=("$SUDO_CMD")

    "${privilege[@]}" python3 - "$qmp_socket" <<'PY'
import json
import socket
import sys

def read_message(stream):
    line = stream.readline()
    if not line:
        raise RuntimeError("connessione QMP chiusa")
    return json.loads(line)

def execute(stream, command):
    stream.write((json.dumps({"execute": command}) + "\r\n").encode("utf-8"))
    stream.flush()
    while True:
        response = read_message(stream)
        if "event" in response:
            continue
        if "error" in response:
            raise RuntimeError(response["error"].get("desc", "errore QMP"))
        if "return" in response:
            return response["return"]

try:
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as connection:
        connection.settimeout(4)
        connection.connect(sys.argv[1])
        with connection.makefile("rwb") as stream:
            greeting = read_message(stream)
            if "QMP" not in greeting:
                raise RuntimeError("saluto QMP non valido")
            execute(stream, "qmp_capabilities")
            status = execute(stream, "query-status")
            value = status.get("status") if isinstance(status, dict) else None
            if not isinstance(value, str) or not value:
                raise RuntimeError("stato QMP assente")
            print(value)
except Exception as exc:
    print(f"QMP query-status: {exc}", file=sys.stderr)
    raise SystemExit(1)
PY
}

# Invia QMP quit: usato esclusivamente dopo aver verificato status=shutdown.
# Non invia segnali al processo e non può spegnere un guest ancora in esecuzione.
qemu_request_quit() {
    local qmp_socket="${QEMU_QMP_SOCKET_PATHFILE:-}"
    local -a privilege=()
    [[ -n "$qmp_socket" && -S "$qmp_socket" ]] || return 1
    [[ -n "${SUDO_CMD:-}" ]] && privilege=("$SUDO_CMD")

    "${privilege[@]}" python3 - "$qmp_socket" <<'PY'
import json
import socket
import sys

def read_message(stream):
    line = stream.readline()
    if not line:
        raise RuntimeError("connessione QMP chiusa")
    return json.loads(line)

try:
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as connection:
        connection.settimeout(4)
        connection.connect(sys.argv[1])
        with connection.makefile("rwb") as stream:
            greeting = read_message(stream)
            if "QMP" not in greeting:
                raise RuntimeError("saluto QMP non valido")
            stream.write((json.dumps({"execute": "qmp_capabilities"}) + "\r\n").encode("utf-8"))
            stream.flush()
            while True:
                response = read_message(stream)
                if "return" in response:
                    break
                if "error" in response:
                    raise RuntimeError(response["error"].get("desc", "qmp_capabilities fallito"))
            # quit chiude QEMU; il guest deve essere già in stato shutdown.
            stream.write((json.dumps({"execute": "quit"}) + "\r\n").encode("utf-8"))
            stream.flush()
except Exception as exc:
    print(f"QMP quit: {exc}", file=sys.stderr)
    raise SystemExit(1)
PY
}

# Cerca tutte le istanze QEMU che dichiarano esattamente questa VM e questo PID file.
# Serve quando il PID file manca o è obsoleto: evita di avviare una seconda istanza
# e consente di distinguere residui filesystem da un processo QEMU ancora attivo.
qemu_find_vm_pids() {
    local candidate
    while IFS= read -r candidate; do
        [[ "$candidate" =~ ^[0-9]+$ ]] || continue
        if qemu_process_matches_vm "$candidate"; then
            printf '%s\n' "$candidate"
        fi
    done < <(pgrep -f 'qemu-system-' 2>/dev/null || true)
}
