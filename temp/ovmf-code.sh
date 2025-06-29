# #!/bin/bash
# # File: modules/device/ovmf-code.sh
# # Gestione firmware OVMF (codice)

# ovmfcode_attach_device() {
#     local index_config=$1
#     local index_device=$2
    
#     log_trace "  Configurazione OVMF-CODE per dispositivo #$index"
    
#     # Ottieni parametri
#     local format=$(modules/device/ovmf-vars.shget_config_param "$index_config" "$DEVICE_PARAM_DRIVE_FORMAT_NAME")
#     local file=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVE_FILE_NAME")

#     set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_FORMAT_NAME" "$format"
#     set_device_param "$index_device" "$DEVICE_PARAM_DRIVE_FILE_NAME" "$file"
# }

# qemu_ovmfcode_attach_device() {
#     local index=$1
#     local -n a_ref=$2
    
#     log_trace "  Configurazione QEMU OVMF-CODE per dispositivo #$index"
    
#     # Ottieni parametri
#     local format=$(get_device_param "$index" "$DEVICE_PARAM_DRIVE_FORMAT_NAME")
#     local file=$(get_device_param "$index" "$DEVICE_PARAM_DRIVE_FILE_NAME")
#     local id=$(get_device_param "$index" "$DEVICE_PARAM_ID_NAME")
    
#     a_ref+=(
#         "-drive"
#         "file=$file,if=pflash,format=$format,id=$id,readonly=on"
#     )
# }