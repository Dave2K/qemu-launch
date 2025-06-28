# File: modules/device/network.sh

generate_mac_address() {
    # Generate a random MAC address
    local mac=$(printf '52:54:00:%02x:%02x:%02x' $((RANDOM % 256)) $((RANDOM % 256)) $((RANDOM % 256)))
    echo "$mac"
}

network_attach_device() {
    local index_config=$1
    local index_device=$2

    local mac_address=$(get_config_param "$index_config" "$DEVICE_PARAM_MACADDRESS_NAME")
    local mq=$(get_config_param "$index_config" "$DEVICE_PARAM_MULTIQUEUE_NAME")
    local vectors=$(get_config_param "$index_config" "$DEVICE_PARAM_VECTORS_NAME")

    set_device_param "$index_device" "$DEVICE_PARAM_MACADDRESS_NAME" "$mac_address"
    set_device_param "$index_device" "$DEVICE_PARAM_MULTIQUEUE_NAME" "$mq"
    set_device_param "$index_device" "$DEVICE_PARAM_VECTORS_NAME" "$vectors"
}

qemu_network_attach_device() {
    local index=$1
    local -n a_ref=$2

    local id=$(get_device_id "$index")
    a_ref+=(
        -netdev user,id=$id
    )

    local mac_address
    if [ "$(get_device_param "$index" "$DEVICE_PARAM_MACADDRESS_NAME")" = "$DEVICE_VALUEPARAM_AUTO_NAME" ]; then
        mac_address=$(generate_mac_address)
    else
        mac_address=$(get_device_param "$index" "$DEVICE_PARAM_MACADDRESS_NAME")
    fi

    local mq=$(get_device_param "$index" "$DEVICE_PARAM_MULTIQUEUE_NAME")
    local vectors=$(get_device_param "$index" "$DEVICE_PARAM_VECTORS_NAME")

    if [ "$VM_HAS_GUESTTOOLS" = "true" ]; then 
        a_ref+=(
            -device virtio-net-pci,netdev=$id,mac=$mac_address,mq=$mq,vectors=$vectors
        )
    else
        a_ref+=(
            -device e1000,netdev=$id,mac=$mac_address
        )
    fi
}
