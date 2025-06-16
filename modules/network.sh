# File: modules/network.sh

build_qemu_network_args() {
    local -n args_ref=$1
    args_ref=(
        # con virtio
        # -netdev user,id=net0
        # -device virtio-net-pci,netdev=net0,mac=52:54:00:12:34:56,mq=on,vectors=4



        # senza virtio
        -netdev user,id=net0
        -device e1000,netdev=net0,mac=52:54:00:12:34:56


    )
}
