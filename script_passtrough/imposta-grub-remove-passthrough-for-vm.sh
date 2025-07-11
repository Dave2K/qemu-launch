#!/bin/bash
# file: imposta-grub-remove-passthrough-for-vm.sh
echo -e "\033[1;34m===== RIPRISTINO CONFIGURAZIONE GRUB ORIGINALE =====\033[0m"

if ! sudo -v; then
    echo -e "\033[1;31mERRORE: Esegui lo script con sudo!\033[0m" >&2
    exit 1
fi

GRUB_FILE="/etc/default/grub"

echo -e "\033[1;33m> Ripristino parametri GRUB...\033[0m"
CURRENT_CMDLINE=$(grep '^GRUB_CMDLINE_LINUX_DEFAULT=' "$GRUB_FILE" | cut -d= -f2- | tr -d '"'"'")
NEW_CMDLINE=$(echo "$CURRENT_CMDLINE" | sed -e 's/\bintel_iommu=on\b//g' -e 's/\biommu=pt\b//g' -e 's/[[:space:]]\+/ /g' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
sudo sed -i "s|^GRUB_CMDLINE_LINUX_DEFAULT=.*|GRUB_CMDLINE_LINUX_DEFAULT=\"$NEW_CMDLINE\"|" "$GRUB_FILE"
sudo update-grub

echo -e "\n\033[1;32mConfigurazione GRUB ripristinata! Riavvia il sistema per disattivare l'IOMMU.\033[0m"
