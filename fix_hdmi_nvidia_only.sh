# 📁 Crea backup sicuro
sudo mkdir -p /etc/qemu_restore_backup
sudo cp /etc/default/grub /etc/qemu_restore_backup/grub.bak
sudo cp /etc/modprobe.d/blacklist-i915.conf /etc/qemu_restore_backup/blacklist-i915.conf.bak 2>/dev/null || true

# 🛑 Disattiva i915
echo "blacklist i915" | sudo tee /etc/modprobe.d/blacklist-i915.conf

# 🎯 Abilita modeset su NVIDIA
echo "options nvidia-drm modeset=1" | sudo tee /etc/modprobe.d/nvidia-drm.conf

# ⚙️ Modifica GRUB
sudo sed -i 's/GRUB_CMDLINE_LINUX_DEFAULT="/GRUB_CMDLINE_LINUX_DEFAULT="i915.modeset=0 nvidia-drm.modeset=1 /' /etc/default/grub

# 🔃 Aggiorna sistema
sudo update-initramfs -u
sudo update-grub

echo "[✔] Modifica completata. Riavvia il sistema."
