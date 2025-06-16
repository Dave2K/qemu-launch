#!/bin/bash
# File: vm_config_windows.sh
# Descrizione: Configurazione avanzata con nuovo sistema storage

VM_NAME="Windows 11 Pro"
WORK_DIR="/My_Disk/QEMU-WorkSpace"
LOG_DIR="${WORK_DIR}/logs"

VM_SMP_CORES=4
VM_SMP_THREADS=2
VM_SMP_SOCKETS=1
VM_CPU_PINNING_MODE="auto"
VM_MEMORY_REQUEST="4G"

STORAGE_DIR="${WORK_DIR}/storage"

# Configurazione storage con nuovo sistema gerarchico
declare -A VM_STORAGE_DEVICES=(
    # OVMF (sempre readonly)
    ["ovmf_code"]="type=ovmf file=${STORAGE_DIR}/OVMF_CODE_4M.secboot.fd readonly order=10"
    ["ovmf_vars"]="type=ovmf file=${STORAGE_DIR}/OVMF_VARS_4M.ms.fd order=20"
    
    # Disco OS - SCSI con prestazioni massime
    ["os_disk"]="type=scsi file=${STORAGE_DIR}/scsi_windows_11_pro.qcow2 order=30"
    
    # ISO Installazione - CDROM
    ["Win11_24H2_Italian_x64"]="type=cdrom file=/My_Disk/ISO_Files/Win11_24H2_Italian_x64.iso order=25"
    
    # Driver VirtIO - CDROM
    ["virtio-win"]="type=cdrom file=/My_Disk/ISO_Files/virtio-win-0.1.271.iso order=26"
    
    # Disco Dati - NVMe ad alte prestazioni
    ["data_disk"]="type=nvme file=${STORAGE_DIR}/nvme_data_disk.qcow2 queues=16 order=40"
    
    # Disco Backup - SATA in modalità compatibilità
    ["backup_disk"]="type=sata file=${STORAGE_DIR}/sata_backup_disk.qcow2 native=true order=50"
)

# Modalità storage globale
STORAGE_MODE="performance"  # compatibility, balanced, performance

# ... resto della configurazione invariato ...