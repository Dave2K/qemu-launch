#!/bin/bash
# file: controlla-passthrough.sh

# VERIFICA CONFIGURAZIONE PASSTHROUGH
echo -e "\033[1;34m===== VERIFICA STATO PASSTHROUGH =====\033[0m"

# Controllo dello stato
tutto_ok=true

# 1. Verifica IOMMU
echo -n "IOMMU abilitato: "
if grep -q "intel_iommu=on" /proc/cmdline; then 
    echo -e "\033[1;32mSI\033[0m"
else
    echo -e "\033[1;31mNO - Riavvia dopo imposta-passthrough.sh\033[0m"
    tutto_ok=false
fi

# 2. Verifica driver GPU
echo -n "Driver GPU NVIDIA: "
if lspci -nnk -s 02:00.0 | grep -q "vfio-pci"; then
    echo -e "\033[1;32mVFIO-PCI\033[0m"
else
    echo -e "\033[1;31mNON CONFIGURATO\033[0m"
    tutto_ok=false
fi

# 3. Verifica gruppi IOMMU
echo -e "\nGruppo IOMMU GPU:"
gruppo_isolato=true
sudo sh -c 'for d in /sys/kernel/iommu_groups/*/devices/*; do 
    n=${d#*/iommu_groups/*}; n=${n%%/*}; 
    if lspci -nns "${d##*/}" | grep -q "02:00.0"; then
        echo "  Gruppo $n: $(lspci -nns ${d##*/})"
        # Conta dispositivi nel gruppo
        count=$(ls "$(dirname "$d")" | wc -l)
        if [ "$count" -gt 1 ]; then
            echo "    \033[1;33mATTENZIONE: Gruppo contiene $count dispositivi (potrebbe non essere isolato)\033[0m"
            exit 1
        fi
    fi
done' || gruppo_isolato=false

# 4. Verifica blacklist
echo -e "\nDriver bloccati:"
if [ -f /etc/modprobe.d/blacklist-nvidia.conf ]; then
    grep "blacklist" /etc/modprobe.d/blacklist-nvidia.conf || {
        echo -e "\033[1;31mNessuna blacklist trovata!\033[0m"
        tutto_ok=false
    }
else
    echo -e "\033[1;31mFile blacklist non esistente!\033[0m"
    tutto_ok=false
fi

# 5. Verifica moduli
echo -e "\nModuli caricati:"
moduli_caricati=true
lsmod | grep -E "vfio|kvm|nvidia" --color=always || {
    echo -e "\033[1;31mModuli critici non caricati!\033[0m"
    moduli_caricati=false
    tutto_ok=false
}

# 6. Verifica finale
echo -e "\n\033[1;34m===== VERIFICA FINALE =====\033[0m"
if $tutto_ok && $gruppo_isolato && $moduli_caricati; then
    echo -e "\033[1;42m CONFIGURAZIONE COMPLETAMENTE VALIDA! \033[0m"
    echo -e "\033[1;32mTutti i controlli sono passati con successo"
    echo -e "La GPU è pronta per il passthrough"
    echo -e "Puoi procedere con l'avvio della VM\033[0m"
else
    echo -e "\033[1;41m ATTENZIONE: PROBLEMI RILEVATI \033[0m"
    echo -e "\033[1;31mUno o più controlli hanno fallito"
    echo -e "Controlla i messaggi sopra per identificare i problemi"
    echo -e "Esegui nuovamente lo script dopo le correzioni\033[0m"
fi

# 7. Verifica aggiuntiva IOMMU
if ! grep -q "IOMMU enabled" /var/log/kern.log; then
    echo -e "\n\033[1;33m[!] Avvertenza: Nessun log IOMMU nel kernel"
    echo -e "Se hai problemi, verifica che IOMMU sia abilitato in BIOS/UEFI\033[0m"
fi