#!/bin/bash
# File: launch.sh
# Descrizione: Script principale per avviare la VM. Carica tutti i moduli e gestisce il ciclo di vita.

# set -euo pipefail

# Defaults
config_file="windows.conf"
# Opzioni CLI
while getopts "c:" opt; do
  case $opt in
    c) config_file="$OPTARG";;
    *) echo "Uso: $0 [-c config_file]"; exit 1;;
  esac
done

# Verifica se il file di configurazione esiste
if [[ ! -f "$config_file" ]]; then
    log_error "File di configurazione $config_file non trovato"
    die
fi

# Carica il file di configurazione
source "$config_file"
SCRIPT_PATH="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
MODULES_PATH="${SCRIPT_PATH}/modules"

source "${MODULES_PATH}/fallback_config.sh"
source "${MODULES_PATH}/logging.sh"

######################
die() {
    # Invia un segnale personalizzato al processo principale
    kill -s USR1 $$    
    # Termina il subshell
    exit 1
}
# trappa le subshell #
handle_die_signal() {
    echo "Ricevuto segnale di terminazione da un subshell" >&2
    # cleanup_all
    exit 1
}
trap handle_die_signal USR1
######################

# ====================================================
# VERIFICA OBBLIGATORIA GRUPPO KVM
# ====================================================
if ! groups | grep -q '\bkvm\b'; then
    log_error "L'utente non è nel gruppo 'kvm'. Per risolvere:"
    log_error "  sudo usermod -aG kvm $USER"
    log_error "e poi esegui un nuovo login o esegui 'newgrp kvm'."
    die
fi

if [ -f "$QEMU_PID_PATHFILE" ]; then
  pid=$(sudo cat "$QEMU_PID_PATHFILE")
  if [ -n "$pid" ] && [ -d "/proc/$pid" ]; then
    exe=$(sudo readlink -f "/proc/$pid/exe" 2>/dev/null)
    log_warn "⚠️  QEMU sembra già in esecuzione per questa sessione:"
    log_warn "    → PID: $pid"
    log_warn "    → Binario: $exe"
    log_warn "    → PID file: $QEMU_PID_PATHFILE"
    log_warn
    log_warn "Suggerimento: se la VM è bloccata o zombie, rimuovi il PID file:"
    log_warn "    sudo rm \"$QEMU_PID_PATHFILE\""
    die
  else
    log_warn "🟡 Attenzione: PID file presente ma il processo non è attivo (PID $pid)"
    log_warn "Pulisco il file $QEMU_PID_PATHFILE..."
    sudo rm -f "$QEMU_PID_PATHFILE"
  fi
fi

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

case "$VM_OS_TYPE" in
    WINDOWS | LINUX | MACOS) ;;
    *) 
      log_error "Sistema operativo guest \"$VM_OS_TYPE\" non supportato"
      die
      ;;
esac

trap 'cleanup_all' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# Rileva hardware prima di tutto
detect_host_info
# show_host_info

build_vmconfig
build_vmdevices

# Verifica dipendenze e permessi
verify_sudo_privileges
verify_dependencies
verify_kernel_modules

# Verifica ambiente
check_environment

# Verifica se il file di log esiste e lo rimuove   
cleanup_all

# setup_hugepages + da mettere SEMPRE PRIMA di setup_virtiofsd e sopratutto prima di prepare_qemu_arguments
setup_hugepages 

qemu_arguments=()
prepare_qemu_arguments qemu_arguments

setup_virtiofsd
setup_swtpm

# FIX PERMESSI DISPOSITIVI (USB, ecc.)
fix_permissions

log_debug "Argomenti QEMU:"
formatted_args=$(format_args "${qemu_arguments[@]}")
log_debug "$SUDO_CMD $QEMU_BIN_PATHFILE $formatted_args"

show_vm_info

printf "%s\n" "${qemu_arguments[@]}" > ${SCRIPT_PATH}/qemu_args.txt

# Imposta umask per creare socket con permessi corretti
umask 0007

log_operation "Avvio QEMU $([[ $QEMU_REQUIRE_SUDO == true ]] && echo 'con sudo')..."
$SUDO_CMD "$QEMU_BIN_PATHFILE" "${qemu_arguments[@]}" > $QEMU_LOG_STDOUTERR_PATHFILE 2>&1

exit_code=$?
if [ "$QEMU_DAEMONIZE" = "true" ]; then    
    # Attendi che il file PID sia creato e leggilo
    for i in {1..10}; do
        sleep 0.25
        if [ -f "$QEMU_PID_PATHFILE" ]; then
            QEMU_PID=$(${SUDO_CMD} cat "$QEMU_PID_PATHFILE")
            break
        fi
        sleep 0.25
    done
    if [ -z "$QEMU_PID" ]; then
        log_error "Impossibile ottenere il PID di QEMU dal file: $QEMU_PID_PATHFILE"
        die
    fi
    log_info "pid qemu: $QEMU_PID"
    
    log_debug "Watcher cleanup_all in abilitazione..." 
    # Watcher per la terminazione di QEMU
    (
        while ${SUDO_CMD} kill -0 "$QEMU_PID" 2>/dev/null; do
            sleep 0.5
        done
        cleanup_all
    ) &
    # Rimuove il trap iniziale con cleanup_all
    trap - EXIT INT TERM  
    log_info "Trap modificato" 
    log_info "Watcher cleanup_all abilitato" 

    # if [ "$DISPLAY_SPICEAPP" != "true" ]; then
    #     remote-viewer spice://127.0.0.1:$SPICE_PORT &
    # fi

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
  # QEMU è terminato in foreground: esegui la pulizia una sola volta
  # e conserva il suo exit code originale.
  trap - EXIT INT TERM
  cleanup_all

  if [[ $exit_code -eq 0 ]]; then
      log_success "=== VM SPENTA CON SUCCESSO ==="
  else
      log_error "=== VM TERMINATA CON ERRORE [$exit_code] ==="
      cat "$QEMU_LOG_STDOUTERR_PATHFILE"
  fi

  # In caso di errore lascia leggere il messaggio e attendi un tasto.
  # Se QEMU termina correttamente, esci subito e chiudi il terminale.
  if [[ $exit_code -ne 0 && -t 0 ]]; then
      echo
      read -r -n 1 -s -p "Premi un tasto per continuare"
      echo
  fi

  exit "$exit_code"
fi