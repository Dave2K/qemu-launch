#!/bin/bash
# File: tools.sh

# =========================
# Tool interattivo QEMU - USB Hotplug
# =========================

config_file="windows.conf"

# Parsing CLI
while getopts "c:" opt; do
  case $opt in
    c) config_file="$OPTARG";;
    *) echo "Uso: $0 [-c config_file]"; exit 1;;
  esac
done

# Carico configurazione e fallback
source "$config_file"
MODULES_PATH="./modules"
source "${MODULES_PATH}/fallback_config.sh"

# === Imposta SUDO_CMD se serve ===
maybe_sudo() {
  SUDO_CMD=$([[ "$QEMU_REQUIRE_SUDO" == true ]] && echo "sudo" || echo "")
}
maybe_sudo

# === Rilevamento processo QEMU ===
check_qemu_pid() {
  local pid_file="$QEMU_PID_PATHFILE"

  echo -n "controllo file $pid_file..."
  if ! $SUDO_CMD test -f "$pid_file"; then
    echo "Errore: file PID non trovato ($pid_file)"
    exit 1
  fi
  echo -n "OK"

  local pid=$($SUDO_CMD cat "$pid_file")
  if ! $SUDO_CMD test -d "/proc/$pid"; then
    echo "Errore: processo QEMU non attivo (PID: $pid)"
    exit 1
  fi
  echo " PID $pid"

  local exe=$($SUDO_CMD readlink -f "/proc/$pid/exe" 2>/dev/null)
  if [[ "$exe" != *qemu-system-* ]]; then
    echo "Errore: PID $pid non appartiene a QEMU ($exe)"
    exit 1
  fi

  qemu_pid="$pid"
}
check_qemu_pid

# === Menu principale ===
main_menu() {
  while true; do
    clear
    check_qemu_pid

    echo "=========== QEMU TOOL ==========="
    echo " [1] Collegamento dispositivi USB"
    echo " [2] Spegni la VM (shutdown guest)"
    echo " [3] Chiudi QEMU (termina processo)"
    echo " [q] Esci"
    echo "================================="
    read -rsn1 key
    case "$key" in
      1) menu_usb;;
      2) guest_shutdown;;
      3) terminate_qemu;;
      q) exit 0;;
    esac
  done
}

# === Menu dispositivi USB ===
menu_usb() {
  while true; do
    clear
    check_qemu_pid

    echo "====== HOTPLUG USB DISPOSITIVI ======"
    echo " [r] Refresh  [Esc] Indietro  [q] Esci"
    echo

    # 1) Lista HOST
    mapfile -t usb_host_list < <(lsusb)
    echo "===== Dispositivi USB HOST ====="
    for i in "${!usb_host_list[@]}"; do
      printf " [%02d] %s\n" "$i" "${usb_host_list[$i]}"
    done

    # 2) Lista VM
    usb_vm_list=()
    usb_output="$($SUDO_CMD timeout 2 socat - UNIX-CONNECT:"$QEMU_MONITOR_SOCKET_PATHFILE" <<< 'info usb' 2>/dev/null)"

    while IFS= read -r line; do
      if [[ "$line" =~ ^[[:space:]]*Device ]]; then
        usb_vm_list+=("$line")
      fi
    done <<< "$usb_output"

    echo
    echo "===== Dispositivi USB VM ====="
    for i in "${!usb_vm_list[@]}"; do
      idx=$(( ${#usb_host_list[@]} + i ))
      printf " [%02d] %s\n" "$idx" "${usb_vm_list[$i]}"
    done

    echo
    read -rsn1 key
    case "$key" in
      $'\e') return ;;
      q) exit 0 ;;
      r) continue ;;
      [0-9])
        num=$((10#$key))
        total_host=${#usb_host_list[@]}
        total_vm=${#usb_vm_list[@]}

        if (( num < total_host )); then
          type="host"
          line="${usb_host_list[$num]}"
        elif (( num < total_host + total_vm )); then
          type="vm"
          idx=$(( num - total_host ))
          line="${usb_vm_list[$idx]}"
        else
          echo "Indice non valido."
          read -rsn1 -p "Premi un tasto per continuare…"
          continue
        fi

        handle_usb_select "$type" "$line"
        read -rsn1 -p "Premi un tasto per continuare…"
        ;;
      *) ;;
    esac
  done
}

# === Gestione selezione USB ===
handle_usb_select() {
  check_qemu_pid

  local type="$1"
  local line="$2"

  if [[ "$type" == "host" ]]; then
    if [[ "$line" =~ Bus[[:space:]]+([0-9]{3})[[:space:]]+Device[[:space:]]+([0-9]{3}) ]]; then
      local raw_bus="${BASH_REMATCH[1]}"
      local raw_device="${BASH_REMATCH[2]}"

      local bus=$((10#$raw_bus))
      local device=$((10#$raw_device))
      local id="usbid_${bus}_${device}"
      echo ">> Provo a collegare il device host bus:$bus device:$device con id:$id alla VM..."

      echo "device_add usb-host,hostbus=$bus,hostaddr=$device,id=$id" | $SUDO_CMD socat - UNIX-CONNECT:"$QEMU_MONITOR_SOCKET_PATHFILE"

    else
      echo "Non riesco a estrarre bus/device dal device host"
    fi

  elif [[ "$type" == "vm" ]]; then
    if [[ "$line" =~ ID:\ ([^[:space:]]+) ]]; then
      dev_id="${BASH_REMATCH[1]}"
      echo ">> Provo a rimuovere il device $dev_id dalla VM..."

      echo "device_del $dev_id" | $SUDO_CMD socat - UNIX-CONNECT:"$QEMU_MONITOR_SOCKET_PATHFILE"

    else
      echo "Non riesco a estrarre l'ID del device VM"
    fi
  else
    echo "Tipo di dispositivo sconosciuto: $type"
  fi
}

# === Spegni la VM (shutdown guest) ===
guest_shutdown() {
  echo ">> Invio comando di spegnimento alla VM..."
  echo "system_powerdown" | $SUDO_CMD socat - UNIX-CONNECT:"$QEMU_MONITOR_SOCKET_PATHFILE"
  sleep 2
}

# === Chiudi QEMU (kill processo) ===
terminate_qemu() {
  echo ">> Termino processo QEMU (PID: $qemu_pid)..."
  $SUDO_CMD kill "$qemu_pid"
  sleep 2
}

# === Avvio ===
main_menu
