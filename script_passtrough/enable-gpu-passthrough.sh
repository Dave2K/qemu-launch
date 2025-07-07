#!/bin/bash
# Abilita passthrough GPU NVIDIA per Windows VM

# Configurazione dispositivo (adatta al tuo hardware)
GPU_PCI_ID="0000:02:00.0"
GPU_VENDOR_ID="10de"
GPU_DEVICE_ID="1d10"

# Carica moduli kernel necessari
sudo modprobe vfio-pci
sudo modprobe vfio_iommu_type1

# Rimuovi driver NVIDIA
if [ -d "/sys/bus/pci/devices/$GPU_PCI_ID/driver" ]; then
    echo "Sganciando GPU da driver NVIDIA..."
    sudo bash -c "echo $GPU_PCI_ID > /sys/bus/pci/devices/$GPU_PCI_ID/driver/unbind"
fi

# Assegna dispositivo a vfio-pci
echo "Assegnando GPU a vfio-pci..."
sudo bash -c "echo $GPU_VENDOR_ID $GPU_DEVICE_ID > /sys/bus/pci/drivers/vfio-pci/new_id"
sudo bash -c "echo $GPU_PCI_ID > /sys/bus/pci/drivers/vfio-pci/bind"

# Verifica
echo -e "\n\033[1;32mSTATO ATTUALE:\033[0m"
lspci -nnk -s $GPU_PCI_ID | grep "Kernel driver in use"
echo "Passthrough abilitato! Avvia ora la VM Windows"
