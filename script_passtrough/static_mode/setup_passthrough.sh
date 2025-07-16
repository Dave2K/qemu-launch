#!/bin/bash
# setup_passthrough.sh - Configura il sistema per il GPU passthrough

# Carica la libreria
LIB_DIR="$(dirname "$(realpath "$0")")"
source "${LIB_DIR}/passthrough_lib.sh" 2>/dev/null || {
    echo -e "\033[1;31mERRORE: Libreria 'passthrough_lib.sh' non trovata!\033[0m" >&2
    exit 1
}

# Funzione principale di configurazione
setup_passthrough_config() {
    echo -e "\n\033[1;34m===== CONFIGURAZIONE SISTEMA PER GPU PASSTHROUGH =====\033[0m"
    
    # Verifica permessi
    if ! check_root; then
        echo -e "\033[1;31mEsegui questo script con 'sudo' o come root!\033[0m" >&2
        exit 1
    fi
    
    # Rilevamento iniziale hardware
    if ! detect_hardware; then
        echo -e "\033[1;31mImpossibile procedere senza GPU compatibile!\033[0m" >&2
        exit 1
    fi
    
    # Variabili di stato globali
    local has_errors=0
    local has_warnings=0
    local need_reboot=0
    local action_taken=0
    local messages=()
    
    # Esegui le operazioni di configurazione
    echo -e "\n\033[1;36m● Configurazione parametri GRUB\033[0m"
    local grub_reboot grub_status grub_msg
    configure_grub_iommu grub_reboot grub_status grub_msg
    (( need_reboot |= grub_reboot ))
    if [[ $grub_status -eq 1 ]]; then
        has_errors=1
    elif [[ $grub_status -eq 2 ]]; then
        has_warnings=1
    else
        [[ $grub_reboot -eq 1 ]] && ((action_taken++))
    fi
    messages+=("GRUB: $grub_msg")
    
    echo -e "\n\033[1;36m● Creazione file di blacklist\033[0m"
    local blacklist_reboot blacklist_status blacklist_msg
    create_blacklists blacklist_reboot blacklist_status blacklist_msg
    (( need_reboot |= blacklist_reboot ))
    if [[ $blacklist_status -eq 1 ]]; then
        has_errors=1
    elif [[ $blacklist_status -eq 2 ]]; then
        has_warnings=1
    else
        [[ $blacklist_reboot -eq 1 ]] && ((action_taken++))
    fi
    messages+=("Blacklist: $blacklist_msg")
    
    echo -e "\n\033[1;36m● Configurazione regole UDEV\033[0m"
    local udev_reboot udev_status udev_msg
    configure_udev_rules udev_reboot udev_status udev_msg
    (( need_reboot |= udev_reboot ))
    if [[ $udev_status -eq 1 ]]; then
        has_errors=1
    elif [[ $udev_status -eq 2 ]]; then
        has_warnings=1
    else
        [[ $udev_reboot -eq 1 ]] && ((action_taken++))
    fi
    messages+=("UDEV: $udev_msg")
    
    echo -e "\n\033[1;36m● Configurazione gruppi utente\033[0m"
    local group_reboot group_status group_msg
    configure_user_groups group_reboot group_status group_msg
    (( need_reboot |= group_reboot ))
    if [[ $group_status -eq 1 ]]; then
        has_errors=1
    elif [[ $group_status -eq 2 ]]; then
        has_warnings=1
    else
        [[ $group_reboot -eq 1 ]] && ((action_taken++))
    fi
    messages+=("Gruppi: $group_msg")
    
    echo -e "\n\033[1;36m● Binding immediato GPU\033[0m"
    if bind_gpu_to_vfio; then
        messages+=("GPU: Binding immediato effettuato")
        echo -e "\033[1;32m  Binding GPU completato\033[0m"
    else
        has_errors=1
        messages+=("GPU: Binding fallito - riavviare il sistema")
        echo -e "\033[1;31m  Binding GPU fallito\033[0m" >&2
    fi
    
    # Report finale
    echo -e "\n\033[1;34m●●● Report Finale ●●●\033[0m"
    for msg in "${messages[@]}"; do
        if [[ $msg == *"ERRORE"* || $msg == *"fallit"* ]]; then
            echo -e "\033[1;31m✗ $msg\033[0m"
        elif [[ $msg == *"già"* || $msg == *"esistent"* ]]; then
            echo -e "\033[1;34m◌ $msg\033[0m"
        else
            echo -e "\033[1;32m✓ $msg\033[0m"
        fi
    done
    
    # Decisione sul riavvio
    if [[ $has_errors -eq 1 ]]; then
        echo -e "\n\033[1;31mConfigurazione completata con errori!\033[0m"
    elif [[ $action_taken -eq 0 ]]; then
        echo -e "\n\033[1;34mNessuna modifica necessaria - sistema già configurato\033[0m"
    else
        echo -e "\n\033[1;32mCONFIGURAZIONE COMPLETATA CON SUCCESSO!\033[0m"
    fi
    
    if [[ $need_reboot -eq 1 ]]; then
        echo -e "\n\033[1;33m●●● ATTENZIONE ●●●\033[0m"
        echo -e "È necessario un riavvio per applicare le modifiche"
        echo -e "Comando di riavvio:"
        echo -e "   \033[1;37msudo reboot\033[0m\n"
    else
        echo -e "\n\033[1;34mNon è necessario alcun riavvio\033[0m"
    fi
    
    return $has_errors
}

# Esegui la configurazione
setup_passthrough_config
exit $?
