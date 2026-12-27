#!/bin/bash
# File: modules/vm_device.sh

# Carica i moduli per la gestione specifica dei dispositivi
load_device_modules() {
    local devices_dir="${BASH_SOURCE%/*}/device"
    
    for module in "$devices_dir"/*.sh; do
        [[ -f "$module" ]] || continue
        source "$module"
        log_trace "Caricato modulo dispositivo: $(basename "$module")"
    done
}

# Imposta un valore in VM_DEVICES con chiave formattata
set_vm_device() {
    local key="$1"
    local value="$2"
    VM_DEVICES["$key"]="$value"
}

# Recupera un valore da VM_DEVICES
get_vm_device() {
    local key="$1"
    echo "${VM_DEVICES[$key]-}"
}

# construisce la chiave inizale + il carattere separatore
build_device_keycs(){
    local index=$1
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local dec_index=$((10#$index))  # converte "01", "002", ecc. in decimale puro
    printf "%02d%s%s%s" "$dec_index" "$cs" "$VM_CONFIG_FAMILY_KEY" "$cs"
}

# Gestione param device
build_device_param_key() {
    local index=$1 param=$2 
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local keybase=$(build_device_keycs "${index}")
    echo "${keybase}${param}"
}
get_device_param() {
    local index=$1 param=$2 optional=${3:-false}
    local key
    key=$(build_device_param_key "$index" "$param")
    local value=$(get_vm_device "$key")
     [[ -n "$value" ]] && { echo "$value"; return; }
    # Se opzionale, restituisci stringa vuota (cioè "null" semantico in Bash)
    if [[ "$optional" == true ]]; then
        echo ""
        return
    fi

    log_error "Parametro obbligatorio mancante: '$param' per #$index"
    die
}
set_device_param() {
    local index=$1 param=$2 value=$3
    local key
    key=$(build_device_param_key "$index" "$param")
    set_vm_device "$key" "$value"
}

# Gestione tipo elemento
build_device_id_key() {
    local index=$1
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local keybase=$(build_device_keycs "${index}")
    echo "${keybase}${DEVICE_PARAM_ID_NAME}"
}
get_device_id() {
    local index=$1
    local key=$(build_device_id_key "$index")
    get_vm_device "$key"
}
set_device_id() {
    local index=$1 device_id_value=$2
    local key=$(build_device_id_key "$index")
    set_vm_device "$key" "$device_id_value"
}

# Gestione tipo elemento
build_device_type_key() {
    local index=$1
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local keybase=$(build_device_keycs "${index}")
    echo "${keybase}${DEVICE_PARAM_TYPE_NAME}"
}
get_device_type() {
    local index=$1
    local key=$(build_device_type_key "$index")
    get_vm_device "$key"
}
set_device_type() {
    local index=$1 device_type_value=$2
    local key=$(build_device_type_key "$index")
    set_vm_device "$key" "$device_type_value"
}

# Gestione profilo elemento
build_device_profile_key() {
    local index=$1
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local keybase=$(build_device_keycs "${index}")
    echo "${keybase}${DEVICE_PARAM_PROFILE_NAME}"
}
get_device_profile() {
    local index=$1
    local key=$(build_device_profile_key "$index")
    get_vm_device "$key"
}
set_device_profile() {
    local index=$1 device_profile_value=$2
    local key=$(build_device_profile_key "$index")
    set_vm_device "$key" "$device_profile_value"
}

# Restituisce il numero totale di elementi
get_device_count() {
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local -A seen=()
    for key in "${!VM_DEVICES[@]}"; do
        if [[ "$key" =~ ^0*([0-9]+)${cs} ]]; then
            seen["$((10#${BASH_REMATCH[1]}))"]=1
        fi
    done
    echo "${#seen[@]}"
}

# Restituisce il numero totale di dispositivi configurati in base al tipo
get_device_count_by_type() {
    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local type_filter="$1"
    local -A seen=()

    local regex="^0*([0-9]+)${cs}${VM_CONFIG_FAMILY_KEY}${cs}${DEVICE_PARAM_TYPE_NAME}\$"

    for key in "${!VM_DEVICES[@]}"; do
        if [[ "$key" =~ $regex ]]; then
            local id="${BASH_REMATCH[1]}"
            local type="${VM_DEVICES[$key]}"
            [[ "$type" == "$type_filter" ]] && seen["$id"]=1
        fi
    done

    echo "${#seen[@]}"
}

generate_device_id() {
    local device_index=$1
    local device_type=$2
    local type_count=$3
    local prefix="${VM_CONFIG_DEVICE_ID_PREFIX}"
    # echo "${prefix}_${device_index}_${device_type}_${type_count}"
    echo "${device_type}_${type_count}"
}

generate_controller_id() {
    local type="$1"
    local custom="${2:-1}"
    local prefix="$VM_CONFIG_CONTROLLER_ID_PREFIX"
    echo "${prefix}_${type}_${custom}"
}

generate_iothread_id() {
    local index_device="$1"
    local prefix="$VM_CONFIG_IOTHREAD_ID_PREFIX"
    echo "${prefix}_${index_device}"
}

generate_namespace_id() {
    local index_device="$1"
    local prefix="$VM_CONFIG_NAMESPACE_ID_PREFIX"
    echo "${prefix}_${index_device}"
}

generate_usb_id() {
    local index_device="$1"
    local prefix="$VM_CONFIG_USB_ID_PREFIX"
    echo "${prefix}_${index_device}"
}

# Aggiunge un elemento in VM_DEVICES settando type e profile
add_device() {
    local -n device_index_ref=$1
    local device_type=$2
    local device_profile=$3
    local device_id=$4
    local device_count=$(get_device_count)    
    local type_count=$(get_device_count_by_type "$device_type")
    
    device_index_ref=$(printf "%02d" $((device_count + 1)))
    type_count=$((type_count + 1))

    if [[ -z "$device_id" ]]; then
        device_id=$(generate_device_id $device_index_ref $device_type $type_count)
    fi

    set_device_id "${device_index_ref}" "${device_id}"
    set_device_type "${device_index_ref}" "${device_type}"
    set_device_profile "${device_index_ref}" "${device_profile}"
}


build_vmdevices() {
    log_operation "Caricamento moduli..."
    load_device_modules

    log_operation "Inizio parsing VM_CONFIG e registrazione in VM_DEVICES"

    # Mappa per tracciare i controller creati
    local config_count=$(get_config_count)
    # log_trace "config_count=$config_count"
    for ((index_config=1; index_config<=config_count; index_config++)); do
        local config_type=$(get_config_type $index_config)
        local config_profile=$(get_config_profile $index_config)
        local config_id=$(get_config_param $index_config $DEVICE_PARAM_ID_NAME true)
        log_trace ""
        log_trace "config_type=$config_type config_profile=$config_profile config_id=$config_id"

        local index_device
        add_device index_device $config_type $config_profile $config_id

        device_type=$(get_device_param $index_device $DEVICE_PARAM_TYPE_NAME)
        log_trace "index_device=$index_device device_type=$device_type"
        log_trace ""
        case "$device_type" in
            $DEVICE_TYPE_OVMFCODE_NAME | \
            $DEVICE_TYPE_OVMFVARS_NAME | \
            $DEVICE_TYPE_IDECD_NAME | \
            $DEVICE_TYPE_IDEHD_NAME ) drive_attach_device "$index_config" "$index_device" ;;

            $DEVICE_TYPE_NVME_NAME ) nvme_attach_device "$index_config" "$index_device" ;;
            $DEVICE_TYPE_VIRTIOBLK_NAME ) virtioblk_attach_device "$index_config" "$index_device" ;;
            $DEVICE_TYPE_SCSI_NAME ) scsi_attach_device "$index_config" "$index_device" ;;
            $DEVICE_TYPE_SATA_NAME ) sata_attach_device "$index_config" "$index_device" ;;
            
            $DEVICE_TYPE_NETWORK_NAME ) network_attach_device "$index_config" "$index_device" ;;
            
            $DEVICE_TYPE_USBHOST_NAME | \
            $DEVICE_TYPE_USBTABLET_NAME | \
            $DEVICE_TYPE_USBKEYBOARD_NAME | \
            $DEVICE_TYPE_USBMOUSE_NAME ) usb_attach_device "$index_config" "$index_device" ;;
            
            *) 
                log_error "Tipo dispositivo non supportato: '$device_type'"
                die
                ;;
        esac
    done

    log_trace ""
    log_trace "=== Parsing VM_CONFIG completato, risultati array VM_DEVICES  ==="
    log_trace ""
    log_array_vm VM_DEVICES
    log_trace ""
# exit
    log_operation "Completato parsing VM_CONFIG e registrazione in VM_DEVICES"
}

# Cerca dispositivi che soddisfano TUTTI i parametri passati come array associativo
# Input:
#   $1 = nome array associativo contenente parametri e valori da cercare (es: search_params)
# Output:
#   echo una lista di indici (es: "03 07 15") corrispondenti
# Esempio di utilizzo:
#   # Trova il namespace associato a questo device
#     declare -A search_conditions=(
#         [type]="namespace"
#         [drive_id]="$device_id"
#     )
#     local namespace_matches=()
#     local results
#     results=$(find_devices_by_params search_conditions)
#     read -r -a namespace_matches <<< "$results"

#     if [[ ${#namespace_matches[@]} -ne 1 ]]; then
#         log_error "Atteso un solo namespace per il device NVMe '$device_id', trovati: ${#namespace_matches[@]} → ${namespace_matches[*]}"
#         die
#     fi

#     local index_ns=${namespace_matches[0]} # index del namespace trovato
#
find_devices_by_params() {
    local -n search_params=$1

    local cs=$VM_CONFIG_CHAR_SEPARATOR
    local family=$VM_CONFIG_FAMILY_KEY

    # Raccoglie tutti gli indici presenti in VM_DEVICES
    local -A indices=()
    for key in "${!VM_DEVICES[@]}"; do
        if [[ "$key" =~ ^(0*[0-9]+)${cs}${family}${cs} ]]; then
            local raw_index="${BASH_REMATCH[1]}"
            # Mantieni indice con zeri a sinistra così com'è nella chiave
            indices["$raw_index"]=1
        fi
    done

    # log_trace "[find_devices_by_params] Indici trovati: ${!indices[*]}"

    local results=()

    # Per ogni indice controlla che tutti i parametri combacino
    for index in "${!indices[@]}"; do
        local match_all=true
        # log_trace "[find_devices_by_params] Verifica indice: $index"

        for param in "${!search_params[@]}"; do
            # Usa indice con zeri per formare la chiave esatta
            local key="${index}${cs}${family}${cs}${param}"
            local val="${VM_DEVICES[$key]-}"

            # log_trace "[find_devices_by_params]   Chiave=$key, Valore cercato='${search_params[$param]}', Valore trovato='$val'"

            if [[ "${search_params[$param]}" != "$val" ]]; then
                # log_trace "[find_devices_by_params]   Mismatch su '$param', skip indice $index"
                match_all=false
                break
            fi
        done

        if $match_all; then
            # log_trace "[find_devices_by_params]   Match completo su indice $index"
            results+=("$index")
        fi
    done

    # log_trace "[find_devices_by_params] Risultati trovati: ${results[*]}"
    echo "${results[*]}"
}

get_qemu_params() {
    local index="$1"
    local -n device_params="$2"
    local qemu_params=""

    for param in "${!device_params[@]}"; do
        local param_value=$(get_device_param "$index" "$param" true)
        local param_name="${device_params[$param]}"

        [[ -n "$param_value" ]] && qemu_params+="${qemu_params:+,}$param_name=$param_value"
    done

    echo "$qemu_params"
}

transfer_params_from_config_to_device() {
    local index_config=$1
    local index_device=$2
    local -n params_ref=$3
    # Estrai e imposta tutti i parametri
    for param in "${params_ref[@]}"; do
        local value=$(get_config_param "$index_config" "$param" true)
        [[ -n "$value" ]] && set_device_param "$index_device" "$param" "$value"
    done
}

# Verifica i backing file dei dispositivi di storage prima di avviare QEMU.
# Accetta file regolari (QCOW2/RAW/ISO) e block device leggibili.
validate_device_files() {
    local device_count index_num index_key device_type file_path errors=0

    device_count=$(get_device_count)
    for ((index_num=1; index_num<=device_count; index_num++)); do
        printf -v index_key "%02d" "$index_num"
        device_type=$(get_device_type "$index_key")

        case "$device_type" in
            "$DEVICE_TYPE_IDECD_NAME"|"$DEVICE_TYPE_IDEHD_NAME"|"$DEVICE_TYPE_NVME_NAME"|"$DEVICE_TYPE_SCSI_NAME"|"$DEVICE_TYPE_SATA_NAME"|"$DEVICE_TYPE_VIRTIOBLK_NAME")
                file_path=$(get_device_param "$index_key" "$DEVICE_PARAM_FILE_NAME" true)
                [[ -n "$file_path" ]] || continue
                if [[ ! ( -f "$file_path" || -b "$file_path" ) || ! -r "$file_path" ]]; then
                    log_error "File del dispositivo '$device_type' non trovato o non leggibile: $file_path"
                    errors=$((errors + 1))
                fi
                ;;
        esac
    done

    if (( errors > 0 )); then
        log_error "Verifica storage fallita: $errors file richiesto/i non disponibile/i. QEMU non verrà avviato."
        return 1
    fi

    log_info "Verifica file dei dispositivi di storage completata."
    return 0
}
