#!/bin/bash
set -e

GRUB_FILE="/etc/default/grub"
MODPROBE_VFIO="/etc/modprobe.d/vfio.conf"
BLACKLIST_FILE="/etc/modprobe.d/blacklist-nvidia.conf"
MODULES_FILE="/etc/modules-load.d/vfio.conf"
REBOOT_NEEDED=0

echo "[*] Ripristino configurazione normale..."

# 1. Rimuovi da GRUB
if grep -q "vfio-pci.ids=" "$GRUB_FILE" || grep -q "intel_iommu=on" "$GRUB_FILE"; then
    sudo sed -i 's/\s*intel_iommu=on//g; s/\s*iommu=pt//g; s/\s*vfio-pci.ids=[^" ]*//g' "$GRUB_FILE"
    echo "[+] Parametri GRUB ripuliti."
    REBOOT_NEEDED=1
else
    echo "[=] GRUB già pulito."
fi

# 2. Rimuovi configurazioni vfio
if [ -f "$MODPROBE_VFIO" ]; then
    sudo rm -f "$MODPROBE_VFIO"
    echo "[+] Rimosso $MODPROBE_VFIO"
    REBOOT_NEEDED=1
else
    echo "[=] Nessun vfio.conf da rimuovere."
fi

if [ -f "$MODULES_FILE" ]; then
    sudo rm -f "$MODULES_FILE"
    echo "[+] Rimosso $MODULES_FILE"
    REBOOT_NEEDED=1
else
    echo "[=] Nessun file moduli vfio da rimuovere."
fi

# 3. Rimuovi blacklist
if [ -f "$BLACKLIST_FILE" ]; then
    sudo rm -f "$BLACKLIST_FILE"
    echo "[+] Rimosso blacklist NVIDIA."
    REBOOT_NEEDED=1
else
    echo "[=] Nessun file di blacklist trovato."
fi

# 4. Rigenera grub/initramfs se necessario
if [ "$REBOOT_NEEDED" -eq 1 ]; then
    echo "[*] Aggiorno initramfs e grub..."
    sudo update-initramfs -u
    sudo update-grub
    echo "[✓] Ripristino completato. Riavvia il sistema per tornare alla configurazione normale."
else
    echo "[✓] Tutto era già ripristinato. Nessun riavvio necessario."
fi
