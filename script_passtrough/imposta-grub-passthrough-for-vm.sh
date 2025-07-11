#!/bin/bash
# file: imposta-grub-passthrough-for-vm.sh
echo -e "\033[1;34m===== IMPOSTAZIONE GRUB PER PASSTHROUGH (SENZA BLACKLIST) =====\033[0m"

if ! sudo -v; then
    echo -e "\033[1;31mERRORE: Esegui lo script con sudo!\033[0m" >&2
    exit 1
fi

GRUB_FILE="/etc/default/grub"

echo -e "\033[1;33m> Configurazione parametri GRUB...\033[0m"
CURRENT_CMDLINE=$(grep '^GRUB_CMDLINE_LINUX_DEFAULT=' "$GRUB_FILE" | cut -d= -f2- | tr -d '"'"'")

# Aggiunge parametri mancanti
if [[ ! "$CURRENT_CMDLINE" =~ (^|[[:space:]])intel_iommu=on($|[[:space:]]) ]]; then
    CURRENT_CMDLINE="$CURRENT_CMDLINE intel_iommu=on"
fi
if [[ ! "$CURRENT_CMDLINE" =~ (^|[[:space:]])iommu=pt($|[[:space:]]) ]]; then
    CURRENT_CMDLINE="$CURRENT_CMDLINE iommu=pt"
fi

# Formattazione corretta
CURRENT_CMDLINE=$(echo "$CURRENT_CMDLINE" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/[[:space:]]\+/ /g')
sudo sed -i "s|^GRUB_CMDLINE_LINUX_DEFAULT=.*|GRUB_CMDLINE_LINUX_DEFAULT=\"$CURRENT_CMDLINE\"|" "$GRUB_FILE"
sudo update-grub

echo -e "\n\033[1;32mConfigurazione GRUB completata! Riavvia il sistema per attivare l'IOMMU.\033[0m"
