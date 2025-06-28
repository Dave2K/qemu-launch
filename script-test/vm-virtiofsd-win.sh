#!/bin/bash
# test-win.sh

set -e

# --- Configurazione essenziale ---
VIRTIOFSD_SOCKET_PATHFILE="/tmp/vhostqemu.sock"
VIRTIOFSD_BIN_PATHFILE="/usr/lib/qemu/virtiofsd"
QEMU_BIN_PATHFILE="qemu-system-x86_64"
WORKSPACE_PATH="$PWD"
VIRTIOFS_HOST_PATH="$WORKSPACE_PATH/../shared"
VIRTIOFS_GUEST_TAG="Shared_Folder"

# File OVMF
OVMF_CODE="$WORKSPACE_PATH/../storage/OVMF_CODE_4M.secboot.fd"
OVMF_VARS="$WORKSPACE_PATH/../storage/OVMF_VARS_4M.ms.fd"

# Disco SCSI
VM_OS_DISK_PATHFILE="$WORKSPACE_PATH/../storage/scsi_windows_11_pro.qcow2"

# --- Funzioni ---
cleanup() {
    echo "Pulizia in corso ..."
    # Termina virtiofsd
    if [ -n "$VIRTIOFSD_PID" ] && ps -p $VIRTIOFSD_PID > /dev/null; then
        sudo kill -TERM $VIRTIOFSD_PID
        echo "Virtiofsd terminato"
    fi
    
    # Rimuovi il socket
    sudo rm -f "$VIRTIOFSD_SOCKET_PATHFILE"
    echo "Socket rimosso"
}

fix_permissions() {
    # Correzione permessi OVMF
    sudo chmod a+r "$OVMF_CODE" 2>/dev/null || true
    sudo chmod a+rw "$OVMF_VARS" 2>/dev/null || true
    
    # Correzione permessi cartella lavoro
    sudo chmod a+rx "$VIRTIOFS_HOST_PATH" 2>/dev/null || true
    
    # Correzione permessi disco
    sudo chmod a+rw "$VM_OS_DISK_PATHFILE" 2>/dev/null || true
}

start_virtiofsd() {
    echo "Avvio virtiofsd ..."
    # Pulisci socket precedente
    sudo rm -f "$VIRTIOFSD_SOCKET_PATHFILE"
    
    # Crea directory socket con permessi corretti
    sudo mkdir -p "$VIRTIOFS_HOST_PATH"
    sudo chmod 1777 "$VIRTIOFS_HOST_PATH"
    
    # Avvia virtiofsd con permessi completi
    sudo "$VIRTIOFSD_BIN_PATHFILE" \
        --shared-dir="$VIRTIOFS_HOST_PATH" \
        --socket-path="$VIRTIOFSD_SOCKET_PATHFILE" \
        --cache=auto \
        --thread-pool-size=4 \
        --log-level=debug \
        --sandbox none \
        --allow-direct-io \
        --writeback &
    
    VIRTIOFSD_PID=$!
    
    # Attesa creazione socket
    for i in {1..10}; do
        if [ -S "$VIRTIOFSD_SOCKET_PATHFILE" ]; then
            # Imposta permessi completi
            sudo chmod a+rwx "$VIRTIOFSD_SOCKET_PATHFILE"
            break
        fi
        sleep 0.5
        echo -n "."
    done
    echo ""
    
    if [ ! -S "$VIRTIOFSD_SOCKET_PATHFILE" ]; then
        log_error "ERRORE: Socket non creato" >&2
        die
    fi
    
    # Imposta proprietà socket a utente corrente
    sudo chown $USER: "$VIRTIOFSD_SOCKET_PATHFILE"
    
    echo "Socket creato: $VIRTIOFSD_SOCKET_PATHFILE (PID virtiofsd: $VIRTIOFSD_PID)"
    echo "Permessi socket: $(stat -c "%A %U %G" "$VIRTIOFSD_SOCKET_PATHFILE")"
}

start_qemu() {
    echo "Avvio QEMU ..."
    "$QEMU_BIN_PATHFILE" \
        -machine q35,accel=kvm \
        -cpu host \
        -smp 4 \
        -m 4G \
        -drive file="$OVMF_CODE",format=raw,if=pflash,readonly=on \
        -drive file="$OVMF_VARS",format=raw,if=pflash \
        -drive file="$VM_OS_DISK_PATHFILE",format=qcow2,if=none,id=scsi_disk,cache=writeback,discard=unmap,aio=io_uring,detect-zeroes=unmap \
        -device virtio-vga \
        -display gtk \
        -object memory-backend-memfd,id=mem,size=4G,share=on \
        -numa node,memdev=mem \
        -chardev socket,id=char0,path="$VIRTIOFSD_SOCKET_PATHFILE" \
        -device vhost-user-fs-pci,queue-size=1024,tag="$VIRTIOFS_GUEST_TAG",chardev=char0 \
        -object iothread,id=scsi_io \
        -device virtio-scsi-pci,id=scsi,num_queues=4,iothread=scsi_io \
        -device scsi-hd,drive=scsi_disk,bus=scsi.0 \
        -boot menu=on 
}

# --- Esecuzione principale ---
trap cleanup EXIT

# Controllo e correzione automatica permessi
fix_permissions

start_virtiofsd
start_qemu

echo "QEMU terminato"