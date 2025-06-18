# File: tools.sh
# Tool interattivo QEMU - solo menu e logica contestuale

source "./tools_qemu_utils.sh"

config_file="windows.conf"

while getopts "c:" opt; do
  case $opt in
    c) config_file="$OPTARG";;
    *) echo "Uso: $0 [-c config_file]"; exit 1;;
  esac
done

source "$config_file"
MODULES_PATH="./modules"
source "${MODULES_PATH}/fallback_config.sh"

maybe_sudo

main_menu() {
  while true; do
    clear
    check_qemu_pid

    echo "=========== QEMU TOOL ==========="
    echo " [1] Collegamento dispositivi USB"
    echo " [2] Spegni la VM (shutdown guest)"
    echo " [3] Chiudi QEMU (termina processo)"
    echo " [4] Info QEMU"
    echo " [q] Esci"
    echo "================================="
    read -rsn1 key
    case "$key" in
      1) menu_usb ;;
      2) guest_shutdown ;;
      3) terminate_qemu ;;
      4) info_qemu_menu ;;
      q) exit 0 ;;
    esac
  done
}

# menu_usb() {
#   while true; do
#     clear
#     check_qemu_pid

#     echo "====== HOTPLUG USB DISPOSITIVI ======"
#     echo

#     mapfile -t usb_host_list < <(lsusb)
#     echo "===== Dispositivi USB HOST ====="
#     for i in "${!usb_host_list[@]}"; do
#       printf " [%02d] %s\n" "$i" "${usb_host_list[$i]}"
#     done

#     usb_vm_list=()
#     usb_output="$($SUDO_CMD socat - UNIX-CONNECT:"$QEMU_MONITOR_SOCKET_PATHFILE" <<< 'info usb' 2>/dev/null)"
#     while IFS= read -r line; do
#       [[ "$line" =~ ^[[:space:]]*Device ]] && usb_vm_list+=("$line")
#     done <<< "$usb_output"

#     echo
#     echo "===== Dispositivi USB VM ====="
#     for i in "${!usb_vm_list[@]}"; do
#       idx=$(( ${#usb_host_list[@]} + i ))
#       printf " [%02d] %s\n" "$idx" "${usb_vm_list[$i]}"
#     done

#     echo
#     echo " [r] Refresh   [Esc] Indietro   [q] Esci"
#     read -rsn1 key
#     case "$key" in
#       $'\e') return ;;
#       q) return ;;
#       r) continue ;;
#       [0-9])
#         num=$((10#$key))
#         total_host=${#usb_host_list[@]}
#         total_vm=${#usb_vm_list[@]}

