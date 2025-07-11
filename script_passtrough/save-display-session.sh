#!/bin/bash
# file: save-display-session.sh

# Salva lo stato della sessione grafica corrente
echo -e "\033[1;34m===== SALVATAGGIO SESSIONE GRAFICA =====\033[0m"

# 1. Ottieni l'ID della sessione grafica corrente
SESSION_ID=$(loginctl list-sessions | grep $(whoami) | grep tty | awk '{print $1}')

# 2. Salva l'ID in un file temporaneo
echo $SESSION_ID > /tmp/gpu-passthrough-session.id

# 3. Salva il display manager in uso
DISPLAY_MANAGER=$(systemctl list-units --type=service | grep -E 'sddm|gdm|lightdm' | awk '{print $1}')
echo $DISPLAY_MANAGER > /tmp/gpu-passthrough-display-manager

echo -e "\033[1;32mStato sessione salvato! (SESSION_ID: $SESSION_ID, DISPLAY_MANAGER: $DISPLAY_MANAGER)\033[0m"
