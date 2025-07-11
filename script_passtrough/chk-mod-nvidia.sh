# 1. Mostra i moduli NVIDIA attualmente caricati
sudo lsmod | grep -i nvidia

# 2. Mostra i processi che usano /dev/nvidia*
sudo lsof /dev/nvidia*

# 3. Cerca nei log kernel il caricamento dei moduli NVIDIA
sudo dmesg | grep -i nvidia

# 4. Verifica se i moduli NVIDIA sono inclusi nell'initramfs
sudo lsinitramfs /boot/initrd.img-$(uname -r) | grep -i nvidia

# 5. Mostra servizi attivi legati a NVIDIA (es. persistence daemon)
sudo systemctl list-units --type=service | grep -i nvidia
sudo systemctl status nvidia-persistenced

# 6. Trova chi richiama modprobe per i moduli NVIDIA
sudo grep -r nvidia /etc/modprobe.d/
sudo grep -r nvidia /usr/lib/modprobe.d/
sudo grep -r nvidia /etc/modules-load.d/
sudo grep -r nvidia /usr/lib/modules-load.d/

# 7. Verifica eventuali script initramfs che forzano i moduli NVIDIA
sudo grep -ri nvidia /etc/initramfs-tools/

# 8. Controlla se esiste il modulo NVIDIA nel sistema
sudo modinfo -n nvidia 2>/dev/null

# 9. Cerca riferimenti a NVIDIA nei file di systemd
sudo find /etc/systemd -type f -exec grep -i nvidia {} \; -print 2>/dev/null
