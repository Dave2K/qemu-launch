#!/bin/bash
# CONFIGURAZIONE PERMANENTE PASSTHROUGH GPU

echo -e "\033[1;34m===== IMPOSTAZIONE PASSTHROUGH GPU =====\033[0m"

# 1. Abilitazione IOMMU nel kernel
sudo sed -i 's/GRUB_CMDLINE_LINUX_DEFAULT="[^"]*/& intel_iommu=on iommu=pt /' /etc/default/grub
sudo update-grub

# 2. Configurazione vfio-pci
echo "options vfio-pci ids=10de:1d10" | sudo tee /etc/modprobe.d/vfio.conf

# 3. Blacklist driver NVIDIA
echo -e "blacklist nouveau\nblacklist nvidia\nblacklist nvidia_drm\nblacklist nvidia_modeset" | sudo tee /etc/modprobe.d/blacklist-nvidia.conf

# 4. Caricamento automatico moduli VFIO
echo -e "vfio\nvfio_pci\nvfio_iommu_type1" | sudo tee /etc/modules-load.d/vfio.conf

# 5. Aggiornamento initramfs
sudo update-initramfs -u

echo -e "\n\033[1;32mCONFIGURAZIONE COMPLETATA! Riavvia il sistema con:\033[0m"
echo "sudo reboot"
echo -e "\033[1;33mDopo il riavvio, esegui: ./controlla-passthrough.sh\033[0m"
