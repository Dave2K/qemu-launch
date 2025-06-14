
#############
### SCSI ###
############
-object iothread,id=io1                                             # Oggetto I/O thread (gestore di I/O asincrono)
-device virtio-scsi-pci,id=scsi0,iothread=io1,num_queues=n          # Controller virtio-scsi con thread dedicato e multiqueue (n = numero vCPU)

-drive id=hd0,file=disk.qcow2,if=none,format=qcow2                  # Definizione disco virtuale
-device scsi-hd,drive=hd0,bus=scsi0.0                               # Disco collegato al bus SCSI del controller virtio-scsi sulla porta 0 (fino a 15 porte)


#################
### SATA AHCI ###
#################
-device ahci,id=ahci0                                                # Controller SATA AHCI (nativamente supportato da macOS)

-drive id=hd0,file=mac_disk.qcow2,if=none,format=qcow2               # Definizione disco virtuale
-device ide-hd,drive=hd0,bus=ahci0.0                                 # Disco collegato al controller AHCI sulla porta 0 (fino a 6 porte)


##################
### IDE / PATA ###
##################
# Drive definiti per il controller ide.0
-drive id=hd0,file=disk0.qcow2,if=none,format=qcow2       # Disco virtuale hd0
-drive id=hd1,file=disk1.qcow2,if=none,format=qcow2       # Disco virtuale hd1
# Controller IDE 1 (ide.0)
-device ide-hd,drive=hd0,bus=ide.0,unit=0                  # Disco hd0 collegato come master sul controller ide.0
-device ide-hd,drive=hd1,bus=ide.0,unit=1                  # Disco hd1 collegato come slave sul controller ide.0

# Drive definiti per il controller ide.1
-drive id=cd0,file=cdimage.iso,if=none,format=raw          # CD-ROM virtuale cd0
-drive id=fd0,file=floppy.img,if=none,format=raw           # Floppy virtuale fd0
# Controller IDE 2 (ide.1)
-device ide-cd,drive=cd0,bus=ide.1,unit=0                  # CD-ROM cd0 collegato come master sul controller ide.1
-device ide-floppy,drive=fd0,bus=ide.1,unit=1               # Floppy fd0 collegato come slave sul controller ide.1

############
### BIOS ###
############
# Firmware UEFI OVMF (Open Virtual Machine Firmware)
# - Entrambi i file devono essere in formato raw
# - OVMF_CODE.fd: firmware di sola lettura
-drive if=pflash,format=raw,readonly=on,file=OVMF_CODE.fd \
# - OVMF_VARS.fd: variabili di runtime del firmware, modificabile
-drive if=pflash,format=raw,file=OVMF_VARS.fd \
# - Se non si utilizza OVMF, si può usare il firmware BIOS tradizionale con:
# -drive if=pflash,format=raw,file=bios.bin