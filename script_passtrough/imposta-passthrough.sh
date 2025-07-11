#!/bin/bash
# file: imposta-passthrough.sh
echo -e "\033[1;34m===== IMPOSTAZIONE PASSTHROUGH GPU =====\033[0m"

# 1. Verifica sudoers
if ! sudo -v; then
    echo -e "\033[1;31mERRORE: Esegui lo script con sudo!\033[0m" >&2
    exit 1
fi

GRUB_FILE="/etc/default/grub"
HOOK_PATH="/etc/initramfs-tools/scripts/init-bottom/zz-nvidia-removal"

# 2. Configurazione GRUB (gestione quote)
echo -e "\033[1;33m> Configurazione parametri GRUB...\033[0m"
CURRENT_CMDLINE=$(grep '^GRUB_CMDLINE_LINUX_DEFAULT=' "$GRUB_FILE" | cut -d= -f2- | tr -d '"'"'")

# Aggiunge parametri mancanti
if [[ ! "$CURRENT_CMDLINE" =~ (^|[[:space:]])intel_iommu=on($|[[:space:]]) ]]; then
    CURRENT_CMDLINE="$CURRENT_CMDLINE intel_iommu=on"
fi
if [[ ! "$CURRENT_CMDLINE" =~ (^|[[:space:]])iommu=pt($|[[:space:]]) ]]; then
    CURRENT_CMDLINE="$CURRENT_CMDLINE iommu=pt"
fi

# Formattazione corretta
CURRENT_CMDLINE=$(echo "$CURRENT_CMDLINE" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/[[:space:]]\+/ /g')
sudo sed -i "s|^GRUB_CMDLINE_LINUX_DEFAULT=.*|GRUB_CMDLINE_LINUX_DEFAULT=\"$CURRENT_CMDLINE\"|" "$GRUB_FILE"
sudo update-grub

# 3. Configurazione vfio-pci
echo -e "\033[1;33m> Configurazione driver vfio-pci...\033[0m"
echo "options vfio-pci ids=10de:1d10" | sudo tee /etc/modprobe.d/vfio.conf >/dev/null

# 4. Blacklist driver NVIDIA
echo -e "\033[1;33m> Blocco driver NVIDIA...\033[0m"
sudo tee /etc/modprobe.d/blacklist-nvidia.conf >/dev/null <<'EOF'
# Blacklist moduli NVIDIA
blacklist nouveau
blacklist nvidia
blacklist nvidia-drm
blacklist nvidia-modeset
blacklist nvidia-uvm
blacklist nvidia-nvlink

# Blocco caricamento permanente
install nvidia /bin/false
install nvidia-drm /bin/false
install nvidia-modeset /bin/false
install nvidia-uvm /bin/false
install nvidia-nvlink /bin/false
EOF

# 5. Caricamento automatico moduli
echo -e "\033[1;33m> Configurazione moduli kernel...\033[0m"
sudo tee /etc/modules-load.d/vfio.conf >/dev/null <<EOF
# Carica questi moduli all'avvio
vfio
vfio_pci
vfio_iommu_type1
EOF

# 6. Hook initramfs
echo -e "\033[1;33m> Creazione hook initramfs...\033[0m"
sudo mkdir -p "$(dirname "$HOOK_PATH")"
sudo tee "$HOOK_PATH" >/dev/null <<'EOF'
#!/bin/sh
PREREQ=""
prereqs() { echo "$PREREQ"; }
case $1 in
    prereqs) prereqs; exit 0;;
esac

# Rimuove tutti i moduli NVIDIA residui
for module in nvidia nvidia_drm nvidia_modeset nvidia_uvm nvidia-nvlink; do
    if [ -d /sys/module/"$module" ]; then
        echo "Rimuovo modulo: $module"
        modprobe -r "$module" 2>/dev/null
    fi
done
EOF
sudo chmod +x "$HOOK_PATH"

# 7. Aggiornamento initramfs
echo -e "\033[1;33m> Aggiornamento initramfs...\033[0m"
sudo update-initramfs -u

# 8. Controllo finale
echo -e "\n\033[1;34m===== VERIFICA FINALE =====\033[0m"
echo -e "Parametri GRUB: \033[1;36m$(grep GRUB_CMDLINE_LINUX_DEFAULT $GRUB_FILE)\033[0m"
echo -e "Moduli bloccati: \033[1;36m$(grep -v '^#' /etc/modprobe.d/blacklist-nvidia.conf | grep -v '^$')\033[0m"
echo -e "Percorso hook: \033[1;36m$HOOK_PATH\033[0m"

echo -e "\n\033[1;32mConfigurazione completata! Riavvia il sistema.\033[0m"