# ♻️ Ripristina tutto
sudo rm /etc/modprobe.d/blacklist-i915.conf
sudo rm /etc/modprobe.d/nvidia-drm.conf
sudo cp /etc/qemu_restore_backup/grub.bak /etc/default/grub

# 🔃 Rigenera
sudo update-initramfs -u
sudo update-grub

echo "[✔] Ripristino completato. Riavvia il sistema."
