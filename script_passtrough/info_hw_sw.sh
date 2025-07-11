#!/bin/bash
# file: info_hw_sw.sh

# Script per raccogliere informazioni hardware e software utili per la configurazione del passthrough GPU

### 🧠 CPU e virtualizzazione
lscpu | grep -E 'Model name|Virtualization|Flags'
grep -E 'vmx|svm' /proc/cpuinfo | uniq
lsmod | grep kvm
kvm-ok 2>/dev/null || echo "kvm-ok non disponibile, installa cpu-checker"

### 💾 Memoria e HugePages
free -h
grep Huge /proc/meminfo

### 🧱 Dischi e SSD
lsblk -o NAME,SIZE,TYPE,MOUNTPOINT,MODEL
ls /sys/block/sd*/queue/rotational
sudo cat /sys/block/sd*/device/model

### 🧰 GPU e driver video
lspci -nn | grep -Ei 'vga|3d|display'
glxinfo | grep -i "renderer\|vendor"   # richiede mesa-utils
sudo dmesg | grep -iE 'drm|nouveau|amdgpu|nvidia' | tail -n 30

### 🔊 Audio e backend
pactl info | grep 'Server Name'
pactl list short sinks
aplay -l

### 🖥️ Sistema operativo
uname -a
cat /etc/os-release
hostnamectl

### 🐧 Kernel, moduli, iommu
sudo dmesg | grep -i -e iommu -e vfio | tail -n 50
lsmod | grep vfio
lspci -nnk | grep -A3 -i 'vga'

### 🧩 QEMU e versioni
qemu-system-x86_64 --version
virsh version 2>/dev/null || echo "libvirt non installato"
virt-what 2>/dev/null || echo "virt-what non disponibile"

### 🪪 Firmware
sudo dmidecode -t bios | grep -iE 'Vendor|Version|Release Date'
