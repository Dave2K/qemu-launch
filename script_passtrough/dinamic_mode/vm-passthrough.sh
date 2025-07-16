#!/bin/bash
# file: vm-passthrough.sh

# ===== CONFIGURAZIONE =====
VM_NAME="Windows"
QEMU_BIN="/My_Disk/repos/qemu-10.0.2/build/qemu-system-x86_64"
GPU_PCI="0000:02:00.0"
VBIOS_ROM="/My_Disk/QEMU_WorkSpace/storage/roms/vbios_nvidia.rom"
USE_VBIOS=1  # 1 = usa ROM, 0 = disabilita ROM
AUDIO_TYPE="none"  # "none", "hda", "ac97", "ich9"
# ==========================

# Funzioni di supporto
format_pci() {
    local pci=$1
    [[ -z "$pci" ]] && { echo ""; return; }
    echo "${pci:5:2}:${pci:8:2}.${pci:11:1}"
}

# Controllo preliminare
echo -e "\033[1;34m===== PREPARAZIONE AVVIO VM $VM_NAME =====\033[0m"

if [[ $EUID -eq 0 ]]; then
    echo -e "\033[1;31mATTENZIONE: Non eseguire QEMU come root!\033[0m" >&2
    exit 1
fi

if [[ ! -x "$QEMU_BIN" ]]; then
    echo -e "\033[1;31mERRORE: QEMU non trovato o non eseguibile: $QEMU_BIN\033[0m" >&2
    exit 1
fi

# Verifica stato GPU
echo -e "\033[1;33m> Verifica stato GPU per passthrough...\033[0m"
if ! lspci -nnk -s $GPU_PCI | grep -q "vfio-pci"; then
    echo -e "\033[1;31mERRORE: GPU non pronta per passthrough!"
    echo -e "Eseguire prima: sudo ./enable-gpu-passthrough-for-vm.sh\033[0m" >&2
    exit 1
fi
echo -e "\033[1;32m  GPU pronta per passthrough\033[0m"

# Costruzione parametri GPU
GPU_HOST=$(format_pci "$GPU_PCI")
if [[ $USE_VBIOS -eq 1 && -f "$VBIOS_ROM" ]]; then
    echo -e "\033[1;33m> Utilizzo VBIOS ROM: $VBIOS_ROM\033[0m"
    GPU_ARGS=("-device" "vfio-pci,host=$GPU_HOST,multifunction=on,romfile=$VBIOS_ROM")
elif [[ $USE_VBIOS -eq 1 && ! -f "$VBIOS_ROM" ]]; then
    echo -e "\033[1;33m> VBIOS non trovato, disabilito ROM\033[0m"
    GPU_ARGS=("-device" "vfio-pci,host=$GPU_HOST,multifunction=on,rombar=0")
else
    echo -e "\033[1;33m> Disabilitato VBIOS ROM\033[0m"
    GPU_ARGS=("-device" "vfio-pci,host=$GPU_HOST,multifunction=on,rombar=0")
fi

# Configurazione audio
case $AUDIO_TYPE in
    "hda")
        AUDIO_ARGS=("-device" "hda-output")
        echo -e "\033[1;33m> Configurazione audio: HDA\033[0m"
        ;;
    "ac97")
        AUDIO_ARGS=("-device" "AC97")
        echo -e "\033[1;33m> Configurazione audio: AC97\033[0m"
        ;;
    "ich9")
        AUDIO_ARGS=("-device" "ich9-intel-hda")
        echo -e "\033[1;33m> Configurazione audio: ICH9\033[0m"
        ;;
    *)
        AUDIO_ARGS=()
        echo -e "\033[1;33m> Audio disabilitato\033[0m"
        ;;
esac

# Avvio VM
echo -e "\033[1;34m===== AVVIO VM $VM_NAME CON PASSTHROUGH GPU =====\033[0m"
echo -e "\033[1;32mConfigurazione:"
echo -e "  GPU: $GPU_HOST"
echo -e "  VBIOS: $([ $USE_VBIOS -eq 1 ] && echo "Abilitato" || echo "Disabilitato")"
echo -e "  Audio: ${AUDIO_TYPE^^}"
echo -e "  Comando RDP: xfreerdp /v:vm-windows /u:davide /p:1 /dynamic-resolution"
echo -e "\033[0m"

# Esecuzione QEMU con gestione CTRL+C
cleanup() {
    echo -e "\n\033[1;33m> Arresto VM e ripristino GPU...\033[0m"
    kill -TERM "$QEMU_PID"
    wait "$QEMU_PID"
    sudo ./disable-gpu-passthrough-for-vm.sh
}

trap cleanup SIGINT

echo -e "\033[1;33m> Avvio QEMU in background...\033[0m"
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
    -vga none \
    "${GPU_ARGS[@]}" \
    "${AUDIO_ARGS[@]}" \
    -device virtio-serial-pci \
    -chardev spicevmc,id=spicechannel0,name=vdagent \
    -device virtserialport,chardev=spicechannel0,name=com.redhat.spice.0 \
    -boot menu=on \
    -nodefaults \
    -device usb-host,vendorid=0x8087,productid=0x0a2b \
    -drive file=/My_Disk/ISO_Files/W11Pdavide.iso,media=cdrom \
    -device virtio-net-pci,netdev=network_1,mac=52:54:00:69:3b:87,mq=on,vectors=4 &

QEMU_PID=$!
echo -e "\033[1;32m  QEMU avviato con PID: $QEMU_PID\033[0m"
wait "$QEMU_PID"
