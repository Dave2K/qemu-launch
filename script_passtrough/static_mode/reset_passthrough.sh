#!/bin/bash
# reset_passthrough.sh - Ripristina la configurazione di sistema

# Carica la libreria
LIB_DIR="$(dirname "$(realpath "$0")")"
source "${LIB_DIR}/passthrough_lib.sh" 2>/dev/null || {
    echo -e "\033[1;31mERRORE: Libreria 'passthrough_lib.sh' non trovata!\033[0m" >&2
    exit 1
}

# Funzione principale di reset
reset_passthrough_config() {
    echo -e "\n\033[1;34m===== RIPRISTINO CONFIGURAZIONE PASSTHROUGH =====\033[0m"
    
    # Verifica permessi
    if ! check_root; then
        echo -e "\033[1;31mEsegui questo script con 'sudo' o come root!\033[0m" >&2
        exit 1
    fi
    
    # Variabili di stato globali
    local has_errors=0
    local has_warnings=0
    local need_reboot=0
    local action_taken=0
    local messages=()
    
    # Esegui le operazioni di reset
    echo -e "\n\033[1;36m● Ripristino parametri GRUB\033[0m"
    local grub_reboot grub_status grub_msg
    clean_grub_iommu grub_reboot grub_status grub_msg
    (( need_reboot |= grub_reboot ))
    if [[ $grub_status -eq 1 ]]; then
        has_errors=1
    elif [[ $grub_status -eq 2 ]]; then
        has_warnings=1
    else
        [[ $grub_reboot -eq 1 ]] && ((action_taken++))
    fi
    messages+=("GRUB: $grub_msg")
    
    echo -e "\n\033[1;36m● Rimozione blacklist\033[0m"
    local blacklist_reboot blacklist_status blacklist_msg
    remove_blacklists blacklist_reboot blacklist_status blacklist_msg
    (( need_reboot |= blacklist_reboot ))
    if [[ $blacklist_status -eq 1 ]]; then
        has_errors=1
    elif [[ $blacklist_status -eq 2 ]]; then
        has_warnings=1
    else
        [[ $blacklist_reboot -eq 1 ]] && ((action_taken++))
    fi
    messages+=("Blacklist: $blacklist_msg")
    
    echo -e "\n\033[1;36m● Ripristino moduli kernel\033[0m"
    local modules_reboot modules_status modules_msg
    restore_kernel_modules modules_reboot modules_status modules_msg
    (( need_reboot |= modules_reboot ))
    if [[ $modules_status -eq 1 ]]; then
        has_errors=1
    elif [[ $modules_status -eq 2 ]]; then
        has_warnings=1
    else
        [[ $modules_reboot -eq 1 ]] && ((action_taken++))
    fi
    messages+=("Moduli kernel: $modules_msg")
    
    echo -e "\n\033[1;36m● Disabilitazione regole UDEV\033[0m"
    local udev_reboot udev_status udev_msg
    disable_udev_rules udev_reboot udev_status udev_msg
    (( need_reboot |= udev_reboot ))
    if [[ $udev_status -eq 1 ]]; then
        has_errors=1
    elif [[ $udev_status -eq 2 ]]; then
        has_warnings=1
    else
        [[ $udev_reboot -eq 1 ]] && ((action_taken++))
    fi
    messages+=("UDEV: $udev_msg")
    
    # Report finale
    echo -e "\n\033[1;34m●●● Report Finale ●●●\033[0m"
    for msg in "${messages[@]}"; do
        if [[ $msg == *"ERRORE"* ]]; then
            echo -e "\033[1;31m✗ $msg\033[0m"
        elif [[ $msg == *"Nessun"* || $msg == *"non trov"* ]]; then
            echo -e "\033[1;34m◌ $msg\033[0m"
        else
            echo -e "\033[1;32m✓ $msg\033[0m"
        fi
    done
    
    # Decisione sul riavvio
    if [[ $has_errors -eq 1 ]]; then
        echo -e "\n\033[1;31mRipristino completato con errori!\033[0m"
    elif [[ $action_taken -eq 0 ]]; then
        echo -e "\n\033[1;34mNessuna modifica necessaria - sistema già ripristinato\033[0m"
    else
        echo -e "\n\033[1;32mRIPRISTINO COMPLETATO CON SUCCESSO!\033[0m"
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

# Esegui il ripristino
reset_passthrough_config
exit $?
