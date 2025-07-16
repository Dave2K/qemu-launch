#!/bin/bash
# file: disable-gpu-passthrough-for-vm.sh

# ===== CONFIGURAZIONE =====
GPU_PCI="0000:02:00.0"
# ==========================

echo -e "\033[1;34m===== DISABILITAZIONE PASSTHROUGH GPU =====\033[0m"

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

# 3. Verifica se già assegnato a NVIDIA
echo -e "\033[1;33m> Controllo stato GPU...\033[0m"
if lspci -nnk -s $GPU_PCI | grep -qi "nvidia"; then
    echo -e "\033[1;32m  GPU già assegnata al driver NVIDIA. Nessuna azione necessaria.\033[0m"
    exit 0
fi

# 4. Sgancio da vfio-pci
echo -e "\033[1;33m> Sgancio GPU da vfio-pci...\033[0m"
if [[ -d "/sys/bus/pci/drivers/vfio-pci/$GPU_PCI" ]]; then
    if ! timeout 5s bash -c "echo '$GPU_PCI' > '/sys/bus/pci/drivers/vfio-pci/unbind'"; then
        echo -e "\033[1;31mERRORE: Timeout durante lo sgancio!\033[0m" >&2
    else
        echo -e "\033[1;32m  Sgancio completato\033[0m"
    fi
    sleep 1
else
    echo -e "\033[1;33m  La GPU non è legata a vfio-pci, procedo comunque\033[0m"
fi

# 5. Reset driver_override
echo -e "\033[1;33m> Ripristino configurazione driver...\033[0m"
echo "" > "/sys/bus/pci/devices/$GPU_PCI/driver_override" || {
    echo -e "\033[1;31mERRORE: Impossibile resettare driver_override!\033[0m" >&2
    exit 1
}

# 6. Riavvio bus PCI
echo -e "\033[1;33m> Riavvio bus PCI...\033[0m"
echo "1" > "/sys/bus/pci/devices/$GPU_PCI/remove" || echo -e "\033[1;31m  ERRORE: Impossibile rimuovere dispositivo!\033[0m" >&2
sleep 1
echo "1" > "/sys/bus/pci/rescan" || echo -e "\033[1;31m  ERRORE: Impossibile rescannare bus PCI!\033[0m" >&2
sleep 2

# 7. Verifica ripristino
echo -e "\033[1;33m> Verifica ripristino driver NVIDIA...\033[0m"
if lspci -nnk -s $GPU_PCI | grep -qi "nvidia"; then
    echo -e "\033[1;32mSUCCESSO: GPU ripristinata correttamente!\033[0m"
    echo -e "\033[1;33mEsegui 'nvidia-smi' per verificare lo stato\033[0m"
else
    echo -e "\033[1;31mERRORE: Ripristino GPU fallito!\033[0m" >&2
    echo "Soluzioni possibili:"
    echo "1. Riavvia il sistema"
    echo "2. Prova manualmente:"
    echo "   echo '1' > /sys/bus/pci/rescan"
    echo "3. Verifica errori kernel con: dmesg | tail -n 20"
    exit 1
fi
