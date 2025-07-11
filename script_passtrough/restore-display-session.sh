#!/bin/bash
# file: restore-display-session.sh

# Ripristina la sessione grafica
echo -e "\033[1;34m===== RIPRISTINO SESSIONE GRAFICA =====\033[0m"

# 1. Carica l'ID della sessione
SESSION_ID=$(cat /tmp/gpu-passthrough-session.id 2>/dev/null)

# 2. Carica il display manager
DISPLAY_MANAGER=$(cat /tmp/gpu-passthrough-display-manager 2>/dev/null)

# 3. Riavvia il display manager
if [ -n "$DISPLAY_MANAGER" ]; then
    echo "Riavvio $DISPLAY_MANAGER..."
    sudo systemctl restart $DISPLAY_MANAGER
fi

# 4. Ripristina la sessione utente
if [ -n "$SESSION_ID" ]; then
    echo "Ripristino sessione $SESSION_ID..."
    loginctl activate $SESSION_ID
fi

echo -e "\033[1;32mSessione grafica ripristinata!\033[0m"
