#!/bin/bash

# Mantiene visibile l'errore anche quando il launcher viene avviato da un terminale
# che si chiude subito dopo la terminazione dello script.
script_pause_on_error() {
    local status="${1:-1}"
    (( status != 0 )) || return 0
    if [[ -r /dev/tty && -w /dev/tty ]]; then
        printf '\nErrore: premi INVIO per chiudere...' > /dev/tty
        IFS= read -r _ < /dev/tty || true
    fi
}

script_early_exit_pause() {
    local status=$?
    trap - EXIT
    script_pause_on_error "$status"
    exit "$status"
}
trap 'script_early_exit_pause' EXIT
# File: launch.sh
# Descrizione: Script principale per avviare la VM. Carica tutti i moduli e gestisce il ciclo di vita.

# Risolvi i percorsi rispetto allo script, non alla directory corrente.
SCRIPT_PATH="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
MODULES_PATH="${SCRIPT_PATH}/modules"
DEFAULTS_LOADER="${SCRIPT_PATH}/config/load_defaults.py"
if [[ ! -f "$DEFAULTS_LOADER" ]] || ! command -v python3 >/dev/null 2>&1; then
    echo "Errore: loader JSON o Python 3 non disponibile." >&2
    exit 1
fi
defaults_assignments="$(python3 "$DEFAULTS_LOADER")" || exit 1
eval "$defaults_assignments"

# Logger minimo disponibile anche prima del caricamento della configurazione.
SCRIPT_LOG_ENABLED=false
SCRIPT_LOG_LEVEL=error
SCRIPT_LOG_TO_CONSOLE=true

source "${MODULES_PATH}/logging.sh"
source "${MODULES_PATH}/error_handling.sh"
script_install_error_handling
trap 'exit 1' USR1

# die() propaga gli errori anche quando viene chiamata da una command substitution.
die() {
    local status="${1:-1}"
    [[ "$status" =~ ^[0-9]+$ ]] || status=1
    kill -s USR1 "$SCRIPT_MAIN_PID" 2>/dev/null || exit "$status"
    exit "$status"
}

# La configurazione deve essere scelta esplicitamente: mai avviare Windows per default.
config_file=""
while getopts ":c:" opt; do
    case $opt in
        c) config_file="$OPTARG" ;;
        :) echo "Errore: -$OPTARG richiede un file di configurazione" >&2; exit 2 ;;
        \?) echo "Uso: $0 -c <config_file>" >&2; exit 2 ;;
    esac
done
if [[ -z "$config_file" ]]; then
    echo "Errore: configurazione obbligatoria. Usa: $0 -c <config_file>" >&2
    exit 2
fi

