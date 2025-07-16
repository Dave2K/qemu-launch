#!/bin/bash
# passthrough_lib.sh - Libreria avanzata per gestione GPU passthrough

# =============================================================================
# FUNZIONI DI SUPPORTO GENERICO
# =============================================================================

# Verifica privilegi root
check_root() {
    if [[ $EUID -ne 0 ]]; then
        echo -e "\033[1;31mERRORE: Questo comando richiede privilegi root!\033[0m" >&2
        return 1
    fi
    return 0
}

# Rilevamento automatico hardware
detect_hardware() {
    echo -e "\033[1;33m> Rilevamento hardware in corso...\033[0m"
    export LC_ALL=C

    # Rileva vendor CPU
    if grep -qi "intel" /proc/cpuinfo; then
        CPU_VENDOR="intel"
        echo -e "\033[1;34m  CPU Intel rilevata\033[0m"
    elif grep -qi "amd" /proc/cpuinfo; then
        CPU_VENDOR="amd"
        echo -e "\033[1;34m  CPU AMD rilevata\033[0m"
    else
        CPU_VENDOR="intel"
        echo -e "\033[1;33m  CPU non riconosciuta, default Intel\033[0m"
    fi

    # Rileva GPU NVIDIA
    local gpu_info=$(lspci -nn | grep -i "nvidia")
    if [[ -n "$gpu_info" ]]; then
        GPU_VIDEO_ID=$(echo "$gpu_info" | grep -i "vga\|3d" | head -1 | awk '{print $1}')
        GPU_VIDEO_ID=${GPU_VIDEO_ID#0000:}
        
        GPU_AUDIO_ID=$(echo "$gpu_info" | grep -i "audio" | head -1 | awk '{print $1}')
        GPU_AUDIO_ID=${GPU_AUDIO_ID#0000:}
        
        # ESTRAZIONE CORRETTA ID PCI (VENDOR:DEVICE)
        if [[ -n "$GPU_VIDEO_ID" ]]; then
            GPU_VIDEO_ID_FULL=$(lspci -n -s "$GPU_VIDEO_ID" | awk '{print $3}')
        fi
        
        if [[ -n "$GPU_AUDIO_ID" ]]; then
            GPU_AUDIO_ID_FULL=$(lspci -n -s "$GPU_AUDIO_ID" | awk '{print $3}')
        fi
        
        GPU_VENDOR="nvidia"
        echo -e "\033[1;34m  GPU NVIDIA rilevata:"
        if [[ -n "$GPU_VIDEO_ID" ]]; then
            echo -e "    Video: $GPU_VIDEO_ID ($GPU_VIDEO_ID_FULL)"
        else
            echo -e "    Video: ID non rilevato"
        fi
        if [[ -n "$GPU_AUDIO_ID" ]]; then
            echo -e "    Audio: $GPU_AUDIO_ID ($GPU_AUDIO_ID_FULL)\033[0m"
        else
            echo -e "    Audio: non rilevato\033[0m"
        fi
        return 0
    else
        GPU_VENDOR="none"
        echo -e "\033[1;31m  Nessuna GPU NVIDIA rilevata!\033[0m" >&2
        return 1
    fi
}

# =============================================================================
# FUNZIONI DI PULIZIA/RESET
# =============================================================================

# Pulizia parametri kernel in GRUB
clean_grub_iommu() {
    local -n __result_reboot=$1
    local -n __result_status=$2
    local -n __result_msg=$3
    
    local GRUB_FILE="/etc/default/grub"
    __result_reboot=0
    __result_status=0
    __result_msg=""
    
    echo -e "\033[1;33m> Pulizia parametri IOMMU in GRUB\033[0m"
    
    if [[ ! -f "$GRUB_FILE" ]]; then
        __result_status=1
        __result_msg="File GRUB non trovato"
        echo -e "\033[1;31m  $__result_msg\033[0m" >&2
        return 1
    fi
    
    # Backup con timestamp
    local timestamp=$(date +%Y%m%d-%H%M%S)
    local backup_file="${GRUB_FILE}.backup-$timestamp"
    cp -f "$GRUB_FILE" "$backup_file" || {
        __result_status=1
        __result_msg="Backup GRUB fallito"
        echo -e "\033[1;31m  $__result_msg\033[0m" >&2
        return 1
    }
    
    # Estrai la command line attuale
    local current_cmdline=$(grep '^GRUB_CMDLINE_LINUX_DEFAULT=' "$GRUB_FILE" | cut -d= -f2- | tr -d '"')
    local original_cmdline="$current_cmdline"
    
    # DEBUG: Mostra la command line originale
    echo -e "\033[1;34m  Command line originale: '$original_cmdline'\033[0m"
    
    # Rimozione MIRATA dei soli parametri IOMMU/VFIO
    current_cmdline=$(echo "$current_cmdline" | sed -E \
        -e 's/\b(intel|amd)_iommu=(on|off)\b//g' \
        -e 's/\biommu=(pt|full)\b//g' \
        -e 's/\bvfio_iommu_type1\.allow_unsafe_interrupts=[0-9]\b//g' \
        -e 's/\bvfio_iommu_type1\.max_page_n=[0-9]+\b//g' \
        -e 's/\bswiotlb=[0-9]+\b//g' \
        -e 's/\s+/ /g' \
        -e 's/^ //' \
        -e 's/ $//'
    )
    
    # DEBUG: Mostra la command line pulita
    echo -e "\033[1;34m  Command line pulita: '$current_cmdline'\033[0m"
    
    # Verifica se sono stati effettuati cambiamenti
    if [[ "$original_cmdline" != "$current_cmdline" ]]; then
        # Applica modifiche solo se ci sono cambiamenti
        echo -e "\033[1;34m  Applico modifiche a GRUB...\033[0m"
        sed -i "s|^GRUB_CMDLINE_LINUX_DEFAULT=.*|GRUB_CMDLINE_LINUX_DEFAULT=\"$current_cmdline\"|" "$GRUB_FILE"
        
        # Aggiorna GRUB solo se la sintassi è corretta
        if update-grub; then
            __result_reboot=1
            __result_msg="Parametri IOMMU/VFIO rimossi"
            echo -e "\033[1;32m  $__result_msg\033[0m"
            echo -e "\033[1;34m  Backup: $backup_file\033[0m"
        else
            __result_status=1
            __result_msg="Errore durante update-grub - Ripristino backup"
            echo -e "\033[1;31m  $__result_msg\033[0m" >&2
            cp -f "$backup_file" "$GRUB_FILE"
            return 1
        fi
    else
        __result_status=2
        __result_msg="Nessun parametro IOMMU/VFIO trovato"
        echo -e "\033[1;34m  $__result_msg\033[0m"
    fi
}

# Rimozione file di blacklist
remove_blacklists() {
    local -n __result_reboot=$1
    local -n __result_status=$2
    local -n __result_msg=$3
    
    __result_reboot=0
    __result_status=0
    local modified=0
    local file_list=""
    
    echo -e "\033[1;33m> Rimozione file di configurazione\033[0m"
    local config_files=(
        "/etc/modprobe.d/blacklist-nvidia.conf"
        "/etc/modprobe.d/vfio.conf"
        "/etc/modprobe.d/nvidia-passthrough.conf"
        "/etc/modules-load.d/vfio.conf"
    )
    
    for file in "${config_files[@]}"; do
        if [[ -f "$file" ]]; then
            mv "$file" "${file}.disabled" && {
                ((modified++))
                file_list+="\n  - $(basename "$file")"
                echo -e "\033[1;32m  Disabilitato: $file\033[0m"
            } || {
                __result_status=1
                __result_msg+="\n  ERRORE: Disabilitazione fallita per $file"
                echo -e "\033[1;31m  ERRORE: Disabilitazione fallita per $file\033[0m" >&2
            }
        fi
    done
    
    if [[ $modified -gt 0 ]]; then
        __result_reboot=1
        __result_status=0
        __result_msg="Disabilitati $modified file di configurazione:$file_list"
    else
        __result_status=2
        __result_msg="Nessun file di configurazione trovato"
        echo -e "\033[1;34m  $__result_msg\033[0m"
    fi
}

# Ripristino moduli kernel
restore_kernel_modules() {
    local -n __result_reboot=$1
    local -n __result_status=$2
    local -n __result_msg=$3
    
    __result_reboot=0
    __result_status=0
    local actions=0
    
    echo -e "\033[1;33m> Ripristino configurazione kernel\033[0m"
    
    # Rimuove override VFIO
    local override_files=(
        "/etc/modules-load.d/vfio.conf"
        "/etc/modprobe.d/vfio-pci.conf"
    )
    
    for file in "${override_files[@]}"; do
        if [[ -f "$file" ]]; then
            if rm -f "$file"; then
                ((actions++))
                echo -e "\033[1;32m  Rimosso: $file\033[0m"
            else
                __result_status=1
                __result_msg="Rimozione fallita: $file"
                echo -e "\033[1;31m  $__result_msg\033[0m" >&2
            fi
        fi
    done
    
    # Aggiorna initramfs SOLO se abbiamo fatto modifiche
    if [[ $actions -gt 0 ]]; then
        update-initramfs -u -k all && {
            echo -e "\033[1;32m  Initramfs ricostruito\033[0m"
        } || {
            __result_status=1
            __result_msg="Aggiornamento initramfs fallito"
            echo -e "\033[1;31m  $__result_msg\033[0m" >&2
            return 1
        }
    else
        __result_status=2
        __result_msg="Nessuna azione necessaria"
        echo -e "\033[1;34m  $__result_msg\033[0m"
    fi
    
    if [[ $actions -gt 0 ]]; then
        __result_reboot=1
        __result_msg="Eseguita 1 azione"
    fi
}

# Disabilitazione regole UDEV
disable_udev_rules() {
    local -n __result_reboot=$1
    local -n __result_status=$2
    local -n __result_msg=$3
    
    __result_reboot=0
    __result_status=0
    local modified=0
    local rule_list=""
    
    echo -e "\033[1;33m> Disabilitazione regole UDEV\033[0m"
    local udev_rules=(
        "/etc/udev/rules.d/10-vfio.rules"
        "/etc/udev/rules.d/20-vfio.rules"
        "/etc/udev/rules.d/99-vfio.rules"
    )
    
    for rule in "${udev_rules[@]}"; do
        if [[ -f "$rule" ]]; then
            mv "$rule" "${rule}.disabled" && {
                ((modified++))
                rule_list+="\n  - $(basename "$rule")"
                echo -e "\033[1;32m  Disabilitato: $rule\033[0m"
            } || {
                __result_status=1
                __result_msg+="\n  ERRORE: Disabilitazione fallita per $rule"
                echo -e "\033[1;31m  ERRORE: Disabilitazione fallita per $rule\033[0m" >&2
            }
        fi
    done
    
    if [[ $modified -gt 0 ]]; then
        udevadm control --reload
        echo -e "\033[1;32m  Regole UDEV ricaricate\033[0m"
        __result_reboot=1
        __result_msg="Disabilitate $modified regole UDEV:$rule_list"
    else
        __result_status=2
        __result_msg="Nessuna regola UDEV trovata"
        echo -e "\033[1;34m  $__result_msg\033[0m"
    fi
}

# =============================================================================
# FUNZIONI DI CONFIGURAZIONE PASSTHROUGH
# =============================================================================

# Configura parametri IOMMU in GRUB
configure_grub_iommu() {
    local -n __result_reboot=$1
    local -n __result_status=$2
    local -n __result_msg=$3
    
    local GRUB_FILE="/etc/default/grub"
    __result_reboot=0
    __result_status=0
    __result_msg=""
    
    echo -e "\033[1;33m> Configurazione parametri IOMMU in GRUB\033[0m"
    
    if [[ ! -f "$GRUB_FILE" ]]; then
        __result_status=1
        __result_msg="File GRUB non trovato"
        echo -e "\033[1;31m  $__result_msg\033[0m" >&2
        return 1
    fi
    
    # Rileva tipo CPU
    if ! detect_hardware; then
        __result_status=1
        __result_msg="Rilevamento hardware fallito"
        echo -e "\033[1;31m  $__result_msg\033[0m" >&2
        return 1
    fi
    
    # Backup con timestamp
    local timestamp=$(date +%Y%m%d-%H%M%S)
    local backup_file="${GRUB_FILE}.backup-$timestamp"
    cp -f "$GRUB_FILE" "$backup_file" || {
        __result_status=1
        __result_msg="Backup GRUB fallito"
        echo -e "\033[1;31m  $__result_msg\033[0m" >&2
        return 1
    }
    
    # Estrai la command line attuale
    local current_cmdline=$(grep '^GRUB_CMDLINE_LINUX_DEFAULT=' "$GRUB_FILE" | cut -d= -f2- | tr -d '"')
    local original_cmdline="$current_cmdline"
    
    # DEBUG: Mostra la command line originale
    echo -e "\033[1;34m  Command line originale: '$original_cmdline'\033[0m"
    
    # Rimuovi eventuali parametri IOMMU esistenti
    current_cmdline=$(echo "$current_cmdline" | sed -E \
        -e 's/\b(intel|amd)_iommu=(on|off)\b//g' \
        -e 's/\biommu=(pt|full)\b//g' \
        -e 's/\bvfio_iommu_type1\.allow_unsafe_interrupts=[0-9]\b//g' \
        -e 's/\bvfio_iommu_type1\.max_page_n=[0-9]+\b//g' \
        -e 's/\bswiotlb=[0-9]+\b//g' \
        -e 's/\s+/ /g' \
        -e 's/^ //' \
        -e 's/ $//'
    )
    
    # Aggiungi nuovi parametri basati sul vendor
    local new_params=""
    if [[ "$CPU_VENDOR" == "intel" ]]; then
        new_params="intel_iommu=on iommu=pt"
    elif [[ "$CPU_VENDOR" == "amd" ]]; then
        new_params="amd_iommu=on iommu=pt"
    else
        new_params="intel_iommu=on iommu=pt"
    fi
    new_params+=" vfio_iommu_type1.allow_unsafe_interrupts=1 vfio_iommu_type1.max_page_n=1048576 swiotlb=65535"
    
    current_cmdline="$current_cmdline $new_params"
    
    # Normalizza spazi
    current_cmdline=$(echo "$current_cmdline" | awk '{$1=$1};1')
    
    # DEBUG: Mostra la command line modificata
    echo -e "\033[1;34m  Command line modificata: '$current_cmdline'\033[0m"
    
    # Verifica se sono stati effettuati cambiamenti
    if [[ "$original_cmdline" != "$current_cmdline" ]]; then
        # Applica modifiche
        sed -i "s|^GRUB_CMDLINE_LINUX_DEFAULT=.*|GRUB_CMDLINE_LINUX_DEFAULT=\"$current_cmdline\"|" "$GRUB_FILE"
        
        # Aggiorna GRUB
        if update-grub; then
            __result_reboot=1
            __result_msg="Parametri IOMMU/VFIO aggiunti"
            echo -e "\033[1;32m  $__result_msg\033[0m"
            echo -e "\033[1;34m  Backup: $backup_file\033[0m"
        else
            __result_status=1
            __result_msg="Errore durante update-grub - Ripristino backup"
            echo -e "\033[1;31m  $__result_msg\033[0m" >&2
            cp -f "$backup_file" "$GRUB_FILE"
            return 1
        fi
    else
        __result_status=2
        __result_msg="Parametri già configurati"
        echo -e "\033[1;34m  $__result_msg\033[0m"
    fi
}

# Crea file di blacklist
create_blacklists() {
    local -n __result_reboot=$1
    local -n __result_status=$2
    local -n __result_msg=$3
    
    __result_reboot=0
    __result_status=0
    __result_msg=""
    
    echo -e "\033[1;33m> Creazione file di blacklist\033[0m"
    
    if ! detect_hardware; then
        __result_status=1
        __result_msg="Rilevamento GPU fallito"
        echo -e "\033[1;31m  $__result_msg\033[0m" >&2
        return 1
    fi
    
    # File di blacklist NVIDIA
    local blacklist_file="/etc/modprobe.d/blacklist-nvidia.conf"
    if [[ ! -f "$blacklist_file" ]]; then
        cat << EOF > "$blacklist_file"
# Configurazione generata automaticamente per GPU passthrough
blacklist nvidia
blacklist nvidia_drm
blacklist nvidia_modeset
blacklist nvidia_uvm
blacklist nouveau
options nouveau modeset=0
EOF
        if [[ $? -eq 0 ]]; then
            __result_reboot=1
            __result_msg+="\n  Creato: $blacklist_file"
            echo -e "\033[1;32m  Creato: $blacklist_file\033[0m"
        else
            __result_status=1
            __result_msg="Creazione fallita: $blacklist_file"
            echo -e "\033[1;31m  $__result_msg\033[0m" >&2
            return 1
        fi
    else
        __result_status=2
        __result_msg="File già esistente: $blacklist_file"
        echo -e "\033[1;34m  $__result_msg\033[0m"
    fi
    
    # File di configurazione VFIO
    local vfio_file="/etc/modprobe.d/vfio.conf"
    if [[ ! -f "$vfio_file" ]]; then
        # Determina ID dispositivo GPU
        local gpu_ids="$GPU_VIDEO_ID_FULL"
        [[ -n "$GPU_AUDIO_ID_FULL" ]] && gpu_ids+=",$GPU_AUDIO_ID_FULL"
        
        cat << EOF > "$vfio_file"
# Configurazione generata automaticamente per GPU passthrough
options vfio-pci ids=$gpu_ids
options vfio_iommu_type1 allow_unsafe_interrupts=1
options vfio_iommu_type1 max_page_n=1048576
EOF
        if [[ $? -eq 0 ]]; then
            __result_reboot=1
            __result_msg+="\n  Creato: $vfio_file"
            echo -e "\033[1;32m  Creato: $vfio_file\033[0m"
        else
            __result_status=1
            __result_msg="Creazione fallita: $vfio_file"
            echo -e "\033[1;31m  $__result_msg\033[0m" >&2
            return 1
        fi
    else
        __result_status=2
        __result_msg="File già esistente: $vfio_file"
        echo -e "\033[1;34m  $__result_msg\033[0m"
    fi
    
    # File caricamento moduli VFIO
    local modules_file="/etc/modules-load.d/vfio.conf"
    if [[ ! -f "$modules_file" ]]; then
        cat << EOF > "$modules_file"
# Caricamento automatico moduli VFIO
vfio
vfio_iommu_type1
vfio_pci
EOF
        if [[ $? -eq 0 ]]; then
            __result_reboot=1
            __result_msg+="\n  Creato: $modules_file"
            echo -e "\033[1;32m  Creato: $modules_file\033[0m"
        else
            __result_status=1
            __result_msg="Creazione fallita: $modules_file"
            echo -e "\033[1;31m  $__result_msg\033[0m" >&2
        fi
    else
        __result_status=2
        __result_msg="File già esistente: $modules_file"
        echo -e "\033[1;34m  $__result_msg\033[0m"
    fi
    
    if [[ $__result_reboot -eq 1 ]]; then
        __result_msg="File di configurazione creati"
    fi
}

# Configura regole UDEV
configure_udev_rules() {
    local -n __result_reboot=$1
    local -n __result_status=$2
    local -n __result_msg=$3
    
    __result_reboot=0
    __result_status=0
    __result_msg=""
    
    echo -e "\033[1;33m> Configurazione regole UDEV\033[0m"
    
    local udev_file="/etc/udev/rules.d/99-vfio.rules"
    if [[ ! -f "$udev_file" ]]; then
        cat << EOF > "$udev_file"
# Regola per impostare i permessi dei dispositivi VFIO
SUBSYSTEM=="vfio", GROUP="vfio", MODE="0660"
EOF
        if [[ $? -eq 0 ]]; then
            __result_reboot=1
            __result_msg="Regola UDEV creata: $udev_file"
            echo -e "\033[1;32m  $__result_msg\033[0m"
            
            # Ricarica regole UDEV
            udevadm control --reload-rules
            udevadm trigger
            echo -e "\033[1;32m  Regole UDEV ricaricate\033[0m"
        else
            __result_status=1
            __result_msg="Creazione fallita: $udev_file"
            echo -e "\033[1;31m  $__result_msg\033[0m" >&2
        fi
    else
        __result_status=2
        __result_msg="Regola già esistente: $udev_file"
        echo -e "\033[1;34m  $__result_msg\033[0m"
    fi
}

# Configura gruppi utenti
configure_user_groups() {
    local -n __result_reboot=$1
    local -n __result_status=$2
    local -n __result_msg=$3
    
    __result_reboot=0
    __result_status=0
    __result_msg=""
    
    echo -e "\033[1;33m> Configurazione gruppi utente\033[0m"
    
    # Crea gruppo vfio se non esiste
    if ! getent group vfio >/dev/null; then
        groupadd vfio
        echo -e "\033[1;32m  Creato gruppo 'vfio'\033[0m"
    else
        echo -e "\033[1;34m  Gruppo 'vfio' già esistente\033[0m"
    fi
    
    # Aggiungi utente corrente al gruppo
    local current_user=$(logname || echo $SUDO_USER)
    if [[ -z "$current_user" ]]; then
        current_user=$(who | awk 'NR==1{print $1}')
    fi
    
    if ! id -nG "$current_user" | grep -qw vfio; then
        usermod -aG vfio "$current_user"
        __result_reboot=1
        __result_msg="Utente $current_user aggiunto al gruppo vfio"
        echo -e "\033[1;32m  $__result_msg\033[0m"
    else
        __result_status=2
        __result_msg="Utente $current_user già nel gruppo vfio"
        echo -e "\033[1;34m  $__result_msg\033[0m"
    fi
}

# Verifica stato driver GPU
check_gpu_driver() {
    local pci_id="$1"
    [[ -d "/sys/bus/pci/devices/0000:$pci_id/driver" ]] || return 1
    [[ "$(basename $(readlink "/sys/bus/pci/devices/0000:$pci_id/driver"))" == "vfio-pci" ]]
}

# Sganciamento GPU
unbind_gpu() {
    local pci_id="$1"
    echo "0000:$pci_id" > /sys/bus/pci/drivers/vfio-pci/unbind
    echo "0000:$pci_id" > /sys/bus/pci/drivers_probe
}

# Binding GPU a VFIO
bind_gpu_to_vfio() {
    if ! detect_hardware; then
        echo -e "\033[1;31m  ERRORE: Rilevamento GPU fallito\033[0m" >&2
        return 1
    fi
    
    echo -e "\033[1;33m> Binding GPU a VFIO-PCI\033[0m"
    
    # Funzione per gestire il binding di un singolo dispositivo
    bind_device() {
        local id=$1
        local type=$2
        
        echo -e "\033[1;34m  Gestione $type $id\033[0m"
        
        # Percorso driver attuale
        local driver_path="/sys/bus/pci/devices/0000:${id}/driver"
        
        # Sgancia se associato a un driver
        if [[ -d "$driver_path" ]]; then
            echo -e "\033[1;34m    Sganciamento da driver corrente\033[0m"
            echo "0000:${id}" > "${driver_path}/unbind" 2>/dev/null
        fi
        
        # Rimuovi override precedente
        echo "" > "/sys/bus/pci/devices/0000:${id}/driver_override" 2>/dev/null
        
        # Imposta override per VFIO
        echo "vfio-pci" > "/sys/bus/pci/devices/0000:${id}/driver_override"
        
        # Associa a VFIO
        echo -e "\033[1;34m    Associazione a vfio-pci\033[0m"
        echo "0000:${id}" > /sys/bus/pci/drivers/vfio-pci/bind 2>/dev/null
        
        # Verifica risultato
        if [[ -d "/sys/bus/pci/devices/0000:${id}/driver" ]] &&
           [[ "$(basename $(readlink "/sys/bus/pci/devices/0000:${id}/driver"))" == "vfio-pci" ]]; then
            echo -e "\033[1;32m    Associato con successo\033[0m"
            return 0
        else
            echo -e "\033[1;31m    ERRORE: Associazione fallita\033[0m" >&2
            return 1
        fi
    }
    
    # Carica driver VFIO
    modprobe vfio-pci
    
    # Gestisci dispositivo video
    if [[ -n "$GPU_VIDEO_ID" ]]; then
        bind_device "$GPU_VIDEO_ID" "GPU"
    fi
    
    # Gestisci dispositivo audio se presente
    if [[ -n "$GPU_AUDIO_ID" ]]; then
        bind_device "$GPU_AUDIO_ID" "Audio GPU"
    fi
    
    echo -e "\033[1;32m  Binding completato con successo\033[0m"
    return 0
}

# Funzione per verificare lo stato della GPU
check_gpu_state() {
    echo -e "\033[1;33m> Verifica stato GPU\033[0m"
    
    local video_ok=0
    local audio_ok=0
    
    if [[ -n "$GPU_VIDEO_ID" ]]; then
        if [[ -d "/sys/bus/pci/devices/0000:$GPU_VIDEO_ID/driver" ]] && 
           [[ "$(basename $(readlink "/sys/bus/pci/devices/0000:$GPU_VIDEO_ID/driver"))" == "vfio-pci" ]]; then
            echo -e "\033[1;32m  Video GPU ($GPU_VIDEO_ID) pronta\033[0m"
            video_ok=1
        else
            echo -e "\033[1;31m  Video GPU ($GPU_VIDEO_ID) non pronta\033[0m" >&2
        fi
    fi
    
    if [[ -n "$GPU_AUDIO_ID" ]]; then
        if [[ -d "/sys/bus/pci/devices/0000:$GPU_AUDIO_ID/driver" ]] && 
           [[ "$(basename $(readlink "/sys/bus/pci/devices/0000:$GPU_AUDIO_ID/driver"))" == "vfio-pci" ]]; then
            echo -e "\033[1;32m  Audio GPU ($GPU_AUDIO_ID) pronto\033[0m"
            audio_ok=1
        else
            echo -e "\033[1;31m  Audio GPU ($GPU_AUDIO_ID) non pronto\033[0m" >&2
        fi
    else
        audio_ok=1  # Skip se non presente
    fi
    
    if [[ $video_ok -eq 1 ]] && [[ $audio_ok -eq 1 ]]; then
        return 0
    else
        echo -e "\033[1;31mGPU non pronta per il passthrough! Eseguire setup_passthrough.sh?\033[0m" >&2
        return 1
    fi
}

# Verifica gruppo kvm
configure_kvm_group() {
    local current_user=$(logname || echo $SUDO_USER)
    if [[ -z "$current_user" ]]; then
        current_user=$(who | awk 'NR==1{print $1}')
    fi

    if ! getent group kvm >/dev/null; then
        groupadd kvm
        echo -e "\033[1;32m  Creato gruppo 'kvm'\033[0m"
    fi

    if ! id -nG "$current_user" | grep -qw kvm; then
        usermod -aG kvm "$current_user"
        echo -e "\033[1;32m  Utente $current_user aggiunto al gruppo kvm\033[0m"
        return 1
    fi
    return 0
}

