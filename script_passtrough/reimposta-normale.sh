#!/bin/bash
# RIPRISTINO CONFIGURAZIONE ORIGINALE

echo -e "\033[1;34m===== RIPRISTINO CONFIGURAZIONE GPU =====\033[0m"

# 1. Rimozione parametri IOMMU
sudo sed -i 's/ intel_iommu=on iommu=pt//g' /etc/default/grub
sudo update-grub

# 2. Rimozione configurazione vfio
sudo rm -f /etc/modprobe.d/vfio.conf
sudo rm -f /etc/modules-load.d/vfio.conf

# 3. Rimozione blacklist
sudo rm -f /etc/modprobe.d/blacklist-nvidia.conf

# 4. Aggiornamento initramfs
sudo update-initramfs -u

echo -e "\n\033[1;32mRIPRISTINO COMPLETATO! Riavvia il sistema con:\033[0m"
echo "sudo reboot"
echo -e "\033[1;33mDopo il riavvio, la GPU NVIDIA tornerà al driver normale\033[0m"
