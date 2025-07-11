#!/bin/bash
# file: controlla-normale.sh

echo -e "\033[1;34m===== CONTROLLO CONFIGURAZIONE NORMALE =====\033[0m"

# 1. Verifica parametri GRUB
GRUB_CMDLINE=$(grep '^GRUB_CMDLINE_LINUX_DEFAULT=' /etc/default/grub | cut -d'"' -f2)
if [[ "$GRUB_CMDLINE" == *"intel_iommu=on"* || "$GRUB_CMDLINE" == *"iommu=pt"* ]]; then
    echo -e "\033[1;31m[FAIL]\033[0m Parametri IOMMU ancora presenti in GRUB:"
    echo "    $GRUB_CMDLINE"
else
    echo -e "\033[1;32m[OK]\033[0m Parametri IOMMU assenti da GRUB"
fi

# 2. Verifica moduli NVIDIA caricati
NVIDIA_MODULES=$(lsmod | grep -E 'nvidia|nouveau')
if [ -n "$NVIDIA_MODULES" ]; then
    echo -e "\033[1;32m[OK]\033[0m Moduli NVIDIA caricati:"
    echo "$NVIDIA_MODULES"
else
    echo -e "\033[1;31m[FAIL]\033[0m Nessun modulo NVIDIA attivo"
fi

# 3. Verifica processo che usa /dev/nvidia*
echo -e "\033[1;33mVerifica processi attivi su /dev/nvidia*\033[0m"
lsof /dev/nvidia* 2>/dev/null | grep -v "COMMAND" || echo -e "\033[1;31m[INFO]\033[0m Nessun processo trovato"

# 4. Verifica presenza file vfio
VFIO_FILES=0
for f in /etc/modprobe.d/vfio.conf /etc/modules-load.d/vfio.conf; do
    if [ -f "$f" ]; then
        echo -e "\033[1;31m[FAIL]\033[0m Trovato file residuo: $f"
        VFIO_FILES=1
    fi
done
[ $VFIO_FILES -eq 0 ] && echo -e "\033[1;32m[OK]\033[0m Nessun file vfio presente"

# 5. Verifica blacklist NVIDIA
BLACKLIST_FILES=0
for f in /etc/modprobe.d/blacklist-nvidia.conf /etc/modprobe.d/nvidia-graphics-drivers-kms.conf /usr/lib/modprobe.d/nvidia-kms.conf; do
    if [ -f "$f" ]; then
        echo -e "\033[1;31m[FAIL]\033[0m File di blacklist ancora presente: $f"
        BLACKLIST_FILES=1
    fi
done
[ $BLACKLIST_FILES -eq 0 ] && echo -e "\033[1;32m[OK]\033[0m Nessuna blacklist NVIDIA presente"

# 6. Verifica servizio persistenced
if systemctl is-active --quiet nvidia-persistenced.service; then
    echo -e "\033[1;32m[OK]\033[0m Servizio NVIDIA persistenced attivo"
else
    echo -e "\033[1;31m[FAIL]\033[0m Servizio NVIDIA persistenced non attivo"
fi

# 7. Verifica initramfs contiene moduli nvidia
echo -e "\033[1;33mControllo moduli nvidia in initramfs...\033[0m"
sudo lsinitramfs /boot/initrd.img-$(uname -r) | grep -i nvidia || echo -e "\033[1;32m[OK]\033[0m Nessun modulo NVIDIA trovato nell’initramfs"

echo -e "\n\033[1;34m===== CONTROLLO COMPLETATO =====\033[0m"
