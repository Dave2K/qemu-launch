#!/bin/bash
# file: imposta-normale.sh
echo -e "\033[1;34m===== RIPRISTINO CONFIGURAZIONE NORMALE =====\033[0m"

# 1. Verifica sudoers
if ! sudo -v; then
    echo -e "\033[1;31mERRORE: Esegui lo script con sudo!\033[0m" >&2
    exit 1
fi

GRUB_FILE="/etc/default/grub"
HOOK_PATH="/etc/initramfs-tools/scripts/init-bottom/zz-nvidia-removal"

# 2. Ripristino GRUB (gestione spazi)
echo -e "\033[1;33m> Ripristino parametri GRUB...\033[0m"
CURRENT_CMDLINE=$(grep '^GRUB_CMDLINE_LINUX_DEFAULT=' "$GRUB_FILE" | cut -d= -f2- | tr -d '"'"'")
NEW_CMDLINE=$(echo "$CURRENT_CMDLINE" | sed -e 's/\bintel_iommu=on\b//g' -e 's/\biommu=pt\b//g' -e 's/[[:space:]]\+/ /g' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
sudo sed -i "s|^GRUB_CMDLINE_LINUX_DEFAULT=.*|GRUB_CMDLINE_LINUX_DEFAULT=\"$NEW_CMDLINE\"|" "$GRUB_FILE"
sudo update-grub

# 3. Rimozione configurazioni
echo -e "\033[1;33m> Rimozione configurazioni passthrough...\033[0m"
sudo rm -fv /etc/modprobe.d/vfio.conf
sudo rm -fv /etc/modprobe.d/blacklist-nvidia.conf
sudo rm -fv /etc/modules-load.d/vfio.conf
sudo rm -fv "$HOOK_PATH"

# 4. Ricostruzione initramfs
echo -e "\033[1;33m> Ricostruzione initramfs...\033[0m"
sudo update-initramfs -u

# 5. Controllo finale
echo -e "\n\033[1;34m===== VERIFICA RIPRISTINO =====\033[0m"
echo -e "Parametri GRUB: \033[1;36m$(grep GRUB_CMDLINE_LINUX_DEFAULT $GRUB_FILE)\033[0m"
echo -e "File rimossi:"
ls -l /etc/modprobe.d/{vfio,blacklist-nvidia}.conf 2>/dev/null || echo "Nessun file trovato"
ls -l "$HOOK_PATH" 2>/dev/null || echo "Hook non trovato"

echo -e "\n\033[1;32mRipristino completato! Riavvia il sistema.\033[0m"
