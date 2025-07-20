#!/bin/bash
set -e

# Costanti
VFIO_IDS="10de:1d10"
GRUB_FILE="/etc/default/grub"
MODPROBE_VFIO="/etc/modprobe.d/vfio.conf"
BLACKLIST_FILE="/etc/modprobe.d/blacklist-nvidia.conf"
MODULES_FILE="/etc/modules-load.d/vfio.conf"
REBOOT_NEEDED=0

echo "[*] Configurazione passthrough NVIDIA (VFIO)"

# 1. GRUB: IOMMU + vfio-pci.ids
if grep -q "vfio-pci.ids=${VFIO_IDS}" "$GRUB_FILE" && grep -q "intel_iommu=on" "$GRUB_FILE"; then
    echo "[=] GRUB già configurato."
else
    sudo sed -i "s/GRUB_CMDLINE_LINUX_DEFAULT=\"/&intel_iommu=on iommu=pt vfio-pci.ids=${VFIO_IDS} /" "$GRUB_FILE"
    echo "[+] GRUB aggiornato."
    REBOOT_NEEDED=1
fi

# 2. /etc/modprobe.d/vfio.conf
if [ -f "$MODPROBE_VFIO" ] && grep -q "options vfio-pci ids=${VFIO_IDS}" "$MODPROBE_VFIO"; then
    echo "[=] vfio.conf già presente."
else
    echo "options vfio-pci ids=${VFIO_IDS}" | sudo tee "$MODPROBE_VFIO" > /dev/null
    echo "[+] Creato $MODPROBE_VFIO"
    REBOOT_NEEDED=1
fi

# 3. /etc/modules-load.d/vfio.conf
if [ -f "$MODULES_FILE" ] && grep -q "vfio_pci" "$MODULES_FILE"; then
    echo "[=] Moduli vfio già configurati."
else
    cat <<EOF | sudo tee "$MODULES_FILE" > /dev/null
vfio
vfio_iommu_type1
vfio_pci
vfio_virqfd
EOF
    echo "[+] Moduli vfio aggiunti."
    REBOOT_NEEDED=1
fi

# 4. Blacklist NVIDIA e nouveau
if [ -f "$BLACKLIST_FILE" ]; then
    echo "[=] Blacklist NVIDIA già presente."
else
    cat <<EOF | sudo tee "$BLACKLIST_FILE" > /dev/null
blacklist nouveau
blacklist nvidia
blacklist nvidia_drm
blacklist nvidia_uvm
blacklist nvidia_modeset
EOF
    echo "[+] Creata blacklist NVIDIA."
    REBOOT_NEEDED=1
fi

# 5. Rigenera grub e initramfs solo se necessario
if [ "$REBOOT_NEEDED" -eq 1 ]; then
    echo "[*] Aggiorno initramfs e grub..."
    sudo update-initramfs -u
    sudo update-grub
    echo "[✓] Configurazione completata. È necessario riavviare per applicare le modifiche."
else
    echo "[✓] Tutto è già configurato. Nessun riavvio necessario."
fi
