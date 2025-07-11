#!/bin/bash
# file: vm-passthrough.sh

# ===== CONFIGURAZIONE =====
VM_NAME="Windows"
QEMU_BIN="/My_Disk/repos/qemu-10.0.2/build/qemu-system-x86_64"
GPU_PCI="0000:02:00.0"          # Slot PCI GPU principale
GPU_AUDIO_PCI="" # "0000:02:00.1"    # Slot PCI audio GPU (lasciare vuoto se non esiste)
VBIOS_ROM="/My_Disk/QEMU_WorkSpace/storage/roms/vbios_nvidia.rom"
# ==========================

# Funzione per convertire formato PCI (0000:02:00.0 -> 02:00.0)
format_pci() {
    local pci=$1
    [[ -z "$pci" ]] && return
    echo "${pci:5:2}:${pci:8:2}.${pci:11:1}"
}

# Costruzione parametri GPU
GPU_ARGS=()
if [[ -d "/sys/bus/pci/devices/$GPU_PCI" ]]; then
    GPU_HOST=$(format_pci "$GPU_PCI")

    # Scegli una delle due opzioni:
    # 1. Disabilita ROM (semplice)
    GPU_ARGS+=("-device" "vfio-pci,host=$GPU_HOST,multifunction=on,rombar=0")
    
    # 2. Usa ROM dump (consigliato)
    # GPU_ARGS+=("-device" "vfio-pci,host=$GPU_HOST,multifunction=on,romfile=$VBIOS_ROM")
    
    # Aggiungi audio GPU se esiste
    if [[ -n "$GPU_AUDIO_PCI" ]] && [[ -d "/sys/bus/pci/devices/$GPU_AUDIO_PCI" ]]; then
        AUDIO_HOST=$(format_pci "$GPU_AUDIO_PCI")
        GPU_ARGS+=("-device" "vfio-pci,host=$AUDIO_HOST")
    fi
else
    echo -e "\033[1;31mERRORE: Dispositivo GPU $GPU_PCI non trovato!\033[0m"
    exit 1
fi

# Avvio VM
echo -e "\033[1;34m===== AVVIO VM $VM_NAME CON PASSTHROUGH GPU =====\033[0m"
echo -e "\033[1;32mDispositivi passati:"
echo -e "  GPU: $GPU_HOST"
[[ -n "$AUDIO_HOST" ]] && echo -e "  Audio GPU: $AUDIO_HOST\033[0m"
echo -e "  xfreerdp /v:vm-windows /u:davide /p:1 /dynamic-resolution"

"$QEMU_BIN" \
    -name "$VM_NAME" \
    -machine type=q35,accel=kvm,usb=on,kernel_irqchip=on,vmport=off,smm=on \
    -cpu host,kvm=off,+ssse3,+sse4.1,+sse4.2,+avx,+aes,+erms,+invtsc,+xsave,hv_vendor_id=vm_dsx,hv_relaxed,hv_spinlocks=0x1fff,hv_vapic,hv_time,hv_reset,hv_vpindex,hv_runtime,hv_synic,hv_stimer,hv_frequencies,hv_ipi \
    -smp 6,threads=2,sockets=1 \
    -m 8G \
    -rtc base=localtime,clock=host \
    -pidfile "/tmp/${VM_NAME}_qemu.pid" \
    -device virtio-balloon-pci,id=balloon0 \
    -global ICH9-LPC.disable_s3=1 \
    -global ICH9-LPC.disable_s4=1 \
    -k it \
    -spice port=5902,disable-ticketing=on,addr=0.0.0.0,agent-mouse=on \
    -qmp "unix:/tmp/${VM_NAME}_qemu_qmp.socket,server,nowait" \
    -monitor "unix:/tmp/${VM_NAME}_qemu_monitor.socket,server,nowait" \
    -drive "file=/My_Disk/QEMU_WorkSpace/storage/ovmf/OVMF_CODE_4M.secboot.fd,id=ovmf-code_1,format=raw,readonly=on,if=pflash" \
    -drive "file=/My_Disk/QEMU_WorkSpace/storage/windows/OVMF_VARS_4M.ms.fd,id=ovmf-vars_1,format=raw,if=pflash" \
    -device qemu-xhci,id=ctrl_qemu-xhci_1 \
    -device usb-kbd \
    -device usb-tablet \
    -device nvme,id=ctrl_nvme_default_io_uring_16,serial=QMU17519218501522QM0HEWX,max_ioqpairs=16 \
    -drive "discard=unmap,file=/My_Disk/QEMU_WorkSpace/storage/windows/windows.qcow2,id=nvme_1,format=qcow2,if=none,aio=io_uring,cache=writeback" \
    -device nvme-ns,drive=nvme_1,nsid=1,bus=ctrl_nvme_default_io_uring_16 \
    -drive "discard=unmap,file=/My_Disk/QEMU_WorkSpace/storage/app_windows.qcow2,id=nvme_2,format=qcow2,if=none,aio=io_uring,cache=writeback" \
    -device nvme-ns,drive=nvme_2,nsid=2,bus=ctrl_nvme_default_io_uring_16 \
    -netdev user,id=network_1 \
    -vga qxl \
    "${GPU_ARGS[@]}" \
    -device virtio-serial-pci \
    -chardev spicevmc,id=spicechannel0,name=vdagent \
    -device virtserialport,chardev=spicechannel0,name=com.redhat.spice.0 \
    -boot menu=on \
    -nodefaults \
    -device usb-host,vendorid=0x8087,productid=0x0a2b \
    -drive file=/My_Disk/ISO_Files/W11Pdavide.iso,media=cdrom \
    -device virtio-net-pci,netdev=network_1,mac=52:54:00:69:3b:87,mq=on,vectors=4 \

