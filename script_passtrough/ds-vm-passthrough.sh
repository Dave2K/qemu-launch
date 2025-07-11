#!/bin/bash
VM_NAME="Windows"
QEMU_BIN="/My_Disk/repos/qemu-10.0.2/build/qemu-system-x86_64"
GPU_PCI="0000:02:00.0"
VBIOS_ROM="/My_Disk/QEMU_WorkSpace/storage/roms/mx150.rom"

format_pci() {
    local pci=$1
    [[ -z "$pci" ]] && return
    echo "${pci:5:2}:${pci:8:2}.${pci:11:1}"
}

GPU_HOST=$(format_pci "$GPU_PCI")
GPU_ARGS=("-device" "vfio-pci,host=$GPU_HOST,multifunction=on,romfile=$VBIOS_ROM")

echo -e "\033[1;34m===== AVVIO VM $VM_NAME =====\033[0m"
"$QEMU_BIN" \
    -name "$VM_NAME" \
    -machine type=q35,accel=kvm,usb=on,kernel_irqchip=on,vmport=off,smm=on \
    -cpu host,kvm=off,hv_vendor_id=null,+ssse3,+sse4.1,+sse4.2,+avx,+aes,+erms,+invtsc,+xsave,hv_relaxed,hv_spinlocks=0x1fff,hv_vapic,hv_time,hv_reset,hv_vpindex,hv_runtime,hv_synic,hv_stimer,hv_frequencies,hv_ipi \
    -smp 6,threads=2,sockets=1 \
    -m 8G \
    -global ICH9-LPC.disable_s3=1 \
    -global ICH9-LPC.disable_s4=1 \
    -drive "file=/My_Disk/QEMU_WorkSpace/storage/ovmf/OVMF_CODE_4M.secboot.fd,if=pflash,format=raw,readonly=on,id=ovmf-code" \
    -drive "file=/My_Disk/QEMU_WorkSpace/storage/windows/OVMF_VARS_4M.ms.fd,if=pflash,format=raw,id=ovmf-vars" \
    "${GPU_ARGS[@]}" \
    -vga none \
    -device qemu-xhci,id=xhci \
    -device usb-kbd \
    -device usb-tablet \
    -device nvme,serial=QM00001,max_ioqpairs=16 \
    -drive "file=/My_Disk/QEMU_WorkSpace/storage/windows/windows.qcow2,if=none,id=nvme1" \
    -device nvme-ns,drive=nvme1,bus=nvme.0 \
    -netdev user,id=net0 \
    -device virtio-net-pci,netdev=net0,mac=52:54:00:11:22:33 \
    -spice port=5900,addr=0.0.0.0,disable-ticketing=on \
    -device virtio-serial-pci \
    -chardev spicevmc,id=vdagent,name=vdagent \
    -device virtserialport,chardev=vdagent,name=com.redhat.spice.0 \
    -boot menu=on \
    -nodefaults