#!/bin/bash
# VERIFICA CONFIGURAZIONE PASSTHROUGH

echo -e "\033[1;34m===== VERIFICA STATO PASSTHROUGH =====\033[0m"

# 1. Controllo parametri kernel
echo -n "IOMMU abilitato: "
if grep -q "intel_iommu=on" /proc/cmdline; then echo -e "\033[1;32mSI\033[0m"; else echo -e "\033[1;31mNO\033[0m"; fi

# 2. Controllo driver GPU
echo -n "Driver GPU NVIDIA: "
lspci -nnk -s 02:00.0 | grep "Kernel driver in use" | grep -q "vfio-pci" && echo -e "\033[1;32mVFIO-PCI\033[0m" || echo -e "\033[1;31mNVIDIA\033[0m"

# 3. Controllo moduli caricati
echo "Moduli caricati:"
lsmod | grep -E "vfio|nvidia|kvm" | awk '{printf "  • %-20s %s\n", $1, $2}'

# 4. Verifica gruppi IOMMU
echo -e "\nGruppo IOMMU GPU:"
sudo sh -c 'for d in /sys/kernel/iommu_groups/*/devices/*; do n=${d#*/iommu_groups/*}; n=${n%%/*}; lspci -nns "${d##*/}" | grep -q "02:00.0" && echo "  Gruppo $n: $(lspci -nns ${d##*/})"; done'

# 5. Stato blacklist
echo -e "\nDriver bloccati:"
grep "blacklist" /etc/modprobe.d/blacklist-nvidia.conf
