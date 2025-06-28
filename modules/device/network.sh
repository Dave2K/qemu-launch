# File: modules/device/network.sh

network_attach_device() {
    local index_config=$1
    local index_device=$2

    set_device_param "$index_device" "description" "scheda network"
}

qemu_network_attach_device() {
    local index=$1
    local -n a_ref=$2

    if [ "$VM_HAS_GUESTTOOLS" = "true" ]; then 
        a_ref+=(
            -netdev user,id=net0
            -device virtio-net-pci,netdev=net0,mac=52:54:00:12:34:56,mq=on,vectors=4
        )
    else
        a_ref+=(
            -netdev user,id=net0
            -device e1000,netdev=net0,mac=52:54:00:12:34:56
        )
    fi
}
