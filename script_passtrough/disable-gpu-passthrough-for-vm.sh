#!/bin/bash
# file: disable-gpu-passthrough-for-vm.sh

# ===== CONFIGURAZIONE =====
GPU_PCI="0000:02:00.0"
GPU_AUDIO_PCI="" # "0000:02:00.1"  # Lasciare vuoto se non presente
# ==========================

echo -e "\033[1;34m===== DISABILITAZIONE PASSTHROUGH GPU =====\033[0m"

# 1. Verifica privilegi
if ! sudo -v; then
    echo -e "\033[1;31mERRORE: Esegui lo script con sudo!\033[0m" >&2
    exit 1
fi

# 2. Sgancio da vfio-pci
echo -e "\033[1;33m> Sgancio dispositivi da vfio-pci...\033[0m"
if [ -d "/sys/bus/pci/drivers/vfio-pci/$GPU_PCI" ]; then
    echo "$GPU_PCI" | sudo tee "/sys/bus/pci/drivers/vfio-pci/unbind" >/dev/null
fi

if [[ -n "$GPU_AUDIO_PCI" ]] && [ -d "/sys/bus/pci/drivers/vfio-pci/$GPU_AUDIO_PCI" ]; then
    echo "$GPU_AUDIO_PCI" | sudo tee "/sys/bus/pci/drivers/vfio-pci/unbind" >/dev/null
fi

# 3. Reset driver_override
echo -e "\033[1;33m> Ripristino configurazione driver...\033[0m"
echo "" | sudo tee "/sys/bus/pci/devices/$GPU_PCI/driver_override" >/dev/null

if [[ -n "$GPU_AUDIO_PCI" ]]; then
    echo "" | sudo tee "/sys/bus/pci/devices/$GPU_AUDIO_PCI/driver_override" >/dev/null
fi

# 4. Riavvio bus PCI
echo -e "\033[1;33m> Riavvio bus PCI...\033[0m"
echo "1" | sudo tee "/sys/bus/pci/devices/$GPU_PCI/remove" >/dev/null

if [[ -n "$GPU_AUDIO_PCI" ]]; then
    echo "1" | sudo tee "/sys/bus/pci/devices/$GPU_AUDIO_PCI/remove" >/dev/null
fi

sleep 1
echo "1" | sudo tee "/sys/bus/pci/rescan" >/dev/null

# 5. Verifica ripristino
sleep 2
if lspci -nnk -s $GPU_PCI | grep -qi "nvidia\|nouveau"; then
    echo -e "\033[1;32mSUCCESSO: GPU ripristinata correttamente!\033[0m"
    echo -e "Dispositivo $GPU_PCI associato al driver NVIDIA"
    echo -e "\033[1;33mEsegui 'nvidia-smi' per verificare lo stato\033[0m"
else
    echo -e "\033[1;31mERRORE: Ripristino GPU fallito!\033[0m" >&2
    echo "Prova a riavviare il sistema o esegui:"
    echo "  echo '1' | sudo tee /sys/bus/pci/rescan"
    exit 1
fi
