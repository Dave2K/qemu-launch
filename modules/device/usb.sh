#!/bin/bash
# Gestione dispositivi USB

# Array associativo globale per tracciare i controller già aggiunti a QEMU
declare -gA QEMU_USB_CONTROLLER_ALREADY_ADDED

# Array associativo globale per tracciare i controller allocati
declare -gA USB_CONTROLLER_ALLOCATIONS

generate_controller_usb_id() {
    local index_config=$1
    local index_device=$2
    local type_device=$(get_device_type "$index_device")
    local driver=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVER_NAME")

    echo $(generate_controller_id "${driver}")
}

usb_attach_device() {
    local index_config=$1
    local index_device=$2

    declare -a params=(
        "$DEVICE_PARAM_HOSTBUS_NAME"
        "$DEVICE_PARAM_HOSTADDR_NAME"
        "$DEVICE_PARAM_VENDORID_NAME"
        "$DEVICE_PARAM_PRODUCTID_NAME"
        "$DEVICE_PARAM_PORT_NAME"
        "$DEVICE_PARAM_BUS_NAME"
        "$DEVICE_PARAM_INTERFACE_NAME"
    )
    transfer_params_from_config_to_device "$index_config" "$index_device" params

    local controller_id=$(generate_controller_usb_id "$index_config" "$index_device")
    local index_controller
    if [[ -z "${USB_CONTROLLER_ALLOCATIONS[$controller_id]}" ]]; then
        # Controller nuovo - creazione
        add_device index_controller "$DEVICE_TYPE_CONTROLLER_NAME" "$DEVICE_PROFILE_TYPE_DEFAULT_NAME" "$controller_id"

        # Imposta parametri controller
        set_device_param "$index_controller" "$DEVICE_PARAM_DRIVER_NAME" "$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVER_NAME")"
        
        # Memorizza indice controller
        USB_CONTROLLER_ALLOCATIONS["$controller_id"]="$index_controller"
    else
        index_controller=${USB_CONTROLLER_ALLOCATIONS[$controller_id]}
    fi

    # Collega il dispositivo al controller
    set_device_param "$index_device" "$DEVICE_PARAM_CONTROLLERINDEX_NAME" "$index_controller"
}

qemu_usb_attach_device() {
    local index=$1
    local -n a_ref=$2

    #creazione controller USB se non esiste
    local index_controller=$(get_device_param "$index" "$DEVICE_PARAM_CONTROLLERINDEX_NAME")
    local controller_id=$(get_device_id "$index_controller")
    if [[ -z "${QEMU_USB_CONTROLLER_ALREADY_ADDED[$controller_id]}" ]]; then
        # Aggiungi controller USB a QEMU
        local driver=$(get_device_param "$index_controller" "$DEVICE_PARAM_DRIVER_NAME")
        a_ref+=("-device" "$driver,id=$controller_id")
        QEMU_USB_CONTROLLER_ALREADY_ADDED[$controller_id]=1
    fi    


    # Parametri opzionali
    declare -A optional_params_requested=(
        # ["$DEVICE_PARAM_ID_NAME"]="id"
        ["$DEVICE_PARAM_HOSTBUS_NAME"]="hostbus"
        ["$DEVICE_PARAM_HOSTADDR_NAME"]="hostaddr"        
        ["$DEVICE_PARAM_VENDORID_NAME"]="vendorid"
        ["$DEVICE_PARAM_PRODUCTID_NAME"]="productid"
    )
    local optional_args=$(get_qemu_params "$index" optional_params_requested)

    # # Parametri obbligatori
    # local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    local interface=$(get_device_param "$index" "$DEVICE_PARAM_INTERFACE_NAME")
    local device_args="$interface"
    [[ -n "$optional_args" ]] && device_args+=",$optional_args"
    a_ref+=("-device" "$device_args")
}