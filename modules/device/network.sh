# File: modules/device/network.sh

generate_mac_address() {
    # Generate a random MAC address
    local mac=$(printf '52:54:00:%02x:%02x:%02x' $((RANDOM % 256)) $((RANDOM % 256)) $((RANDOM % 256)))
    echo "$mac"
}

network_attach_device() {
    local index_config=$1
    local index_device=$2

    local driver=$(get_config_param "$index_config" "$DEVICE_PARAM_DRIVER_NAME")
    local mac_address=$(get_config_param "$index_config" "$DEVICE_PARAM_MACADDRESS_NAME")
    local mq=$(get_config_param "$index_config" "$DEVICE_PARAM_MULTIQUEUE_NAME" true)
    local vectors=$(get_config_param "$index_config" "$DEVICE_PARAM_VECTORS_NAME" true )

    if [ "$mac_address" = "$DEVICE_VALUEPARAM_AUTO_NAME" ]; then
        mac_address=$(generate_mac_address)
    fi

    set_device_param "$index_device" "$DEVICE_PARAM_DRIVER_NAME" "$driver"
    set_device_param "$index_device" "$DEVICE_PARAM_MACADDRESS_NAME" "$mac_address"
    set_device_param "$index_device" "$DEVICE_PARAM_MULTIQUEUE_NAME" "$mq"
    set_device_param "$index_device" "$DEVICE_PARAM_VECTORS_NAME" "$vectors"
}

qemu_network_attach_device() {
    local index=$1
    local -n a_ref=$2
    local device_opts=""

    local id=$(get_device_id "$index")
    local driver=$(get_device_param "$index" "$DEVICE_PARAM_DRIVER_NAME")
    local mac_address=$(get_device_param "$index" "$DEVICE_PARAM_MACADDRESS_NAME" true)
    local mq=$(get_device_param "$index" "$DEVICE_PARAM_MULTIQUEUE_NAME" true)
    local vectors=$(get_device_param "$index" "$DEVICE_PARAM_VECTORS_NAME" true)

    [[ -n "$mac_address" ]] && device_opts+=",mac=$mac_address"
    [[ -n "$mq" ]] && device_opts+=",mq=$mq"
    [[ -n "$vectors" ]] && device_opts+=",vectors=$vectors"

    a_ref+=(
        -netdev user,id=$id
        -device $driver,netdev=$id$device_opts
    )
}
