#!/bin/bash
# File: tools.sh

set -euo pipefail

SCRIPT_PATH=$(cd "$(dirname "${BASH_SOURCE[0]}")" &>/dev/null && pwd)
source "${SCRIPT_PATH}/vm_config_win.sh"
MODULES_PATH="${SCRIPT_PATH}/modules"

source "${MODULES_PATH}/fallback_config.sh"
source "${MODULES_PATH}/logging.sh"
source "${MODULES_PATH}/sw_support.sh"
source "${MODULES_PATH}/usb_permissions.sh"
source "${MODULES_PATH}/kvm_permissions.sh"

init_logging
log_debug "Avvio script qmp.sh"

declare -A REQUIRED_DEPS=(
    ["socat"]="socat"
    ["jq"]="jq"
    ["lsusb"]="usbutils"
)
check_packages REQUIRED_DEPS || { log_error "Dipendenze mancanti"; die; }

declare -A USB_HOST_DEVICES=()
declare -A USB_GUEST_DEVICES=()
QEMU_PID=""

verify_connection() {
    log_operation "Verifica connessioni ..."
    QEMU_PID=$(pgrep -f "qemu-system-x86_64.*${VM_NAME}")
    [[ -z "$QEMU_PID" ]] && { log_error "Nessun processo QEMU trovato per la VM ${VM_NAME}"; return 1; }
    log_success "Connesso a QEMU (PID: $QEMU_PID) per la VM ${VM_NAME}"

    [[ ! -S "$QEMU_QMP_SOCKET_PATHFILE" ]] && { log_error "Socket QMP non trovato in ${QEMU_QMP_SOCKET_PATHFILE}"; return 1; }
    local handshake_qmp
    handshake_qmp=$(timeout 2 socat UNIX-CONNECT:"$QEMU_QMP_SOCKET_PATHFILE" STDIO <<<'{"execute":"qmp_capabilities"}')
    if ! jq -e '.return' <<< "$handshake_qmp" &>/dev/null; then
        log_error "Handshake QMP fallito. Risposta: $handshake_qmp"
        return 1
    fi
    log_success "Connessione QMP verificata con successo"

    [[ ! -S "$QEMU_MONITOR_SOCKET_PATHFILE" ]] && { log_error "Socket MONITOR non trovato in ${QEMU_MONITOR_SOCKET_PATHFILE}"; return 1; }
    local monitor_handshake
    monitor_handshake=$(timeout 2 socat -T1 UNIX-CONNECT:"$QEMU_MONITOR_SOCKET_PATHFILE" STDIO <<< 'help')
    if [[ -z "$monitor_handshake" ]]; then
        log_error "Handshake MONITOR fallito. Nessuna risposta dal monitor."
        return 1
    fi
    log_success "Connessione MONITOR verificata con successo"
    
    return 0
}

get_host_usb_array() {
    USB_HOST_DEVICES=()
    local index=1

    while IFS= read -r line; do
        local bus dev vid_pid name device_path bDeviceClass # tag=""
        bus=$(echo "$line" | awk '{print $2}')
        dev=$(echo "$line" | awk '{print $4}' | tr -d ':')
        vid_pid=$(echo "$line" | grep -oP 'ID \K[0-9a-f]{4}:[0-9a-f]{4}')
        name=$(echo "$line" | cut -d' ' -f7-)

        USB_HOST_DEVICES["$bus|$dev|$vid_pid"]="bus=$bus dev=$dev id=$vid_pid name=$name"
    done < <(lsusb)
}

get_guest_usb_array() {
    USB_GUEST_DEVICES=()
    local index=1
    local output

    output=$(echo '{"execute": "human-monitor-command", "arguments": {"command-line": "info usb"}}' | socat - UNIX-CONNECT:"$QEMU_MONITOR_SOCKET_PATHFILE")

    while IFS= read -r line; do
        [[ "$line" =~ ^Bus ]] || continue
        USB_GUEST_DEVICES["$index"]="guest|$line"
        ((index++))
    done <<< "$output"
}

list_usb_devices() {
    echo
    echo "=== Dispositivi USB Host ==="
    for i in $(seq 1 "${#USB_HOST_DEVICES[@]}"); do
        echo "${USB_HOST_DEVICES[$i]}"
    done

    echo
    echo "=== Dispositivi USB Guest ==="
    for i in $(seq 1 "${#USB_GUEST_DEVICES[@]}"); do
        echo "${USB_GUEST_DEVICES[$i]}"
    done
}

usb_management() {
    while true; do
        clear
        echo "========================================"
        echo " QEMU USB MANAGER - ${VM_NAME}"
        echo "========================================"
        echo " QEMU PID: $QEMU_PID"
        echo " QMP Socket: $QEMU_QMP_SOCKET_PATHFILE"
        echo " socat - UNIX-CONNECT:${QEMU_QMP_SOCKET_PATHFILE}"
        echo " MONITOR Socket: $QEMU_MONITOR_SOCKET_PATHFILE"
        echo " socat - UNIX-CONNECT:${QEMU_MONITOR_SOCKET_PATHFILE}"
        echo "----------------------------------------"

        get_host_usb_array
        get_guest_usb_array
        list_usb_devices

        echo ""
        echo "Seleziona dispositivo (numero) o q per uscire"
        echo "----------------------------------------"
        read -rp "Scelta: " choice

        if [[ "$choice" =~ ^[qQ]$ ]]; then
            log_debug "Uscita da usb_management"
            return
        elif [[ "$choice" =~ ^[0-9]+$ ]]; then
            local total=$(( ${#USB_HOST_DEVICES[@]} + ${#USB_GUEST_DEVICES[@]} ))
            if (( choice >= 1 && choice <= total )); then
                # Qui puoi implementare la gestione del dispositivo selezionato
                echo "Hai selezionato dispositivo numero $choice"
                sleep 1
            else
                echo "Numero dispositivo non valido!"
                sleep 1
            fi
        else
            echo "Opzione non valida!"
            sleep 1
        fi
    done
}

main_menu() {
    while true; do
        clear
        echo "========================================"
        echo " QEMU USB MANAGER - ${VM_NAME}"
        echo "========================================"
        echo " QEMU PID: $QEMU_PID"
        echo " QMP Socket: $QEMU_QMP_SOCKET_PATHFILE"
        echo " socat - UNIX-CONNECT:${QEMU_QMP_SOCKET_PATHFILE}"
        echo " MONITOR Socket: $QEMU_MONITOR_SOCKET_PATHFILE"
        echo " socat - UNIX-CONNECT:${QEMU_MONITOR_SOCKET_PATHFILE}"
        echo "----------------------------------------"
        echo "1) Gestione USB"
        echo "2) Apri shell Monitor QEMU (socat)"
        echo "3) Apri shell QMP QEMU (socat)"
        echo "q) Esci"
        echo "----------------------------------------"

        read -rp "Scelta: " choice
        case "$choice" in
            1) usb_management ;;
            2) socat - UNIX-CONNECT:"$QEMU_MONITOR_SOCKET_PATHFILE" ;;
            3) socat - UNIX-CONNECT:"$QEMU_QMP_SOCKET_PATHFILE" ;;
            q|Q) log_debug "Uscita dallo script"; exit 0 ;;
            *) echo "Opzione non valida!"; sleep 1 ;;
        esac
    done
}

verify_connection || { log_error "Impossibile connettersi"; die; }
main_menu