#!/bin/bash
# File: tools.sh
# Tool interattivo QEMU - solo menu e logica contestuale


SCRIPT_PATH="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
DEFAULTS_LOADER="${SCRIPT_PATH}/config/load_defaults.py"
if [[ ! -f "$DEFAULTS_LOADER" ]] || ! command -v python3 >/dev/null 2>&1; then
    echo "Errore: loader JSON o Python 3 non disponibile." >&2
    exit 1
fi
defaults_assignments="$(python3 "$DEFAULTS_LOADER")" || exit 1
eval "$defaults_assignments"
SCRIPT_ENABLE_ERR_TRAP=false
source "${SCRIPT_PATH}/modules/error_handling.sh"
script_install_error_handling

if ! source "${SCRIPT_PATH}/tools_utils.sh"; then
    echo "Errore: impossibile caricare tools_utils.sh" >&2
    exit 1
fi

# La configurazione deve essere scelta esplicitamente: mai usare Windows come default.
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

if [[ "$config_file" != /* && ! -f "$config_file" && -f "${SCRIPT_PATH}/$config_file" ]]; then
    config_file="${SCRIPT_PATH}/$config_file"
fi

if [[ ! -f "$config_file" ]]; then
    echo "Errore: file di configurazione non trovato: $config_file" >&2
    exit 1
fi

if ! source "$config_file"; then
    echo "Errore durante il caricamento della configurazione: $config_file" >&2
    exit 1
fi

MODULES_PATH="${SCRIPT_PATH}/modules"
if ! source "${MODULES_PATH}/fallback_config.sh"; then
    echo "Errore: impossibile caricare fallback_config.sh" >&2
    exit 1
fi

source "${MODULES_PATH}/process_manager.sh"

# Verifica permessi USB senza bloccare l'accesso al menu principale.
# Un problema di hotplug non deve impedire di gestire la VM o aprire Remote Viewer.
if ! verify_usb_permissions; then
    echo
    echo "ATTENZIONE: permessi USB non corretti; l'hotplug USB potrebbe non funzionare."
    echo "Continuo con il menu di gestione della VM."
fi

main_menu() {
  while true; do
    clear
    check_qemu_pid

    echo "=========== QEMU TOOL ==========="
    echo " [1] Collegamento dispositivi USB"
    echo " [2] Spegni la VM (shutdown guest)"
    echo " [3] Chiudi QEMU (termina processo)"
    echo " [4] Info QEMU"
    echo " [5] Riprendi la finestra QEMU"
    echo " [q] Esci"
    echo "================================="
    read -rsn1 key
    case "$key" in
      1) menu_usb ;;
      2) guest_shutdown ;;
      3) terminate_qemu ;;
      4) info_qemu_menu ;;
      5) riprendi_finestra_qemu ;;
      q) exit 0 ;;
    esac
  done
}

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
      
      # Funzione di correzione permessi dispositivo USB
      fix_usb_device_permissions() {
          local bus="$1"
          local device="$2"
          # Converti a 3 cifre con padding
          local bus_padded=$(printf "%03d" "$bus")
          local device_padded=$(printf "%03d" "$device")
          local dev_path="/dev/bus/usb/${bus_padded}/${device_padded}"

          if [[ ! -e "$dev_path" ]]; then
              echo "Il dispositivo USB non esiste: $dev_path" >&2
              return 1
          fi

          # Correzione permessi avanzata
          sudo chown root:kvm "$dev_path"
          sudo chmod 660 "$dev_path"
          sudo udevadm trigger --action=change --subsystem-match=usb "$dev_path"
          sleep 0.5
          
          echo "✅ Permessi corretti per $dev_path"
          return 0
      }

      # Funzione con doppio tentativo di collegamento
      usb_hotplug_with_retry() {
          local bus="$1"
          local device="$2"
          local id="$3"
          
          local cmd="device_add usb-host,hostbus=$bus,hostaddr=$device,id=$id"
          local res
          local status

          # PRIMO TENTATIVO
          res=$(echo "$cmd" | $SUDO_CMD socat - "UNIX-CONNECT:$QEMU_MONITOR_SOCKET_PATHFILE" 2>&1)
          status=$?
          
          # Controlla se l'errore indica problemi di permessi
          if [[ $status -ne 0 ]] || [[ "$res" =~ "failed to open" ]] || [[ "$res" =~ "Permission denied" ]]; then
              echo "🛠️  Primo tentativo fallito, correzione permessi in corso..."
              fix_usb_device_permissions "$bus" "$device"
              
              # SECONDO TENTATIVO
              res=$(echo "$cmd" | $SUDO_CMD socat - "UNIX-CONNECT:$QEMU_MONITOR_SOCKET_PATHFILE" 2>&1)
              status=$?
              if [[ $status -ne 0 ]] || [[ "$res" =~ "failed to open" ]]; then
                  echo "❌ Errore dopo correzione: $res"
                  return 1
              fi
          fi
          
          echo "$res"
          return $status
      }

      # ESEGUI HOTPLUG CON CORREZIONE AUTOMATICA
      if ! usb_hotplug_with_retry "$bus" "$device" "$id"; then
          echo "❌ Collegamento fallito dopo 2 tentativi"
      else
          echo "✅ Dispositivo collegato con successo!"
      fi
    else
      echo "Non riesco a estrarre bus/device dal device host"
    fi

  elif [[ "$type" == "vm" ]]; then
    if [[ "$line" =~ ID:\ ([^[:space:]]+) ]]; then
      dev_id="${BASH_REMATCH[1]}"
      echo ">> Provo a rimuovere il device con ID $dev_id dalla VM..."
      
      # Esegui comando di rimozione
      res=$(echo "device_del $dev_id" | $SUDO_CMD socat - "UNIX-CONNECT:$QEMU_MONITOR_SOCKET_PATHFILE" 2>&1)
      
      if [[ "$res" =~ "Error" ]]; then
          echo "❌ Errore nella rimozione: $res"
      else
          echo "✅ Dispositivo rimosso con successo!"
      fi
    else
      echo "Non riesco a estrarre l'ID del device VM. Provo metodo alternativo..."

      # Metodo alternativo: provare a usare 'Port' o 'Bus' come id
      if [[ "$line" =~ Port:\ ([^[:space:]]+) ]]; then
        dev_id="${BASH_REMATCH[1]}"
        echo ">> Provo a rimuovere il device via porta $dev_id..."
        res=$(echo "device_del $dev_id" | $SUDO_CMD socat - "UNIX-CONNECT:$QEMU_MONITOR_SOCKET_PATHFILE" 2>&1)
        
        if [[ "$res" =~ "Error" ]]; then
            echo "❌ Errore nella rimozione: $res"
        else
            echo "✅ Dispositivo rimosso con successo!"
        fi
      elif [[ "$line" =~ Bus:\ ([^[:space:]]+) ]]; then
        dev_id="${BASH_REMATCH[1]}"
        echo ">> Provo a rimuovere il device via bus $dev_id..."
        res=$(echo "device_del $dev_id" | $SUDO_CMD socat - "UNIX-CONNECT:$QEMU_MONITOR_SOCKET_PATHFILE" 2>&1)
        
        if [[ "$res" =~ "Error" ]]; then
            echo "❌ Errore nella rimozione: $res"
        else
            echo "✅ Dispositivo rimosso con successo!"
        fi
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

  local timeout="${QEMU_GUEST_SHUTDOWN_TIMEOUT:-60}"
  local qemu_timeout="${QEMU_SHUTDOWN_TIMEOUT:-15}"
  local guest_status="" process_status=0

  [[ "$timeout" =~ ^[0-9]+$ ]] && (( timeout > 0 )) || timeout=60
  [[ "$qemu_timeout" =~ ^[0-9]+$ ]] && (( qemu_timeout > 0 )) || qemu_timeout=15

  echo "Invio richiesta ACPI al guest tramite QMP..."
  if ! qemu_request_powerdown; then
    echo "Errore: richiesta QMP system_powerdown non riuscita."
    return 1
  fi

  echo -n "Attesa shutdown guest (max $timeout secondi)"
  while (( timeout > 0 )); do
    if qemu_process_matches_vm "$qemu_pid"; then
      :
    else
      process_status=$?
      [[ "$process_status" -eq 1 ]] && break
      echo
      echo "Errore: identità del processo QEMU non verificabile."
      return 1
    fi

    if guest_status="$(qemu_query_status 2>/dev/null)" && [[ "$guest_status" == "shutdown" ]]; then
      echo
      echo "Guest spento. Invio QMP quit..."
      qemu_request_quit || {
        echo "Errore: QMP quit non riuscito."
        return 1
      }
      break
    fi

    echo -n "."
    sleep 1
    ((timeout--))
  done
  echo

  echo -n "Attesa chiusura processo QEMU (max $qemu_timeout secondi)"
  while (( qemu_timeout > 0 )); do
    if qemu_process_matches_vm "$qemu_pid"; then
      echo -n "."
      sleep 1
      ((qemu_timeout--))
    else
      process_status=$?
      [[ "$process_status" -eq 1 ]] && {
        echo
        echo "VM arrestata correttamente."
        return 0
      }
      echo
      echo "Errore: identità del processo QEMU non verificabile."
      return 1
    fi
  done

  echo
  echo "Timeout: QEMU è ancora attivo. Nessuna terminazione forzata eseguita."
  return 1
}
terminate_qemu() {
  check_qemu_pid
  echo -n "ATTENZIONE: Terminazione forzata in corso... sei sicuro? (S/n) "
  read -r answer
  if [ "$answer" != "S" ]; then
    echo "Operazione annullata"
    return 1
  fi

  echo "Terminazione processo QEMU PID $qemu_pid..."
  if ! $SUDO_CMD kill -SIGTERM "$qemu_pid"; then
    echo "Impossibile inviare SIGTERM al processo QEMU $qemu_pid"
    return 1
  fi
  
  # Attesa effettiva della terminazione (verifica con gli stessi privilegi).
  echo -n "Attesa terminazione processo"
  local timeout="${QEMU_SHUTDOWN_TIMEOUT:-15}"
  while $SUDO_CMD kill -0 "$qemu_pid" 2>/dev/null && [ $timeout -gt 0 ]; do
    sleep 1
    echo -n "."
    ((timeout--))
  done
  echo
  
  if $SUDO_CMD kill -0 "$qemu_pid" 2>/dev/null; then
    echo "QEMU non ha terminato con SIGTERM."
    echo "SIGKILL può causare perdita di dati nel guest."
    echo -n "Vuoi procedere con SIGKILL? (s/N) "
    read -r force_answer
    if [[ "$force_answer" != "s" && "$force_answer" != "S" ]]; then
      echo "Terminazione forzata annullata; QEMU resta attivo."
      return 1
    fi
    echo "Forzatura terminazione con SIGKILL"
    if ! $SUDO_CMD kill -SIGKILL "$qemu_pid"; then
      echo "Errore: impossibile inviare SIGKILL a QEMU $qemu_pid"
      return 1
    fi
    sleep 1
    if $SUDO_CMD kill -0 "$qemu_pid" 2>/dev/null; then
      echo "Errore: QEMU risulta ancora attivo dopo SIGKILL"
      return 1
    fi
  fi
  return 0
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
    echo " [6] Parametri QEMU"
    echo " [a] Visualizza tutte le sezioni"
    echo
    echo " [Esc] Indietro"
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
      6)
        while true; do
          clear
          echo "------ Parametri QEMU ------"
          print_qemu_parameters | sed 's/^/  /'
          echo
          echo " [r] Refresh   [Esc] Indietro"
          read -rsn1 k
          case "$k" in
            r) continue ;;
            $'\e') break ;;
          esac
        done
        ;;
      a)
        while true; do
          clear
          print_qemu_info
          echo && echo "------ Parametri QEMU -----"
          print_qemu_parameters | sed 's/^/  /'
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
      $'\e') return ;;
    esac
  done
}

riprendi_finestra_qemu() {
  local spice_socket="${SPICE_SOCKET_PATHFILE:-}"
  local spice_uri=""

  if ! command -v remote-viewer >/dev/null 2>&1; then
    echo "Errore: remote-viewer non è installato o non è disponibile nel PATH." >&2
    read -rsn1 -p "Premi un tasto per continuare..."
    echo
    return 1
  fi

  if [[ -n "$spice_socket" ]]; then
    if [[ ! -S "$spice_socket" ]]; then
      echo "Errore: socket SPICE non trovato: $spice_socket" >&2
      echo "Controlla che la VM sia ancora in esecuzione e che il socket sia corretto." >&2
      read -rsn1 -p "Premi un tasto per continuare..."
      echo
      return 1
    fi
    spice_uri="spice+unix://$spice_socket"
  elif [[ "${SPICE_PORT:-}" =~ ^[0-9]+$ ]]; then
    spice_uri="spice://127.0.0.1:$SPICE_PORT"
    if ! ( : > "/dev/tcp/127.0.0.1/$SPICE_PORT" ) 2>/dev/null; then
      echo "Errore: server SPICE non raggiungibile sulla porta $SPICE_PORT." >&2
      read -rsn1 -p "Premi un tasto per continuare..."
      echo
      return 1
    fi
  else
    echo "Errore: endpoint SPICE non configurato per questa VM." >&2
    return 1
  fi

  remote-viewer "$spice_uri" >/dev/null 2>&1 &
  echo "Finestra VM riaperta tramite Remote Viewer (PID $!)."
  return 0
}
  
main_menu
