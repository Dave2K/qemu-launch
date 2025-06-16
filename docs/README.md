# per vedere se windows ha virtuio ballon attivo 
Get-PnpDevice -FriendlyName '*balloon*' | Where-Object { $_.Status -eq 'OK' }




# ---------------------------------------------
# Montare usb "a caldo"
# ---------------------------------------------
# da terminale (montaggio)
lsusb
Bus 001 Device 008: ID 346d:5678 USB Disk 2.0
sudo chmod 666 /dev/bus/usb/001/008
device_add usb-host,hostbus=1,hostaddr=8
device_add usb-host,hostbus=1,hostaddr=4
# da monitor
info usb
  Device 1.1, Port 1, Speed 480 Mb/s, Product QEMU USB Tablet
  Device 1.2, Port 2, Speed 480 Mb/s, Product QEMU USB Keyboard
  Device 1.3, Port 3, Speed 480 Mb/s, Product Disk 2.0
(qemu) 
# rimuovere fisicamente usb
device_del usb-1.3 

# QMP 
# indenta json
socat - UNIX-CONNECT:/tmp/Windows_11_Pro_qmp.sock | jq .

{ "execute": "qmp_capabilities" }
{ "execute": "query-status" }
{ "execute": "query-machines", "arguments": { "compat-props": true } }





# ---------------------------------------------
# Sezione: Logging (vm_config_windows.sh)
# ---------------------------------------------

# Abilita/disabilita il logging su file e console.
#   Valori:
#     true  → attiva il modulo di logging
#     false → disabilita completamente il logging
SCRIPT_LOG_ENABLED=true

# Directory in cui scrivere i file di log.
#   - Se l’utente specifica un percorso (es. /var/log/vm_tests), i log verranno scritti lì.
#   - Se lasciato vuoto (""), verrà applicato il default interno (WORKSPACE_PATH/logs o /tmp/logs).
LOG_PATH=""

# Livello di dettaglio del logging:
#   debug → stampa tutti i messaggi (debug, info, warn, error)
#   info  → esclude solo i messaggi di debug
#   warn  → mostra solo warn ed error
#   error → mostra solo gli errori
SCRIPT_LOG_LEVEL="debug"


#####################################


# Try install X-11
sudo apt install x11-apps -y

# then test it with:
xeyes

sudo apt install x11-xserver-utils -y
sudo apt install qemu-system-gui

# No permission to access the display
xhost +

# Updating permissions
sudo chmod 666 /dev/kvm