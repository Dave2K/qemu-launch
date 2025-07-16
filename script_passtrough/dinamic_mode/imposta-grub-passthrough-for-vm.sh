#!/bin/bash
# file: imposta-grub-passthrough-for-vm.sh

echo -e "\033[1;34m===== IMPOSTAZIONE GRUB PER PASSTHROUGH (SENZA BLACKLIST) =====\033[0m"

# Controllo privilegi
if [[ $EUID -ne 0 ]]; then
    echo -e "\033[1;31mERRORE: Questo script deve essere eseguito come root!\033[0m" >&2
    exit 1
fi

GRUB_FILE="/etc/default/grub"
BACKUP_FILE="${GRUB_FILE}.bak-$(date +%Y%m%d%H%M%S)"
MODIFICATO=false

echo -e "\033[1;33m> Creo backup di GRUB in $BACKUP_FILE\033[0m"
cp -f "$GRUB_FILE" "$BACKUP_FILE" || {
    echo -e "\033[1;31mERRORE: Creazione backup fallita!\033[0m" >&2
    exit 1
}

echo -e "\033[1;33m> Analizzo parametri GRUB correnti...\033[0m"
CURRENT_CMDLINE=$(grep '^GRUB_CMDLINE_LINUX_DEFAULT=' "$GRUB_FILE" | cut -d= -f2- | tr -d '"')
echo -e "\033[1;36m  Parametri attuali: $CURRENT_CMDLINE\033[0m"

# Verifica parametri IOMMU
if [[ ! "$CURRENT_CMDLINE" =~ (^|[[:space:]])intel_iommu=on($|[[:space:]]) ]]; then
    echo -e "\033[1;32m> Aggiungo 'intel_iommu=on'\033[0m"
    CURRENT_CMDLINE="$CURRENT_CMDLINE intel_iommu=on"
    MODIFICATO=true
else
    echo -e "\033[1;32m> 'intel_iommu=on' già presente\033[0m"
fi

if [[ ! "$CURRENT_CMDLINE" =~ (^|[[:space:]])iommu=pt($|[[:space:]]) ]]; then
    echo -e "\033[1;32m> Aggiungo 'iommu=pt'\033[0m"
    CURRENT_CMDLINE="$CURRENT_CMDLINE iommu=pt"
    MODIFICATO=true
else
    echo -e "\033[1;32m> 'iommu=pt' già presente\033[0m"
fi

# Applica modifiche se necessarie
if $MODIFICATO; then
    echo -e "\033[1;33m> Aggiornamento configurazione GRUB...\033[0m"
    CURRENT_CMDLINE=$(echo "$CURRENT_CMDLINE" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/[[:space:]]\+/ /g')
    echo -e "\033[1;36m  Nuovi parametri: $CURRENT_CMDLINE\033[0m"
    
    sed -i "s|^GRUB_CMDLINE_LINUX_DEFAULT=.*|GRUB_CMDLINE_LINUX_DEFAULT=\"$CURRENT_CMDLINE\"|" "$GRUB_FILE" || {
        echo -e "\033[1;31mERRORE: Modifica file GRUB fallita! Ripristino backup...\033[0m" >&2
        cp -f "$BACKUP_FILE" "$GRUB_FILE"
        exit 1
    }
    
    echo -e "\033[1;33m> Esecuzione di update-grub...\033[0m"
    if ! update-grub; then
        echo -e "\033[1;31mERRORE: update-grub fallito! Ripristino backup...\033[0m" >&2
        cp -f "$BACKUP_FILE" "$GRUB_FILE"
        exit 1
    else
        echo -e "\033[1;32m  update-grub completato con successo\033[0m"
    fi
    
    echo -e "\n\033[1;32mCONFIGURAZIONE COMPLETATA! Riavvia il sistema per attivare l'IOMMU.\033[0m"
    echo -e "\033[1;33mDopo il riavvio, verifica con: dmesg | grep -i iommu\033[0m"
else
    echo -e "\n\033[1;32mNESSUN CAMBIAMENTO NECESSARIO. Parametri IOMMU già presenti.\033[0m"
fi
