#!/bin/bash
# file: enable-gpu-passthrough-for-vm.sh

# ===== CONFIGURAZIONE =====
GPU_PCI="0000:02:00.0"
# ==========================

echo -e "\033[1;34m===== ABILITAZIONE PASSTHROUGH GPU DINAMICO =====\033[0m"

# 1. Verifica privilegi
if [[ $EUID -ne 0 ]]; then
    echo -e "\033[1;31mERRORE: Questo script deve essere eseguito come root!\033[0m" >&2
    exit 1
fi

# 2. Verifica esistenza GPU
echo -e "\033[1;33m> Verifico esistenza dispositivo $GPU_PCI...\033[0m"
if [[ ! -d "/sys/bus/pci/devices/$GPU_PCI" ]]; then
    echo -e "\033[1;31mERRORE: Dispositivo GPU $GPU_PCI non trovato!\033[0m" >&2
    exit 1
fi
echo -e "\033[1;32m  Dispositivo presente\033[0m"

# 3. Controlla se già assegnato a vfio-pci
echo -e "\033[1;33m> Controllo stato GPU...\033[0m"
if lspci -nnk -s $GPU_PCI | grep -q "vfio-pci"; then
    echo -e "\033[1;32m  GPU già assegnata a vfio-pci. Nessuna azione necessaria.\033[0m"
    exit 0
fi

# 4. Verifica che IOMMU sia attivo
echo -e "\033[1;33m> Verifica attivazione IOMMU...\033[0m"
if [[ ! -d "/sys/class/iommu" ]] || [[ -z "$(ls -A /sys/class/iommu)" ]]; then
    echo -e "\033[1;31mATTENZIONE: IOMMU non attivo nel sistema!"
    echo -e "Verifica:"
    echo -e "1. Impostazioni BIOS/UEFI (VT-d/AMD-Vi abilitati)"
    echo -e "2. Parametri kernel: intel_iommu=on o amd_iommu=on"
    echo -e "3. Esegui 'sudo ./imposta-grub-passthrough-for-vm.sh'"
    echo -e "4. Riavvia il sistema\033[0m" >&2
    exit 1
fi
echo -e "\033[1;32m  IOMMU attivo\033[0m"

# 5. Verifica gruppo IOMMU
echo -e "\033[1;33m> Verifica gruppo IOMMU per la GPU...\033[0m"
IOMMU_GROUP=$(readlink /sys/bus/pci/devices/$GPU_PCI/iommu_group | awk -F'/' '{print $NF}')
if [[ -z "$IOMMU_GROUP" ]]; then
    echo -e "\033[1;31mERRORE: La GPU non è assegnata a nessun gruppo IOMMU!"
    echo -e "Possibili cause:"
    echo -e "1. BIOS/UEFI non supporta IOMMU"
    echo -e "2. Problemi con l'isolamento del dispositivo"
    echo -e "3. Kernel non configurato correttamente\033[0m" >&2
    exit 1
fi
echo -e "\033[1;32m  Gruppo IOMMU: $IOMMU_GROUP\033[0m"

# 6. Carica moduli VFIO
echo -e "\033[1;33m> Caricamento moduli kernel VFIO...\033[0m"
modprobe vfio
modprobe vfio_pci
modprobe vfio_iommu_type1
echo -e "\033[1;32m  Moduli caricati\033[0m"

# 7. Ferma il display manager
echo -e "\033[1;33m> Fermo il display manager per liberare la GPU...\033[0m"
if systemctl stop display-manager.service 2>/dev/null; then
    echo -e "\033[1;32m  Display manager fermato\033[0m"
else
    echo -e "\033[1;33m  Nessun display manager attivo o già fermato\033[0m"
fi

# 8. Termina tutti i processi che usano la GPU
echo -e "\033[1;33m> Terminazione processi che usano la GPU...\033[0m"
for pid in $(lsof -t /dev/nvidia* 2>/dev/null); do
    if kill -9 $pid 2>/dev/null; then
        echo -e "\033[1;31m  Terminato processo $pid ($(ps -p $pid -o comm=))\033[0m"
    fi
done

# 9. Rimuovi tutti i moduli NVIDIA
echo -e "\033[1;33m> Rimozione moduli NVIDIA...\033[0m"
if rmmod nvidia_drm nvidia_modeset nvidia_uvm nvidia; then
    echo -e "\033[1;32m  Moduli NVIDIA rimossi\033[0m"
else
    echo -e "\033[1;33m  Nessun modulo NVIDIA caricato\033[0m"
fi

# 10. Sgancio GPU
echo -e "\033[1;33m> Sgancio GPU da driver corrente...\033[0m"
DRIVER_PATH="/sys/bus/pci/devices/$GPU_PCI/driver"
if [[ -d "$DRIVER_PATH" ]]; then
    # Tentativo 1: Sgancio normale
    if timeout 3s bash -c "echo '$GPU_PCI' > '$DRIVER_PATH/unbind'"; then
        echo -e "\033[1;32m  Sgancio completato\033[0m"
    else
        # Tentativo 2: Rimozione forzata
        echo -e "\033[1;33m> Sgancio normale fallito, tentativo rimozione forzata...\033[0m"
        echo 1 > "/sys/bus/pci/devices/$GPU_PCI/remove"
        sleep 1
        echo 1 > "/sys/bus/pci/rescan"
        sleep 2
        
        # Verifica se la GPU è stata riconnessa
        if [[ ! -d "/sys/bus/pci/devices/$GPU_PCI" ]]; then
            echo -e "\033[1;31mERRORE: Dispositivo non rilevato dopo rimozione forzata!\033[0m" >&2
            exit 1
        fi
    fi
fi

# 11. Assegnazione a vfio-pci
echo -e "\033[1;33m> Assegnazione a vfio-pci...\033[0m"
echo "vfio-pci" > "/sys/bus/pci/devices/$GPU_PCI/driver_override" || {
    echo -e "\033[1;31mERRORE: Impossibile impostare driver_override!\033[0m" >&2
    exit 1
}
echo "$GPU_PCI" > "/sys/bus/pci/drivers_probe" || {
    echo -e "\033[1;31mERRORE: Impossibile attivare probe!\033[0m" >&2
    exit 1
}
sleep 1

# 12. Verifica finale
echo -e "\033[1;33m> Verifica assegnazione...\033[0m"
if lspci -nnk -s $GPU_PCI | grep -q "vfio-pci"; then
    echo -e "\033[1;32mSUCCESSO: GPU pronta per passthrough!\033[0m"
    echo -e "Dispositivo $GPU_PCI associato a vfio-pci"
    echo -e "\033[1;33mNOTA: nvidia-smi non funzionerà finché la GPU è assegnata a vfio-pci\033[0m"
else
    echo -e "\033[1;31mERRORE: Assegnazione vfio-pci fallita!\033[0m" >&2
    echo -e "\033[1;36mRipristino automatico driver NVIDIA...\033[0m"
    echo "" > "/sys/bus/pci/devices/$GPU_PCI/driver_override"
    echo "$GPU_PCI" > "/sys/bus/pci/drivers_probe"
    exit 1
fi