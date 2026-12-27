#!/bin/bash
# File: modules/device/drive.sh

drive_attach_device() {
    local index_config=$1
    local index_device=$2
    
    local drive_params_requested=(
        "$DEVICE_PARAM_FILE_NAME"
        "$DEVICE_PARAM_FORMAT_NAME"
        "$DEVICE_PARAM_CACHE_NAME"
        "$DEVICE_PARAM_READONLY_NAME"
        "$DEVICE_PARAM_MEDIA_NAME"
        "$DEVICE_PARAM_BUS_NAME"
        "$DEVICE_PARAM_DISCARD_NAME"
        "$DEVICE_PARAM_AIO_NAME"
        "$DEVICE_PARAM_DETECTZEROS_NAME"
        "$DEVICE_PARAM_INTERFACE_NAME"
    )
    transfer_params_from_config_to_device "$index_config" "$index_device" drive_params_requested
}

qemu_drive_attach_device() {
    local index=$1
    local -n a_ref=$2

    local device_type
    device_type=$(get_device_type "$index")

    # Q35 espone il controller AHCI/SATA integrato come bus "ide.0"/"ide.1".
    # La forma legacy "-drive if=ide" non collega correttamente i supporti
    # su Q35: usare un backend if=none e un frontend ide-hd/ide-cd esplicito.
    if [[ "${VM_MACHINE_FEATURES:-}" == *"q35"* ]] &&
       [[ "$device_type" == "$DEVICE_TYPE_IDECD_NAME" || "$device_type" == "$DEVICE_TYPE_IDEHD_NAME" ]]; then
        local drive_id
        drive_id=$(get_device_id "$index")

        declare -A q35_drive_params_requested=(
            ["$DEVICE_PARAM_FILE_NAME"]="file"
            ["$DEVICE_PARAM_FORMAT_NAME"]="format"
            ["$DEVICE_PARAM_CACHE_NAME"]="cache"
            ["$DEVICE_PARAM_READONLY_NAME"]="readonly"
            ["$DEVICE_PARAM_DISCARD_NAME"]="discard"
            ["$DEVICE_PARAM_AIO_NAME"]="aio"
            ["$DEVICE_PARAM_DETECTZEROS_NAME"]="detect_zeroes"
        )
        local drive_params
        drive_params=$(get_qemu_params "$index" q35_drive_params_requested)
        drive_params+=",if=none,id=$drive_id"

        local frontend bus
        if [[ "$device_type" == "$DEVICE_TYPE_IDECD_NAME" ]]; then
            frontend="ide-cd"
            bus="ide.1"
        else
            frontend="ide-hd"
            bus="ide.0"
        fi
        local configured_bus
        configured_bus=$(get_device_param "$index" "$DEVICE_PARAM_BUS_NAME" true)
        [[ -n "$configured_bus" ]] && bus="$configured_bus"

        a_ref+=(
            "-drive" "$drive_params"
            "-device" "$frontend,bus=$bus,drive=$drive_id,id=$drive_id"
        )
        return
    fi

    declare -A drive_params_requested=(
        ["$DEVICE_PARAM_ID_NAME"]="id"
        ["$DEVICE_PARAM_FILE_NAME"]="file"
        ["$DEVICE_PARAM_FORMAT_NAME"]="format"
        ["$DEVICE_PARAM_CACHE_NAME"]="cache"
        ["$DEVICE_PARAM_READONLY_NAME"]="readonly"
        ["$DEVICE_PARAM_MEDIA_NAME"]="media"
        ["$DEVICE_PARAM_DISCARD_NAME"]="discard"
        ["$DEVICE_PARAM_AIO_NAME"]="aio"
        ["$DEVICE_PARAM_DETECTZEROS_NAME"]="detect_zeroes"
        ["$DEVICE_PARAM_INTERFACE_NAME"]="if"
    )
    local drive_params
    drive_params=$(get_qemu_params "$index" drive_params_requested)

    # Gestione speciale per il bus (rimuove numero porta) nel backend legacy.
    local bus
    bus=$(get_device_param "$index" "$DEVICE_PARAM_BUS_NAME" true)
    [[ -n "$bus" ]] && drive_params+=",bus=${bus%.*}"

    a_ref+=(
        "-drive"
        "$drive_params"
    )
}
