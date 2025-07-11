#!/bin/bash
# file: start-vm.sh

# AVVIO VM CON PASSTHROUGH GPU (VERSIONE CORRETTA)
echo -e "\033[1;34m===== AVVIO VM WINDOWS =====\033[0m"

# 1. Abilita passthrough GPU
echo -e "\033[1;33mAbilitazione passthrough GPU...\033[0m"
sudo ./enable-gpu-passthrough.sh

# 2. Avvia VM con parametri corretti
echo -e "\033[1;33mAvvio VM Windows...\033[0m"
/My_Disk/repos/qemu-10.0.2/build/qemu-system-x86_64 \
  -name Windows \
  -machine type=q35,accel=kvm,usb=on,kernel_irqchip=on,vmport=off,smm=on \
  -cpu host,hv_vendor_id=vm_dsx,hv_relaxed,hv_spinlocks=0x1fff,hv_vapic,hv_time,hv_reset,hv_vpindex,hv_runtime,hv_synic,hv_stimer,hv_frequencies,hv_ipi \
  -smp 6,threads=2,sockets=1 \
  -m 8G \
  -rtc base=localtime,clock=host \
  -pidfile /tmp/Windows_qemu.pid \
  -global ICH9-LPC.disable_s3=1 \
  -global ICH9-LPC.disable_s4=1 \
  -k it \
  -spice port=5902,disable-ticketing=on,addr=0.0.0.0,agent-mouse=on \
  -qmp unix:/tmp/Windows_qemu_qmp.socket,server,nowait \
  -monitor unix:/tmp/Windows_qemu_monitor.socket,server,nowait \
  -drive file=/My_Disk/QEMU_WorkSpace/storage/ovmf/OVMF_CODE_4M.secboot.fd,id=ovmf-code_1,format=raw,readonly=on,if=pflash \
  -drive file=/My_Disk/QEMU_WorkSpace/storage/windows/OVMF_VARS_4M.ms.fd,id=ovmf-vars_1,format=raw,if=pflash \
  -device qemu-xhci,id=ctrl_qemu-xhci_1 \
  -device usb-kbd \
  -device usb-tablet \
  -device nvme,id=ctrl_nvme_default_io_uring_16,serial=QMU17519218501522QM0HEWX,max_ioqpairs=16 \
  -drive discard=unmap,file=/My_Disk/QEMU_WorkSpace/storage/windows/windows.qcow2,id=nvme_1,format=qcow2,if=none,aio=io_uring,cache=writeback \
  -device nvme-ns,drive=nvme_1,nsid=1,bus=ctrl_nvme_default_io_uring_16 \
  -drive discard=unmap,file=/My_Disk/QEMU_WorkSpace/storage/app_windows.qcow2,id=nvme_2,format=qcow2,if=none,aio=io_uring,cache=writeback \
  -device nvme-ns,drive=nvme_2,nsid=2,bus=ctrl_nvme_default_io_uring_16 \
  -netdev user,id=network_1 \
  -device virtio-net-pci,netdev=network_1,mac=52:54:00:69:3b:87,mq=on,vectors=4 \
  -device usb-host,hostbus=1,hostaddr=2 \
  -device vfio-pci,host=02:00.0,multifunction=on,rombar=0 \
  -display none \
  -vga none \
  -nographic \
  -device virtio-serial-pci \
  -chardev spicevmc,id=spicechannel0,name=vdagent \
  -device virtserialport,chardev=spicechannel0,name=com.redhat.spice.0 \
  -boot menu=on \
  -nodefaults

# 3. Ripristino post-VM
echo -e "\033[1;33mRipristino sistema...\033[0m"
sudo ./disable-gpu-passthrough.sh
echo -e "\033[1;32mVM chiusa. Il sistema è stato ripristinato.\033[0m"
