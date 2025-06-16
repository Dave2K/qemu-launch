# File: modules/fallback_config.sh
# Descrizione: Definisce valori di fallback e parametri predefiniti

VM_NAME="${VM_NAME:=QEMU_Manager}"
VM_NAME_SANITIZED="${VM_NAME// /_}"

VM_PLATFORM="${VM_PLATFORM:=WINDOWS}"

WORKSPACE_PATH="${WORKSPACE_PATH:=.}"
WORKSPACE_TEMP_PATH="${WORKSPACE_TEMP_PATH:-/tmp}"

SCRIPT_LOG_PATHFILE="${SCRIPT_LOG_PATHFILE:=${LOG_PATH}/${VM_NAME_SANITIZED}_script.log}"
SCRIPT_LOG_LEVEL="${SCRIPT_LOG_LEVEL:=debug}"
SCRIPT_LOG_TO_CONSOLE="${SCRIPT_LOG_TO_CONSOLE:=true}"

VM_MACHINE_FEATURES="${VM_MACHINE_FEATURES:=q35,accel=kvm}"
VM_CPU_FEATURES="${VM_CPU_FEATURES:=host}"

VM_MEMORY_REQUEST="${VM_MEMORY_REQUEST:=4G}"
VM_SMP_CORES="${VM_SMP_CORES:=2}"
VM_SMP_THREADS="${VM_SMP_THREADS:=2}"
VM_SMP_SOCKETS="${VM_SMP_SOCKETS:=1}"
VM_CPU_PINNING_MODE="${VM_CPU_PINNING_MODE:=off}"

QEMU_DAEMONIZE=${QEMU_DAEMONIZE:=false}

QEMU_WINDOW="${QEMU_WINDOW:=true}"  
VIRTIOFS_ENABLED="${VIRTIOFS_ENABLED:=false}"
VIRTIOFS_HOST_PATH="${VIRTIOFS_HOST_PATH:=${WORKSPACE_PATH}}"
VIRTIOFS_GUEST_TAG="${VIRTIOFS_GUEST_TAG:=Shared_Folder}"

# =============== SEZIONE STORAGE ===============
if ! declare -p VM_STORAGE_DEVICES &>/dev/null; then
  declare -A VM_STORAGE_DEVICES=()
fi
declare -gA VM_STORAGE_TYPE_DEFAULTS=(
    # Driver e parametri predefiniti per tipo dispositivo
    ["scsi/driver"]="virtio-scsi-pci"
    ["scsi/iothread"]="true"
    ["scsi/queues"]="4"
    ["scsi/cache"]="writeback"
    ["scsi/aio"]="io_uring"
    ["scsi/discard"]="unmap"
    ["scsi/enabled"]="true"
    ["scsi/format"]="qcow2"
    ["scsi/readonly"]="false"
    ["scsi/no-check"]="false"
    

    ["sata/driver"]="ahci"
    ["sata/native"]="false"
    ["sata/cache"]="writeback"
    ["sata/aio"]="threads"
    ["sata/discard"]="ignore"
    ["sata/detect-zeroes"]="off"
    ["sata/enabled"]="true"
    ["sata/format"]="qcow2"
    ["sata/readonly"]="false"
    ["sata/no-check"]="false"
 
    ["nvme/driver"]="nvme"
    ["nvme/cache"]="none"
    ["nvme/aio"]="io_uring"
    ["nvme/discard"]="unmap"
    ["nvme/enabled"]="true"
    ["nvme/format"]="qcow2"
    ["nvme/readonly"]="false"
    ["nvme/max_ioqpairs"]="8"
    ["nvme/no-check"]="false"
    
    ["virtio/driver"]="virtio-blk-pci"
    ["virtio/iothread"]="true"
    ["virtio/cache"]="writeback"
    ["virtio/enabled"]="true"
    ["virtio/format"]="qcow2"
    ["virtio/readonly"]="false"
    ["virtio/no-check"]="false"
    
    ["ide/driver"]="ide-hd"
    ["ide/cache"]="writethrough"
    ["ide/enabled"]="true"
    ["ide/format"]="qcow2"
    ["ide/readonly"]="false"
    ["ide/no-check"]="false"
    
    ["ovmf-code/driver"]="pflash"
    ["ovmf-code/enabled"]="true"
    ["ovmf-code/format"]="raw"
    ["ovmf-code/readonly"]="true"
    ["ovmf-code/no-check"]="false"
 
    ["ovmf-vars/driver"]="pflash"
    ["ovmf-vars/enabled"]="true"
    ["ovmf-vars/format"]="raw"
    ["ovmf-vars/readonly"]="false"
    ["ovmf-vars/no-check"]="false"
 
    ["cdrom/driver"]="ide-cd"
    ["cdrom/readonly"]="true"
    ["cdrom/enabled"]="true"
    ["cdrom/format"]="raw"
    ["cdrom/no-check"]="false"
 
)
# Array per dispositivi finali (popolato da prepare_storage_arguments)
declare -A VM_STORAGE_FINAL
VM_STORAGE_FINAL_KEYS=()


