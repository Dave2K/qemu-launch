##############################
### CONFIGURAZIONE STORAGE ###
##############################
# Sintassi generale:
["nome_dispositivo"]="tipo=valore file=percorso [attributi]"

# Attributi disponibili:
#   order=N          : Ordine di boot (1=primo)
#   enabled=true/false: Abilita/disabilita dispositivo
#   readonly=on/off  : Disco in sola lettura
#   format=qcow2/raw : Formato immagine disco
#   cache=writeback  : Politica cache
#   driver=virtio    : Driver guest (virtio/sata/ide/scsi)
#   media=cdrom      : Per dispositivi CD/DVD

# Esempi pratici:
["firmware"]="type=ovmf file=/path/firmware.fd readonly order=1"
["sistema"]="type=sata file=/path/os.qcow2 driver=sata order=2"
["dati"]="type=raw file=/path/data.img format=raw driver=virtio order=3"
["cd_driver"]="type=cdrom file=/path/drivers.iso media=cdrom order=4"


##############################
### CONFIGURAZIONE GRAFICA ###
############################## 
# Variabili principali:
VM_GRAPHIC_DRIVER_MODE="balanced"   # Modalità driver
VM_DISPLAY_MODE="local"              # Tipo display
VM_GRAPHIC_DEVICE="virtio-vga"       # Dispositivo video

# Modalità driver (VM_GRAPHIC_DRIVER_MODE):
#   compatibility: Massima compatibilità (QXL + USB input)
#   performance  : Miglior prestazioni (VirtIO GPU + input moderni)
#   balanced     : Compromesso ottimale (default)

# Tipi display (VM_DISPLAY_MODE):
#   local  : Solo finestra locale
#   remote : Solo connessione remota (SPICE)
#   both   : Finestra locale + SPICE
#   none   : Nessun output (headless)

# Dispositivi video supportati (VM_GRAPHIC_DEVICE):
#   qxl           : Compatibilità massima
#   virtio-vga    : Balanced (default)
#   virtio-gpu-pci: Performance migliore

# Esempi configurazione:
# Configurazione massima compatibilità (Windows XP)
VM_GRAPHIC_DRIVER_MODE="compatibility"
VM_DISPLAY_MODE="local"
VM_GRAPHIC_DEVICE="qxl"

# Configurazione performance (Windows 11)
VM_GRAPHIC_DRIVER_MODE="performance"
VM_DISPLAY_MODE="remote"
VM_GRAPHIC_DEVICE="virtio-gpu-pci"

# Configurazione bilanciata (default)
VM_GRAPHIC_DRIVER_MODE="balanced"
VM_DISPLAY_MODE="both"
VM_GRAPHIC_DEVICE="virtio-vga"


###############################
### CONFIGURAZIONE AVANZATA ###
############################### 
# Per cambiare porta SPICE:
SPICE_PORT=5900

# Per abilitare il boot menu:
QEMU_BOOT_MENU_TIMEOUT=true

# Per disabilitare completamente la grafica:
VM_DISPLAY_MODE="none"

# Per forzare input USB legacy:
VM_GRAPHIC_DRIVER_MODE="compatibility"

# Per usare driver SATA invece di VirtIO:
GUEST_STORAGE_DRIVER="sata"

