#!/bin/bash
# Ripristina GPU NVIDIA per uso host

GPU_PCI_ID="0000:02:00.0"

# Sgancia da vfio-pci
if [ -d "/sys/bus/pci/drivers/vfio-pci/$GPU_PCI_ID" ]; then
    echo "Sganciando GPU da vfio-pci..."
    sudo bash -c "echo $GPU_PCI_ID > /sys/bus/pci/drivers/vfio-pci/unbind"
fi

# Riassegna a driver NVIDIA
echo "Riassegnando GPU a driver NVIDIA..."
sudo bash -c "echo 1 > /sys/bus/pci/devices/$GPU_PCI_ID/remove"
sudo bash -c "echo 1 > /sys/bus/pci/rescan"

# Attendi riconoscimento
sleep 2

# Verifica
echo -e "\n\033[1;32mSTATO ATTUALE:\033[0m"
lspci -nnk -s $GPU_PCI_ID | grep "Kernel driver in use"
echo "GPU ripristinata per l'host!"

