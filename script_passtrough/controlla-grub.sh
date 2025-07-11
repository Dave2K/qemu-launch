#!/bin/bash
# file: controlla-grub.sh

# Controlla la configurazione di GRUB per il passthrough della GPU

echo -e "\033[1;34m===== VERIFICA CONFIGURAZIONE GRUB =====\033[0m"
echo "Linea GRUB_CMDLINE_LINUX_DEFAULT:"
grep "^GRUB_CMDLINE_LINUX_DEFAULT=" /etc/default/grub

echo -e "\nValore attuale:"
grep "^GRUB_CMDLINE_LINUX_DEFAULT=" /etc/default/grub | cut -d'"' -f2