VM_SMP_ARGUMENTS="${VM_SMP_CORES},threads=${VM_SMP_THREADS},sockets=${VM_SMP_SOCKETS}"

HUGEPAGES_ENABLED="${HUGEPAGES_ENABLED:=false}"
HUGEPAGES_PAGE_SIZE_KB="2048"
HUGEPAGES_PAGES_ALLOCATED=0
HUGEPAGES_ALLOCATION_SUCCESS=false
HUGEPAGES_ALLOC_TOLERANCE_PERCENT="${HUGEPAGES_ALLOC_TOLERANCE_PERCENT:-25}"
HUGEPAGES_ALLOC_PATHFILE="/proc/sys/vm/nr_hugepages"

VM_MEMORY_ALLOCATED="$VM_MEMORY_REQUEST"

     
SPICE_PORT="${SPICE_PORT:=5902}"
SPICE_PARAMS="port=$SPICE_PORT,disable-ticketing=on,addr=0.0.0.0"

QEMU_BIN_PATHFILE="${QEMU_BIN_PATHFILE:-qemu-system-x86_64}"
VIRTIOFSD_BIN_PATHFILE="${VIRTIOFSD_BIN_PATHFILE:-/usr/lib/qemu/virtiofsd}"

QEMU_PID_PATHFILE="${QEMU_PID_PATHFILE:=${WORKSPACE_TEMP_PATH}/${VM_NAME_SANITIZED}_qemu.pid}"
QEMU_LOG_PATHFILE="${QEMU_LOG_PATHFILE:=${LOG_PATH}/${VM_NAME_SANITIZED}_qemu.log}"
QEMU_LOG_STDOUTERR_PATHFILE="${QEMU_LOG_STDOUTERR_PATHFILE:=${LOG_PATH}/${VM_NAME_SANITIZED}_qemu_stdouterr.log}"

QEMU_MONITOR_SOCKET_PATHFILE="${QEMU_MONITOR_SOCKET_PATHFILE:=${WORKSPACE_TEMP_PATH}/${VM_NAME_SANITIZED}_qemu_monitor.socket}"
QEMU_QMP_SOCKET_PATHFILE="${QEMU_QMP_SOCKET_PATHFILE:=${WORKSPACE_TEMP_PATH}/${VM_NAME_SANITIZED}_qemu_qmp.socket}"

VIRTIOFSD_LOG_LEVEL="${VIRTIOFSD_LOG_LEVEL:=debug}"
VIRTIOFSD_SOCKET_PATHFILE="${VIRTIOFSD_SOCKET_PATHFILE:=${WORKSPACE_TEMP_PATH}/${VM_NAME_SANITIZED}_virtiofsd.pid}"
VIRTIOFSD_LOG_PATHFILE="${VIRTIOFSD_LOG_PATHFILE:=${LOG_PATH}/${VM_NAME_SANITIZED}_virtiofsd.log}"
VIRTIOFSD_DEVICE_OPTS="${VIRTIOFSD_DEVICE_OPTS:=vhost-user-fs-pci,queue-size=1024,tag=${VIRTIOFS_GUEST_TAG},chardev=char0}"
VIRTIOFSD_CHARDEV_OPTS="${VIRTIOFSD_CHARDEV_OPTS:=socket,id=char0,path=${VIRTIOFSD_SOCKET_PATHFILE}}"

SWTPM_ENABLED="${SWTPM_ENABLED:=false}"
SWTPM_SOCKET_PATHFILE="${SWTPM_SOCKET_PATHFILE:=${WORKSPACE_TEMP_PATH}/${VM_NAME_SANITIZED}_swtpm.socket}"
SWTPM_PID_PATHFILE="${SWTPM_PID_PATHFILE:=${WORKSPACE_TEMP_PATH}/${VM_NAME_SANITIZED}_swtpm.pid}"
SWTPM_LOG_PATHFILE="${SWTPM_LOG_PATHFILE:=${LOG_PATH}/${VM_NAME_SANITIZED}_swtpm.log}"

SUDO_CMD=$([[ "$QEMU_REQUIRE_SUDO" == true ]] && echo "sudo" || echo "")
QEMU_NODEFAULTS=${QEMU_NODEFAULTS:=false}
DISPLAY_SPICEAPP=${DISPLAY_SPICEAPP:=false}
QEMU_LOG_ENABLED=${QEMU_LOG_ENABLED:=true}

XHCI_QEMU_USB_ID="xhci_qemu_usb"
XHCI_NEC_USB_ID=xhci_nec_usb

# da implementare
VM_HAS_VIRTIO=${VM_HAS_VIRTIO:=false}
GRAPHIC_AUTORESIZE=${GRAPHIC_AUTORESIZE:=false}