# Se il percorso relativo non esiste nella directory corrente, prova accanto allo script.
if [[ "$config_file" != /* && ! -f "$config_file" && -f "${SCRIPT_PATH}/$config_file" ]]; then
    config_file="${SCRIPT_PATH}/$config_file"
fi

if [[ ! -f "$config_file" ]]; then
    log_error "File di configurazione $config_file non trovato"
    exit 1
fi

source "$config_file"
source "${MODULES_PATH}/fallback_config.sh"
source "${MODULES_PATH}/process_manager.sh"


source "${MODULES_PATH}/hugepages.sh"
source "${MODULES_PATH}/misc.sh"
source "${MODULES_PATH}/host_info.sh"
source "${MODULES_PATH}/sw_support.sh"
source "${MODULES_PATH}/utils.sh"
source "${MODULES_PATH}/virtiofs.sh"
source "${MODULES_PATH}/cpu-pinning.sh"
source "${MODULES_PATH}/swtpm.sh"
# source "${MODULES_PATH}/input.sh"
source "${MODULES_PATH}/graphic.sh"
source "${MODULES_PATH}/audio.sh"
source "${MODULES_PATH}/qemu_arguments.sh"
source "${MODULES_PATH}/vm_config.sh"
source "${MODULES_PATH}/vm_device.sh"

init_logging

# Misura in millisecondi la durata di ogni fase principale dell'avvio.
STARTUP_TIMER_START_NS=$(date +%s%N)
run_timed_step() {
    local label="$1"
    shift
    local start_ns end_ns elapsed_ms status
    start_ns=$(date +%s%N)
    log_operation "Avvio: $label"
    if "$@"; then
        status=0
    else
        status=$?
    fi
    end_ns=$(date +%s%N)
    elapsed_ms=$(((end_ns - start_ns) / 1000000))
    log_info "Durata [$label]: ${elapsed_ms} ms"
    return "$status"
}

# Gestione interattiva di una VM già avviata.
# Return: 0 = scelta gestita (non avviare una seconda istanza),
#         1 = nessuna VM attiva / residui rimossi (proseguire),
#         2 = identità o pulizia non sicura (interrompere).
handle_existing_vm() {
    if [[ -L "$QEMU_PID_PATHFILE" ]]; then
        log_error "PID file QEMU è un link simbolico: non lo seguo né lo sovrascrivo."
        return 2
    fi

    local pid="" identity_status=0 choice="" spice_uri="" viewer_status=0
    local runtime_path runtime_residue=false virtiofsd_pid_path=""
    local -a privilege=() matching_pids=()
    [[ -n "${SUDO_CMD:-}" ]] && privilege=("$SUDO_CMD")
    [[ -n "${VIRTIOFSD_SOCKET_PATHFILE:-}" ]] && virtiofsd_pid_path="${VIRTIOFSD_SOCKET_PATHFILE}.pid"

    # Prima usa il PID file, ma non lo considera l'unica fonte di verità.
    # Se manca, è malformato o punta a un PID non più valido, cerca il processo
    # QEMU tramite nome VM e percorso -pidfile effettivamente configurati.
    if [[ -f "$QEMU_PID_PATHFILE" ]]; then
        pid="$("${privilege[@]}" cat "$QEMU_PID_PATHFILE" 2>/dev/null)" || pid=""
        if [[ "$pid" =~ ^[0-9]+$ ]]; then
            if qemu_process_matches_vm "$pid"; then
                identity_status=0
            else
                identity_status=$?
            fi
            if (( identity_status == 2 )); then
                log_error "Identità del PID $pid non verificabile: nessuna risorsa verrà rimossa."
                return 2
            fi
        else
            log_warn "PID file non valido o illeggibile: $QEMU_PID_PATHFILE"
            pid=""
            identity_status=1
        fi
    else
        identity_status=1
    fi

    if (( identity_status == 1 )); then
        mapfile -t matching_pids < <(qemu_find_vm_pids)
        case "${#matching_pids[@]}" in
            1)
                pid="${matching_pids[0]}"
                log_warn "Processo QEMU della VM trovato tramite /proc (PID $pid); ripristino il PID file."
                "${privilege[@]}" mkdir -p -- "$(dirname -- "$QEMU_PID_PATHFILE")" || return 2
                if ! printf '%s\n' "$pid" | "${privilege[@]}" tee "$QEMU_PID_PATHFILE" >/dev/null; then
                    log_error "Impossibile ripristinare il PID file: $QEMU_PID_PATHFILE"
                    return 2
                fi
                identity_status=0
                ;;
            0)
                # Nessun processo QEMU corrisponde a questa VM: il PID file
                # rimasto è certamente obsoleto e può essere rimosso.
                if [[ -e "$QEMU_PID_PATHFILE" ]]; then
                    log_warn "Nessun processo QEMU corrispondente; rimuovo il PID file residuo."
                    "${privilege[@]}" rm -f -- "$QEMU_PID_PATHFILE" || return 2
                fi

                for runtime_path in \
                    "${QEMU_QMP_SOCKET_PATHFILE:-}" \
                    "${QEMU_MONITOR_SOCKET_PATHFILE:-}" \
                    "${SPICE_SOCKET_PATHFILE:-}" \
                    "${VIRTIOFSD_SOCKET_PATHFILE:-}" \
                    "$virtiofsd_pid_path" \
                    "${SWTPM_PID_PATHFILE:-}" \
                    "${SWTPM_SOCKET_PATHFILE:-}"; do
                    [[ -n "$runtime_path" ]] || continue
                    if [[ -e "$runtime_path" || -S "$runtime_path" ]]; then
                        runtime_residue=true
                        break
                    fi
                done

                if [[ "$runtime_residue" == true ]]; then
                    printf '\nSono presenti file runtime residui della VM "%s".\n' "$VM_NAME"
                    printf '  1) Elimina i residui e continua con l’avvio\n'
                    printf '  q) Esci senza modifiche\n'
                    IFS= read -r -n 1 -p "Scelta: " choice || choice="q"
                    printf '\n'
                    case "$choice" in
                        1)
                            SCRIPT_PRE_QEMU_CLEANUP=true
                            cleanup_all || {
                                log_error "Pulizia dei residui non completata."
                                return 2
                            }
                            [[ ! -e "$QEMU_PID_PATHFILE" ]] || {
                                log_error "Il PID file è ancora presente: $QEMU_PID_PATHFILE"
                                return 2
                            }
                            log_success "Residui runtime rimossi."
                            ;;
                        q|Q|"")
                            log_info "Operazione annullata: nessun file runtime modificato."
                            return 0
                            ;;
                        *)
                            log_error "Scelta non valida: nessun file runtime modificato."
                            return 2
                            ;;
                    esac
                fi
                return 1
                ;;
            *)
                log_error "Trovate più istanze QEMU che dichiarano la stessa VM e lo stesso PID file."
                log_error "Non avvio una seconda istanza e non modifico i file runtime."
                return 2
                ;;
        esac
    fi

    # QEMU può restare vivo dopo lo shutdown del guest (ad esempio con
    # -no-shutdown). In questo caso il guest è spento: non va trattato come
    # una VM Windows ancora utilizzabile né va aperto Remote Viewer.
    local guest_status=""
    if guest_status="$(qemu_query_status 2>/dev/null)" && [[ "$guest_status" == "shutdown" ]]; then
        printf '\n'
        printf 'Il guest risulta spento, ma QEMU è ancora attivo (PID %s).\n' "$pid"
        printf '  1) Chiudi QEMU e rimuovi i file runtime\n'
        printf '  q) Esci senza modifiche\n'
        IFS= read -r -n 1 -p "Scelta: " choice || choice="q"
        printf '\n'
        case "$choice" in
            1)
                qemu_request_quit || {
                    log_error "QMP non ha accettato la chiusura di QEMU."
                    return 2
                }
                local wait_status=0
                for ((i=1; i<=QEMU_SHUTDOWN_TIMEOUT*5; i++)); do
                    if qemu_process_matches_vm "$pid"; then
                        sleep 0.2
                    else
                        wait_status=$?
                        break
                    fi
                done
                if qemu_process_matches_vm "$pid"; then
                    log_error "QEMU non è terminato dopo il comando QMP quit."
                    return 2
                else
                    wait_status=$?
                    (( wait_status == 1 )) || {
                        log_error "Identità QEMU non verificabile dopo il comando QMP quit."
                        return 2
                    }
                fi
                SCRIPT_PRE_QEMU_CLEANUP=true
                cleanup_all || return 2
                [[ ! -e "$QEMU_PID_PATHFILE" ]] || {
                    log_error "Il PID file è ancora presente: $QEMU_PID_PATHFILE"
                    return 2
                }
                log_success "QEMU chiuso; residui runtime rimossi."
                return 0
                ;;
            q|Q|"")
                log_info "Operazione annullata: QEMU resta attivo."
                return 0
                ;;
            *)
                log_error "Scelta non valida. QEMU resta attivo."
                return 2
                ;;
        esac
    fi

    printf '\n'
    printf 'VM "%s" già attiva (PID %s).\n' "$VM_NAME" "$pid"
    if [[ "${DISPLAY_REMOTE_VIEWER:-false}" == "true" ]]; then
        printf '  1) Apri la VM esistente con Remote Viewer\n'
    fi
    printf '  2) Arresta la VM e rimuovi i file runtime\n'
    printf '  q) Esci senza modifiche\n'
    IFS= read -r -n 1 -p "Scelta: " choice || choice="q"
    printf '\n'

    case "$choice" in
        1)
            if [[ "${DISPLAY_REMOTE_VIEWER:-false}" != "true" ]]; then
                log_error "Remote Viewer non è abilitato nella configurazione di questa VM."
                return 2
            fi
            command -v remote-viewer >/dev/null 2>&1 || {
                log_error "remote-viewer non disponibile. Installa virt-viewer."
                return 2
            }

            if [[ -n "${SPICE_SOCKET_PATHFILE:-}" ]]; then
                for ((i=1; i<=40; i++)); do
                    [[ -S "$SPICE_SOCKET_PATHFILE" ]] && break
                    if ! qemu_process_matches_vm "$pid"; then
                        log_error "La VM è terminata mentre attendevo il socket SPICE."
                        return 2
                    fi
                    sleep 0.25
                done
                [[ -S "$SPICE_SOCKET_PATHFILE" ]] || {
                    log_error "Socket SPICE non disponibile: $SPICE_SOCKET_PATHFILE"
                    return 2
                }
                spice_uri="spice+unix://$SPICE_SOCKET_PATHFILE"
            elif [[ "${SPICE_PORT:-}" =~ ^[0-9]+$ ]]; then
                spice_uri="spice://127.0.0.1:$SPICE_PORT"
                ( : > "/dev/tcp/127.0.0.1/$SPICE_PORT" ) 2>/dev/null || {
                    log_error "Server SPICE non raggiungibile sulla porta $SPICE_PORT."
                    return 2
                }
            else
                log_error "Nessun endpoint SPICE configurato per Remote Viewer."
                return 2
            fi

            log_operation "Connessione alla VM esistente: $spice_uri"
            if remote-viewer "$spice_uri"; then
                viewer_status=0
            else
                viewer_status=$?
            fi
            if qemu_process_matches_vm "$pid"; then
                # La chiusura del client non equivale alla chiusura della VM.
                # Non propagare il suo exit status: 1 è riservato al flusso
                # "VM assente, residui puliti, avvio consentito".
                log_info "Remote Viewer terminato (codice $viewer_status); la VM resta attiva."
                return 0
            else
                identity_status=$?
                case "$identity_status" in
                    1)
                        log_warn "La VM è terminata mentre Remote Viewer era aperto."
                        SCRIPT_PRE_QEMU_CLEANUP=true
                        cleanup_all || return 2
                        return 0
                        ;;
                    *)
                        log_error "Identità della VM non verificabile dopo la chiusura di Remote Viewer."
                        return 2
                        ;;
                esac
            fi
            ;;
        2)
            local guest_shutdown_timeout="${QEMU_GUEST_SHUTDOWN_TIMEOUT:-60}"
            local qemu_exit_timeout="${QEMU_SHUTDOWN_TIMEOUT:-15}"
            local elapsed=0 qemu_elapsed=0 shutdown_status=0 force_shutdown="" guest_status="" qemu_was_active=false restore_status=0
            if [[ ! "$guest_shutdown_timeout" =~ ^[0-9]+$ ]] || (( guest_shutdown_timeout < 1 )); then
                guest_shutdown_timeout=60
            fi
            if [[ ! "$qemu_exit_timeout" =~ ^[0-9]+$ ]] || (( qemu_exit_timeout < 1 )); then
                qemu_exit_timeout=15
            fi

            log_operation "Richiesta di spegnimento ACPI al sistema operativo guest tramite QMP ..."
            if qemu_request_powerdown; then
                log_info "Richiesta ACPI inviata. Attendo lo shutdown guest (timeout: ${guest_shutdown_timeout}s)."
                while (( elapsed < guest_shutdown_timeout )); do
                    if qemu_process_matches_vm "$pid"; then
                        :
                    else
                        shutdown_status=$?
                        break
                    fi

                    if guest_status="$(qemu_query_status 2>/dev/null)"; then
                        if [[ "$guest_status" == "shutdown" ]]; then
                            log_info "Guest spento: invio QMP quit per chiudere QEMU."
                            qemu_request_quit || log_warn "QMP quit non riuscito; valuterò la terminazione controllata."
                            break
                        fi
                    fi
                    sleep 1
                    ((elapsed += 1))
                done
            else
                log_warn "QMP non disponibile: non è stato possibile richiedere lo spegnimento ACPI."
            fi

            # Dopo QMP quit attende che il processo QEMU termini.
            for ((qemu_elapsed=0; qemu_elapsed<qemu_exit_timeout; qemu_elapsed++)); do
                if qemu_process_matches_vm "$pid"; then
                    sleep 1
                else
                    shutdown_status=$?
                    break
                fi
            done

            if qemu_process_matches_vm "$pid"; then
                printf "\nLa VM è ancora attiva (stato guest: %s).\n" "${guest_status:-non verificabile}"
                IFS= read -r -n 1 -p "Vuoi terminare QEMU con SIGTERM? (s/N): " force_shutdown || force_shutdown="n"
                printf '\n'
                if [[ "$force_shutdown" != "s" && "$force_shutdown" != "S" ]]; then
                    log_warn "Spegnimento annullato: la VM resta attiva."
                    return 2
                fi
                log_warn "Terminazione SIGTERM richiesta dall'utente."
                qemu_was_active=true
            else
                shutdown_status=$?
                if (( shutdown_status == 2 )); then
                    log_error "Identità QEMU non verificabile: non termino il processo."
                    return 2
                fi
            fi

            # Se QEMU è ancora attivo, garantisce che cleanup_all disponga
            # del PID verificato: senza PID file la pulizia sarebbe solo pre-QEMU.
            if [[ "$qemu_was_active" == true ]]; then
                if qemu_restore_pidfile "$pid"; then
                    SCRIPT_PRE_QEMU_CLEANUP=false
                else
                    restore_status=$?
                    if (( restore_status == 1 )); then
                        SCRIPT_PRE_QEMU_CLEANUP=true
                    else
                        log_error "Impossibile ripristinare in sicurezza il PID file QEMU."
                        return 2
                    fi
                fi
            else
                SCRIPT_PRE_QEMU_CLEANUP=true
            fi

            cleanup_all || {
                log_error "Arresto o pulizia non completati: i residui non verificati sono stati conservati."
                return 2
            }
            if qemu_process_matches_vm "$pid"; then
                log_error "QEMU è ancora attivo: non dichiaro concluso l'arresto."
                return 2
            else
                shutdown_status=$?
                (( shutdown_status == 1 )) || {
                    log_error "Identità QEMU non verificabile dopo la pulizia."
                    return 2
                }
                # Se il PID file è scomparso durante la chiusura, il primo
                # cleanup può aver rinviato la pulizia: ora QEMU è assente.
                SCRIPT_PRE_QEMU_CLEANUP=true
                cleanup_all || {
                    log_error "QEMU è terminato, ma la pulizia finale non è riuscita."
                    return 2
                }
            fi
            [[ ! -e "$QEMU_PID_PATHFILE" ]] || {
                log_error "Il PID file è ancora presente: $QEMU_PID_PATHFILE"
                return 2
            }
            log_success "VM arrestata e file runtime rimossi."
            return 0
            ;;
        q|Q|"")
            log_info "Operazione annullata: la VM resta attiva."
            return 0
            ;;
        *)
            log_error "Scelta non valida. La VM resta attiva."
            return 2
            ;;
    esac
}

case "$VM_OS_TYPE" in
    WINDOWS | LINUX | MACOS) ;;
    *) 
      log_error "Sistema operativo guest \"$VM_OS_TYPE\" non supportato"
      die
      ;;
esac

# Rileva hardware prima di tutto
run_timed_step "Rilevamento hardware host" detect_host_info || die
# show_host_info

run_timed_step "Configurazione VM" build_vmconfig || die
run_timed_step "Configurazione dispositivi VM" build_vmdevices || die
run_timed_step "Verifica file dischi e ISO" validate_device_files || die

# Verifica dipendenze e permessi
run_timed_step "Verifica privilegi sudo" verify_sudo_privileges || die
run_timed_step "Verifica dipendenze" verify_dependencies || die
run_timed_step "Verifica moduli kernel" verify_kernel_modules || die

# Verifica ambiente
run_timed_step "Verifica ambiente" check_environment || die

# Tutti i controlli preliminari sono completati: gestisce ora l'eventuale VM già attiva.
local_existing_vm_status=0
if handle_existing_vm; then
    local_existing_vm_status=0
else
    local_existing_vm_status=$?
fi
case "$local_existing_vm_status" in
    0) exit 0 ;;
    1) ;;
    *) die ;;
esac

# Da qui in avanti il launcher possiede risorse runtime e può eseguire cleanup EXIT.
SCRIPT_CLEANUP_READY=true

# Da questo punto il launcher gestisce i percorsi runtime configurati.
# La pulizia preventiva verifica prima l'eventuale presenza di QEMU e dei daemon ausiliari.
# In assenza di QEMU, i residui appartenenti a questa VM possono essere rimossi in sicurezza.
SCRIPT_PRE_QEMU_CLEANUP=true

# Pulizia dei residui della precedente esecuzione.
run_timed_step "Pulizia precedente" cleanup_all || die

# setup_hugepages + da mettere SEMPRE PRIMA di setup_virtiofsd e sopratutto prima di prepare_qemu_arguments
run_timed_step "Preparazione HugePages" setup_hugepages || die

qemu_arguments=()
run_timed_step "Preparazione argomenti QEMU" prepare_qemu_arguments qemu_arguments || die

run_timed_step "Inizializzazione VirtIOFS" setup_virtiofsd || die
run_timed_step "Inizializzazione TPM" setup_swtpm || die

# FIX PERMESSI DISPOSITIVI (USB, ecc.)
run_timed_step "Permessi dispositivi" fix_permissions || die

log_debug "Argomenti QEMU:"
formatted_args=$(format_args "${qemu_arguments[@]}")

# Mantiene il comando esatto per mostrarlo soltanto in caso di errore.
qemu_command=()
[[ -n "$SUDO_CMD" ]] && qemu_command+=("$SUDO_CMD")
qemu_command+=("$QEMU_BIN_PATHFILE" "${qemu_arguments[@]}")

report_qemu_failure() {
    local output_file="${1:-}"
    local qemu_log_file="${QEMU_LOG_PATHFILE:-}"
    local found_output=false

    printf '\n=== COMANDO QEMU ===\n' >&2
    printf '%q ' "${qemu_command[@]}" >&2
    printf '\n' >&2

    if [[ -n "$output_file" ]]; then
        printf '\n=== OUTPUT QEMU (stdout/stderr) ===\n' >&2
        if [[ -s "$output_file" ]]; then
            cat -- "$output_file" >&2
            printf '\n' >&2
            found_output=true
        else
            printf 'File vuoto: %s\n' "$output_file" >&2
        fi
    fi

    if [[ -n "$qemu_log_file" && "$qemu_log_file" != "$output_file" ]]; then
        printf '\n=== LOG QEMU (-D) ===\n' >&2
        if [[ -s "$qemu_log_file" ]]; then
            cat -- "$qemu_log_file" >&2
            printf '\n' >&2
            found_output=true
        else
            printf 'File vuoto o non creato: %s\n' "$qemu_log_file" >&2
        fi
    fi

    if [[ "$found_output" == false ]]; then
        printf '\nNessuno dei file diagnostici QEMU contiene output.\n' >&2
    fi
}

run_timed_step "Riepilogo VM" show_vm_info || die

printf "%s\n" "${qemu_arguments[@]}" > "${SCRIPT_PATH}/qemu_args.txt"

# Imposta umask per creare socket con permessi corretti
umask 0007
if [[ -n "${SPICE_SOCKET_PATHFILE:-}" ]]; then
    spice_socket_dir="$(dirname -- "$SPICE_SOCKET_PATHFILE")"
    if ! mkdir -p -m 700 -- "$spice_socket_dir" || [[ ! -d "$spice_socket_dir" || ! -w "$spice_socket_dir" ]]; then
        log_error "Impossibile creare o scrivere la directory del socket SPICE: $spice_socket_dir"
        die
    fi
    chmod 700 -- "$spice_socket_dir" || {
        log_error "Impossibile impostare i permessi della directory del socket SPICE: $spice_socket_dir"
        die
    }
fi

STARTUP_END_NS=$(date +%s%N)
STARTUP_TOTAL_MS=$(((STARTUP_END_NS - STARTUP_TIMER_START_NS) / 1000000))
log_info "Durata totale preparazione VM (prima di QEMU): ${STARTUP_TOTAL_MS} ms"
log_operation "Avvio QEMU $([[ $QEMU_REQUIRE_SUDO == true ]] && echo 'con sudo')..."
QEMU_START_NS=$(date +%s%N)
# Anche con logging disabilitato conserva temporaneamente stderr/stdout di QEMU:
# in caso di errore il messaggio deve restare visibile anche con il logging disabilitato.
QEMU_CAPTURE_PATH="$QEMU_LOG_STDOUTERR_PATHFILE"
QEMU_CAPTURE_TEMP=false
if [[ "$QEMU_LOG_ENABLED" != "true" ]]; then
    QEMU_CAPTURE_PATH="$(mktemp "${TMPDIR:-/tmp}/${VM_NAME_SANITIZED}_qemu-error.XXXXXX")" || die
    QEMU_CAPTURE_TEMP=true
else
    # Crea esplicitamente la directory: altrimenti Bash può fallire la redirezione
    # prima ancora di eseguire QEMU, lasciando vuoto il file diagnostico.
    if ! mkdir -p -- "$(dirname -- "$QEMU_CAPTURE_PATH")"; then
        log_error "Impossibile creare la directory per l'output QEMU: $(dirname -- "$QEMU_CAPTURE_PATH")"
        die
    fi
fi
if ! : > "$QEMU_CAPTURE_PATH"; then
    log_error "Impossibile creare/scrivere il file di output QEMU: $QEMU_CAPTURE_PATH"
    die
fi
if "${qemu_command[@]}" > "$QEMU_CAPTURE_PATH" 2>&1; then
    exit_code=0
else
    exit_code=$?
fi
# Dopo il ritorno di QEMU in foreground il processo guest è terminato:
# la pulizia delle risorse preparate è sicura anche senza PID file.
if [[ "$QEMU_DAEMONIZE" != "true" ]]; then
    SCRIPT_PRE_QEMU_CLEANUP=true
else
    SCRIPT_PRE_QEMU_CLEANUP=false
fi
if [ "$QEMU_DAEMONIZE" = "true" ]; then
    if (( exit_code != 0 )); then
        SCRIPT_PRE_QEMU_CLEANUP=true
        log_error "=== AVVIO QEMU FALLITO [$exit_code] ==="
        report_qemu_failure "$QEMU_CAPTURE_PATH"
        if [[ "$QEMU_CAPTURE_TEMP" == "true" ]]; then
            rm -f -- "$QEMU_CAPTURE_PATH"
        fi
        exit "$exit_code"
    fi    
    # Attendi che il file PID sia creato e leggilo.
    QEMU_PID=""
    for ((i=1; i<=QEMU_STARTUP_TIMEOUT*2; i++)); do
        sleep 0.25
        if [[ -f "$QEMU_PID_PATHFILE" ]]; then
            QEMU_PID=$(${SUDO_CMD} cat "$QEMU_PID_PATHFILE" 2>/dev/null) || QEMU_PID=""
            [[ -n "$QEMU_PID" ]] && break
        fi
        sleep 0.25
    done
    if [[ ! "$QEMU_PID" =~ ^[0-9]+$ ]]; then
        log_error "PID QEMU assente o non valido nel file: $QEMU_PID_PATHFILE"
        report_qemu_failure "$QEMU_CAPTURE_PATH"
        die
    fi

    if qemu_process_matches_vm "$QEMU_PID"; then
        :
    else
        qemu_identity_status=$?
        log_error "Impossibile confermare l'identità di QEMU (PID $QEMU_PID, stato $qemu_identity_status)."
        die
    fi
    log_info "pid qemu: $QEMU_PID"
    if [[ "$QEMU_CAPTURE_TEMP" == "true" ]]; then
        rm -f -- "$QEMU_CAPTURE_PATH"
    fi

    log_debug "Watcher cleanup_all in abilitazione..."
    # Il watcher pulisce solo quando il PID non identifica più questa VM.
    (
        trap - EXIT ERR INT TERM USR1
        # Il watcher deve sopravvivere alla chiusura del terminale/launcher:
        # è responsabile della pulizia quando la VM termina QEMU.
        trap '' HUP
        exec >/dev/null 2>&1
        while :; do
            if qemu_process_matches_vm "$QEMU_PID"; then
                sleep 0.5
            else
                qemu_identity_status=$?
                case "$qemu_identity_status" in
                    1) SCRIPT_PRE_QEMU_CLEANUP=true; cleanup_all; break ;;
                    2) log_warn "Watcher: identità QEMU non verificabile; pulizia automatica sospesa."; break ;;
                esac
            fi
        done
    ) &
    # In modalità daemon la pulizia viene affidata al watcher: il processo
    # principale non deve terminare la VM appena avviata.
    log_info "Watcher cleanup_all abilitato" 

    # In modalità Remote Viewer il client deve restare in foreground:
    # mantiene attivo il launcher/terminale e presenta la console SPICE.
    # QEMU resta daemonizzato e indipendente dalla chiusura del client.
    if [[ "${DISPLAY_REMOTE_VIEWER:-false}" == "true" ]]; then
        # Attendi che QEMU resti vivo e che il server SPICE accetti connessioni.
        spice_ready=false
        if [[ -n "${SPICE_SOCKET_PATHFILE:-}" ]]; then
            spice_uri="spice+unix://${SPICE_SOCKET_PATHFILE}"
            for i in {1..40}; do
                if ! qemu_process_matches_vm "$QEMU_PID"; then
                    break
                fi
                [[ -S "$SPICE_SOCKET_PATHFILE" ]] && { spice_ready=true; break; }
                sleep 0.25
            done
        else
            spice_uri="spice://127.0.0.1:$SPICE_PORT"
            for i in {1..20}; do
                if ! qemu_process_matches_vm "$QEMU_PID"; then
                    break
                fi
                if ( : > "/dev/tcp/127.0.0.1/$SPICE_PORT" ) 2>/dev/null; then
                    spice_ready=true
                    break
                fi
                sleep 0.25
            done
        fi
        if [[ "$spice_ready" != "true" ]]; then
            log_error "Server SPICE non disponibile oppure QEMU è terminato."
            report_qemu_failure "$QEMU_CAPTURE_PATH"
            die
        fi

        # Da questo punto la VM è avviata e il watcher ne gestisce il lifecycle:
        # chiudere il terminale o Remote Viewer non deve spegnerla.
        SCRIPT_CLEANUP_READY=false
        log_operation "Apertura Remote Viewer su $spice_uri ..."
        if remote-viewer "$spice_uri"; then
            viewer_exit_code=0
        else
            viewer_exit_code=$?
        fi
        if (( viewer_exit_code != 0 )); then
            log_warn "Remote Viewer terminato con codice $viewer_exit_code; QEMU resta attivo in background."
        else
            log_info "Remote Viewer chiuso; QEMU resta attivo in background."
        fi
    else
        SCRIPT_CLEANUP_READY=false
    fi

    # ci pensa tools.sh 
    # ${SUDO_CMD} socat - UNIX-CONNECT:$QEMU_MONITOR_SOCKET_PATHFILE

    # MONITOR_TYPE="UNIX"
    # log_debug "Tipo di monitor $MONITOR_TYPE"
    # case $MONITOR_TYPE in
    #   "UNIX")
    #     log_info "Usando monitor UNIX su socket: $QEMU_MONITOR_SOCKET_PATHFILE"
    #     ${SUDO_CMD} socat - UNIX-CONNECT:$QEMU_MONITOR_SOCKET_PATHFILE
    #     ;;
    #   "TCP")
    #     log_info "Usando monitor TCP su porta: $MONITOR_TCP_PORT"
    #     ${SUDO_CMD} nc 127.0.0.1 $MONITOR_TCP_PORT
    #     ;;
    #   *)
    #     log_info "Usando monitor QMP su socket: $QEMU_QMP_SOCKET_PATHFILE"
    #     socat - UNIX-CONNECT:$QEMU_QMP_SOCKET_PATHFILE
    #     ;;
    # esac
else
    # La trap EXIT si occupa della pulizia finale.
    if [[ $exit_code -eq 0 ]]; then
        log_success "=== VM SPENTA CON SUCCESSO ==="
    else
        log_error "=== VM TERMINATA CON ERRORE [$exit_code] ==="
        report_qemu_failure "$QEMU_CAPTURE_PATH"
    fi

    if [[ "$QEMU_CAPTURE_TEMP" == "true" ]]; then
        rm -f -- "$QEMU_CAPTURE_PATH"
    fi
    exit "$exit_code"
fi