#!/bin/bash
# file: enable-gpu-passthrough.sh

# ===== CONFIGURAZIONE =====
GPU_PCI="0000:02:00.0"
GPU_AUDIO_PCI="" # "0000:02:00.1"  # Lasciare vuoto se non presente
# ==========================

echo -e "\033[1;34m===== ABILITAZIONE PASSTHROUGH GPU DINAMICO =====\033[0m"

# 1. Verifica privilegi
if ! sudo -v; then
    echo -e "\033[1;31mERRORE: Esegui lo script con sudo!\033[0m" >&2
    exit 1
fi

# 2. Verifica esistenza GPU
if [ ! -d "/sys/bus/pci/devices/$GPU_PCI" ]; then
    echo -e "\033[1;31mERRORE: Dispositivo GPU $GPU_PCI non trovato!\033[0m" >&2
    exit 1
fi

# 3. Verifica esistenza audio GPU (se specificato)
if [[ -n "$GPU_AUDIO_PCI" ]] && [[ ! -d "/sys/bus/pci/devices/$GPU_AUDIO_PCI" ]]; then
    echo -e "\033[1;33mATTENZIONE: Funzione audio GPU $GPU_AUDIO_PCI non trovata (disabilitata)\033[0m" >&2
    GPU_AUDIO_PCI=""
fi

# 4. Sgancio GPU da driver NVIDIA
echo -e "\033[1;33m> Sgancio GPU $GPU_PCI da driver attuale...\033[0m"
if [ -d "/sys/bus/pci/devices/$GPU_PCI/driver" ]; then
    echo "$GPU_PCI" | sudo tee "/sys/bus/pci/devices/$GPU_PCI/driver/unbind" >/dev/null 2>&1
    sleep 1
fi

# 5. Sgancio audio GPU (se presente)
if [[ -n "$GPU_AUDIO_PCI" ]]; then
    echo -e "\033[1;33m> Sgancio audio GPU $GPU_AUDIO_PCI...\033[0m"
    if [ -d "/sys/bus/pci/devices/$GPU_AUDIO_PCI/driver" ]; then
        echo "$GPU_AUDIO_PCI" | sudo tee "/sys/bus/pci/devices/$GPU_AUDIO_PCI/driver/unbind" >/dev/null 2>&1
        sleep 0.5
    fi
fi

# 6. Assegnazione a vfio-pci
echo -e "\033[1;33m> Assegnazione a vfio-pci...\033[0m"
echo "vfio-pci" | sudo tee "/sys/bus/pci/devices/$GPU_PCI/driver_override" >/dev/null

if [[ -n "$GPU_AUDIO_PCI" ]]; then
    echo "vfio-pci" | sudo tee "/sys/bus/pci/devices/$GPU_AUDIO_PCI/driver_override" >/dev/null
fi

# 7. Rilevazione dispositivi
echo -e "\033[1;33m> Rilevazione dispositivi...\033[0m"
echo "$GPU_PCI" | sudo tee "/sys/bus/pci/drivers_probe" >/dev/null

if [[ -n "$GPU_AUDIO_PCI" ]]; then
    echo "$GPU_AUDIO_PCI" | sudo tee "/sys/bus/pci/drivers_probe" >/dev/null
fi

# 8. Verifica finale
sleep 1
GPU_VENDOR="10de"  # NVIDIA
GPU_ID=$(lspci -n -s $GPU_PCI | awk -F'[: ]' '{print $5}')

if lspci -nnk -d $GPU_VENDOR:$GPU_ID | grep -q "vfio-pci"; then
    echo -e "\033[1;32mSUCCESSO: GPU pronta per passthrough!\033[0m"
    echo -e "Dispositivi associati a vfio-pci:"
    lspci -nnk -d $GPU_VENDOR:$GPU_ID | grep "vfio-pci" | awk '{print "  > " $0}'
else
    echo -e "\033[1;31mERRORE: Assegnazione vfio-pci fallita!\033[0m" >&2
    
    # Ripristino automatico
    echo -e "\033[1;36mRipristino automatico driver NVIDIA...\033[0m"
    echo "" | sudo tee "/sys/bus/pci/devices/$GPU_PCI/driver_override" >/dev/null
    
    if [[ -n "$GPU_AUDIO_PCI" ]]; then
        echo "" | sudo tee "/sys/bus/pci/devices/$GPU_AUDIO_PCI/driver_override" >/dev/null
    fi
    
    echo "$GPU_PCI" | sudo tee "/sys/bus/pci/drivers_probe" >/dev/null
    exit 1
fi