#!/bin/bash
# vm_passthrough.sh - Avvia VM con GPU passthrough

LIB_DIR="$(dirname "$(realpath "$0")")"
source "${LIB_DIR}/passthrough_lib.sh" || {
    echo -e "\033[1;31mERRORE: Caricamento libreria fallito!\033[0m" >&2
    exit 1
}

# Configurazioni
VM_NAME="Windows"
ROM_FILE="/My_Disk/QEMU_WorkSpace/storage/roms/mx150.rom"
QEMU_BIN="qemu-system-x86_64"
LOG_FILE="/tmp/qemu-${VM_NAME}.log"
VNC_PORT=5900
SPICE_PORT=5902

# Funzione per avviare QEMU
start_vm() {
    if [[ -z "$GPU_VIDEO_ID" ]]; then
        echo -e "\033[1;31mERRORE: ID GPU non rilevato!\033[0m" >&2
        return 1
    fi
    
    # Estrai ID dinamici dalla GPU
    VENDOR_ID="${GPU_VIDEO_ID_FULL%%:*}"
    DEVICE_ID="${GPU_VIDEO_ID_FULL#*:}"
    
    local gpu_args=()
    [[ -f "$ROM_FILE" ]] && gpu_args+=("romfile=$ROM_FILE")
    
    local audio_args=()
    if [[ -n "$GPU_AUDIO_ID" ]]; then
        audio_args=("-device" "vfio-pci,host=$GPU_AUDIO_ID")
    fi
    
    # CPU optimization
    local cpu_opts="host"
    if [[ "$CPU_VENDOR" == "intel" ]]; then
        cpu_opts+=",+vmx"
    fi
    cpu_opts+=",+ssse3,+sse4.1,+sse4.2,+avx,+aes,+erms,+invtsc,+xsave,hv_vendor_id=vm_dsx,hv_relaxed,hv_spinlocks=0x1fff,hv_vapic,hv_time,hv_reset,hv_vpindex,hv_runtime,hv_synic,hv_stimer,hv_frequencies,hv_ipi"
    
    echo -e "\033[1;33m> Avvio VM $VM_NAME\033[0m"
    echo -e "\033[1;32m  Connessione SPICE: spice://localhost:$SPICE_PORT\033[0m"
    echo -e "\033[1;32m  Connessione VNC: localhost:$VNC_PORT\033[0m"
    echo -e "\033[1;32m  Log: $LOG_FILE\033[0m"
    echo -e "\033[1;33m  ID GPU: Vendor=$VENDOR_ID Device=$DEVICE_ID\033[0m"
    
    "$QEMU_BIN" \
        -name "$VM_NAME" \
        -machine type=q35,accel=kvm,usb=on,kernel_irqchip=on,vmport=off,smm=on \
        -cpu "$cpu_opts" \
        -smp cores=2,threads=2,sockets=1 \
        -m 6G \
        -rtc base=localtime,clock=host \
        -device virtio-balloon-pci \
        -global ICH9-LPC.disable_s3=1 \
        -global ICH9-LPC.disable_s4=1 \
        -k it \
        -vga none \
        -device vfio-pci,host=$GPU_VIDEO_ID,x-pci-vendor-id=0x$VENDOR_ID,x-pci-device-id=0x$DEVICE_ID,"${gpu_args[@]}" \
        "${audio_args[@]}" \
        -device ich9-intel-hda \
        -device hda-duplex \
        -drive file=/My_Disk/QEMU_WorkSpace/storage/ovmf/OVMF_CODE_4M.secboot.fd,if=pflash,format=raw,readonly=on \
        -drive file=/My_Disk/QEMU_WorkSpace/storage/windows/OVMF_VARS_4M.ms.fd,if=pflash,format=raw \
        -drive file=/My_Disk/QEMU_WorkSpace/storage/windows/windows.qcow2,if=none,id=disk0,format=qcow2,discard=unmap,aio=io_uring,cache=writeback \
        -device nvme,drive=disk0,serial=disk0 \
        -netdev user,id=net0 \
        -device virtio-net-pci,netdev=net0 \
        -device qemu-xhci \
        -device usb-kbd \
        -device usb-tablet \
        -spice port=$SPICE_PORT,disable-ticketing=on \
        -device virtio-serial-pci \
        -chardev spicevmc,id=vdagent,name=vdagent \
        -device virtserialport,chardev=vdagent,name=com.redhat.spice.0 \
        -monitor stdio \
        -serial file:${LOG_FILE} \
        -D ${LOG_FILE} \
        -vnc :$((VNC_PORT - 5900))
}

# Main
check_root || exit 1

# Verifica gruppo kvm
echo -e "\033[1;33m> Verifica gruppo kvm\033[0m"
if configure_kvm_group; then
    echo -e "\033[1;32m  Utente nel gruppo kvm\033[0m"
else
    echo -e "\033[1;31m  Utente aggiunto al gruppo kvm. Riavviare o effettuare il logout/login!\033[0m" >&2
    # Non blocchiamo, ma l'utente potrebbe avere problemi di permessi
fi

# Rileva hardware
if ! detect_hardware; then
    echo -e "\033[1;31mImpossibile avviare senza GPU compatibile!\033[0m" >&2
    exit 1
fi

# Verifica stato GPU
if ! check_gpu_state; then
    echo -e "\n\033[1;31mERRORE: GPU non pronta!"
    echo -e "Eseguire './setup_passthrough.sh' e riavviare il sistema!\033[0m" >&2
    exit 1
fi

# Avvia la VM
start_vm