#         if (( num < total_host )); then
#           handle_usb_select "host" "${usb_host_list[$num]}"
#         elif (( num < total_host + total_vm )); then
#           idx=$(( num - total_host ))
#           handle_usb_select "vm" "${usb_vm_list[$idx]}"
#         else
#           echo "Indice non valido."
#         fi
#         read -rsn1 -p "Premi un tasto per continuare…"
#         ;;
#     esac
#   done
# }
# Mostra il menu interattivo per collegare/rimuovere dispositivi USB
menu_usb() {
  while true; do
    clear
    check_qemu_pid

    echo "====== HOTPLUG USB DISPOSITIVI ======"
    echo

    # Lista dispositivi USB host
    mapfile -t usb_host_list < <(lsusb)
    echo "===== Dispositivi USB HOST ====="
    for i in "${!usb_host_list[@]}"; do
      idx=$((i + 1))
      printf " [%02d] %s\n" "$idx" "${usb_host_list[$i]}"
    done

    # Lista dispositivi USB collegati alla VM
    usb_vm_list=()
    usb_output="$($SUDO_CMD socat - UNIX-CONNECT:"$QEMU_MONITOR_SOCKET_PATHFILE" <<< 'info usb' 2>/dev/null)"
    while IFS= read -r line; do
      [[ "$line" =~ ^[[:space:]]*Device ]] && usb_vm_list+=("$line")
    done <<< "$usb_output"

    echo
    echo "===== Dispositivi USB VM ====="
    for i in "${!usb_vm_list[@]}"; do
      idx=$(( ${#usb_host_list[@]} + i + 1 ))
      printf " [%02d] %s\n" "$idx" "${usb_vm_list[$i]}"
    done

    echo
    echo " [r] Refresh   [Esc] Indietro   [q] Esci"
    read -rsn1 key
    case "$key" in
      $'\e') return ;;   # ESC = torna indietro
      q) exit 0 ;;       # q = esci completamente
      r) continue ;;
      [0-9])
        read -rsn1 -t 0.01 key2
        [[ "$key2" =~ [0-9] ]] && key+="$key2"
        num=$((10#$key))
        total_host=${#usb_host_list[@]}
        total_vm=${#usb_vm_list[@]}

        if (( num >= 1 && num <= total_host )); then
          handle_usb_select "host" "${usb_host_list[$((num - 1))]}"
        elif (( num > total_host && num <= total_host + total_vm )); then
          idx=$(( num - total_host - 1 ))
          handle_usb_select "vm" "${usb_vm_list[$idx]}"
        else
          echo "Indice non valido."
        fi
        read -rsn1 -p "Premi un tasto per continuare…"
        ;;
    esac
  done
}


# handle_usb_select() {
#   check_qemu_pid
#   local type="$1" line="$2"

#   if [[ "$type" == "host" ]]; then
#     if [[ "$line" =~ Bus[[:space:]]+([0-9]{3})[[:space:]]+Device[[:space:]]+([0-9]{3}): ]]; then
#       local bus="${BASH_REMATCH[1]}"
#       local device="${BASH_REMATCH[2]}"
#       echo "Hotplug USB: Bus=$bus Device=$device"
#       qemu_monitor_cmd "device_add usb-host,hostbus=$bus,hostaddr=$device"
#     else
#       echo "Formato linea USB host non riconosciuto."
#     fi
#   else
#     echo "Operazioni su dispositivi USB VM non implementate."
#   fi
# }
# Gestisce hotplug da host o rimozione da VM dei dispositivi USB selezionati
handle_usb_select() {
  check_qemu_pid

  local type="$1"
  local line="$2"

  if [[ "$type" == "host" ]]; then
    if [[ "$line" =~ Bus[[:space:]]+([0-9]{3})[[:space:]]+Device[[:space:]]+([0-9]{3}):[[:space:]]+ID[[:space:]]+([0-9a-fA-F]{4}):([0-9a-fA-F]{4}) ]]; then
      local raw_bus="${BASH_REMATCH[1]}"
      local raw_device="${BASH_REMATCH[2]}"
      local vendorid="0x${BASH_REMATCH[3]}"
      local productid="0x${BASH_REMATCH[4]}"

      local bus=$((10#$raw_bus))
      local device=$((10#$raw_device))

      local id="usbid_${raw_bus}_${raw_device}_${vendorid}_${productid}"
      echo ">> Provo a collegare il device host bus:$bus device:$device vendorid:$vendorid productid:$productid con id:$id alla VM..."
      qemu_monitor_cmd "device_add usb-host,hostbus=$bus,hostaddr=$device,id=$id"
    else
      echo "Non riesco a estrarre bus/device dal device host"
    fi

  elif [[ "$type" == "vm" ]]; then
    if [[ "$line" =~ ID:\ ([^[:space:]]+) ]]; then
      dev_id="${BASH_REMATCH[1]}"
      echo ">> Provo a rimuovere il device con ID $dev_id dalla VM..."
      qemu_monitor_cmd "device_del $dev_id"
    else
      echo "Non riesco a estrarre l'ID del device VM. Provo metodo alternativo..."

      # Metodo alternativo: provare a usare 'Port' o 'Bus' come id
      if [[ "$line" =~ Port:\ ([^[:space:]]+) ]]; then
        dev_id="${BASH_REMATCH[1]}"
        echo ">> Provo a rimuovere il device via porta $dev_id..."
        qemu_monitor_cmd "device_del $dev_id"
      elif [[ "$line" =~ Bus:\ ([^[:space:]]+) ]]; then
        dev_id="${BASH_REMATCH[1]}"
        echo ">> Provo a rimuovere il device via bus $dev_id..."
        qemu_monitor_cmd "device_del $dev_id"
      else
        echo "Non riesco a determinare un ID alternativo per la rimozione."
      fi
    fi
  else
    echo "Tipo di dispositivo sconosciuto: $type"
  fi
}


guest_shutdown() {
  check_qemu_pid
  echo "Invio comando di spegnimento guest..."
  qemu_monitor_cmd "system_powerdown"
}

terminate_qemu() {
  check_qemu_pid
  echo "Terminazione processo QEMU PID $qemu_pid..."
  $SUDO_CMD kill -SIGTERM "$qemu_pid"
}

info_qemu_menu() {
  while true; do
    clear
    echo "========== INFO QEMU =========="
    echo " PID:        $qemu_pid"
    echo " Uptime:     $(get_qemu_uptime)"
    echo " Eseguibile: $($SUDO_CMD readlink -f /proc/$qemu_pid/exe)"
    echo
    echo "Seleziona la sezione da visualizzare:"
    echo " [1] Risorse principali (CPU + Memoria)"
    echo " [2] Storage"
    echo " [3] Rete"
    echo " [4] Audio / Video / Input"
    echo " [5] Monitor / SPICE / TPM"
    echo " [a] Visualizza tutte le sezioni"
    echo
    echo " [q] Indietro"
    read -rsn1 key

    case "$key" in
      1)
        while true; do
          clear
          echo "------ Risorse principali ------"
          get_qemu_cpu_info
          get_qemu_memory_info
          echo
          echo " [r] Refresh   [Esc] Indietro   [q] Torna al menu QEMU"
          read -rsn1 k
          case "$k" in
            r) continue ;;
            $'\e') break ;;
            q) return ;;
          esac
        done
        ;;
      2)
        while true; do
          clear
          echo "------ Storage ------"
          get_qemu_storage_info
          echo
          echo " [r] Refresh   [Esc] Indietro   [q] Torna al menu QEMU"
          read -rsn1 k
          case "$k" in
            r) continue ;;
            $'\e') break ;;
            q) return ;;
          esac
        done
        ;;
      3)
        while true; do
          clear
          echo "------ Rete ------"
          get_qemu_network_info
          echo
          echo " [r] Refresh   [Esc] Indietro   [q] Torna al menu QEMU"
          read -rsn1 k
          case "$k" in
            r) continue ;;
            $'\e') break ;;
            q) return ;;
          esac
        done
        ;;
      4)
        while true; do
          clear
          echo "------ Audio / Video / Input ------"
          get_qemu_av_info
          echo
          echo " [r] Refresh   [Esc] Indietro   [q] Torna al menu QEMU"
          read -rsn1 k
          case "$k" in
            r) continue ;;
            $'\e') break ;;
            q) return ;;
          esac
        done
        ;;
      5)
        while true; do
          clear
          echo "------ Monitor / SPICE / TPM ------"
          get_qemu_monitor_spice_tpm_info
          echo
          echo " [r] Refresh   [Esc] Indietro   [q] Torna al menu QEMU"
          read -rsn1 k
          case "$k" in
            r) continue ;;
            $'\e') break ;;
            q) return ;;
          esac
        done
        ;;
      a)
        while true; do
          clear
          print_qemu_info
          echo
          echo " [r] Refresh   [Esc] Indietro   [q] Torna al menu QEMU"
          read -rsn1 k
          case "$k" in
            r) continue ;;
            $'\e') break ;;
            q) return ;;
          esac
        done
        ;;
      q) return ;;
    esac
  done
}

main_menu
