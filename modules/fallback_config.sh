# File: modules/fallback_config.sh
# Descrizione: Definisce valori di fallback e parametri predefiniti

VM_NAME="${VM_NAME:=QEMU_Manager}"
VM_NAME_SANITIZED="${VM_NAME// /_}"

VM_PLATFORM="${VM_PLATFORM:=WINDOWS}"

WORKSPACE_PATH="${WORKSPACE_PATH:=.}"
TEMP_PATH="${TEMP_PATH:-/tmp}"

LOG_PATH="${LOG_PATH:=${TEMP_PATH}/logs}"
LOG_FILE="${LOG_FILE:=${LOG_PATH}/${VM_NAME_SANITIZED}.log}"
LOG_LEVEL="${LOG_LEVEL:=debug}"

LOG_TO_CONSOLE="${LOG_TO_CONSOLE:=true}"

MACHINE_FEATURES="${MACHINE_FEATURES:=q35,accel=kvm}"
CPU_FEATURES="${CPU_FEATURES:=host}"

MEMORY_REQUEST="${MEMORY_REQUEST:=4G}"
SMP_CORES="${SMP_CORES:=2}"
SMP_THREADS="${SMP_THREADS:=2}"
SMP_SOCKETS="${SMP_SOCKETS:=1}"
CPU_PINNING_MODE="${CPU_PINNING_MODE:=off}"

DAEMONIZE_ENABLED=${DAEMONIZE_ENABLED:=false}

# VIRTIO_INSTALLED=${VIRTIO_INSTALLED:=false}
# VDAGENT_DEVICE=${VDAGENT_DEVICE:=true}
QEMU_WINDOW="${QEMU_WINDOW:=true}"  
VIRTIOFS_ENABLED="${VIRTIOFS_ENABLED:=false}"
VIRTIOFS_HOST_PATH="${VIRTIOFS_HOST_PATH:=${WORKSPACE_PATH}}"
VIRTIOFS_GUEST_TAG="${VIRTIOFS_GUEST_TAG:=Shared_Folder}"

# =============== SEZIONE STORAGE ===============
if ! declare -p STORAGE_DEVICES &>/dev/null; then
  declare -A STORAGE_DEVICES=()
fi
declare -gA STORAGE_TYPE_DEFAULTS=(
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

    ["sata/driver"]="ahci"
    ["sata/native"]="false"
    ["sata/cache"]="writeback"
    ["sata/aio"]="threads"
    ["sata/discard"]="ignore"
    ["sata/detect-zeroes"]="off"
    ["sata/enabled"]="true"
    ["sata/format"]="qcow2"
    ["sata/readonly"]="false"

    ["nvme/driver"]="nvme"
    ["nvme/queues"]="8"
    ["nvme/cache"]="none"
    ["nvme/aio"]="io_uring"
    ["nvme/discard"]="unmap"
    ["nvme/enabled"]="true"
    ["nvme/format"]="qcow2"
    ["nvme/readonly"]="false"
    
    ["virtio/driver"]="virtio-blk-pci"
    ["virtio/iothread"]="true"
    ["virtio/cache"]="writeback"
    ["virtio/enabled"]="true"
    ["virtio/format"]="qcow2"
    ["virtio/readonly"]="false"
    
    ["ide/driver"]="ide-hd"
    ["ide/cache"]="writethrough"
    ["ide/enabled"]="true"
    ["ide/format"]="qcow2"
    ["ide/readonly"]="false"
    
    ["ovmf-code/driver"]="pflash"
    ["ovmf-code/enabled"]="true"
    ["ovmf-code/format"]="raw"
    ["ovmf-code/readonly"]="true"

    ["ovmf-vars/driver"]="pflash"
    ["ovmf-vars/enabled"]="true"
    ["ovmf-vars/format"]="raw"
    ["ovmf-vars/readonly"]="false"

    ["cdrom/driver"]="ide-cd"
    ["cdrom/readonly"]="true"
    ["cdrom/enabled"]="true"
    ["cdrom/format"]="raw"

)


# Array per dispositivi finali (popolato da prepare_storage_arguments)
declare -A DEVICE_FINAL
DEVICE_FINAL_KEYS=()


SMP_ARGUMENTS="${SMP_CORES},threads=${SMP_THREADS},sockets=${SMP_SOCKETS}"

HUGEPAGES_ENABLED="${HUGEPAGES_ENABLED:=false}"
HUGEPAGES_PAGE_SIZE_KB="2048"
HUGEPAGES_PAGES_ALLOCATED=0
HUGEPAGES_ALLOCATION_SUCCESS=false
HUGEPAGES_ALLOC_TOLERANCE_PERCENT="${HUGEPAGES_ALLOC_TOLERANCE_PERCENT:-25}"
HUGEPAGES_ALLOC_PATHFILE="/proc/sys/vm/nr_hugepages"

MEMORY_ALLOCATED="$MEMORY_REQUEST"

     
SPICE_PORT="${SPICE_PORT:=5902}"
SPICE_PARAMS="port=$SPICE_PORT,disable-ticketing=on,addr=0.0.0.0"

QEMU_BIN_PATHFILE="${QEMU_BIN_PATHFILE:-qemu-system-x86_64}"
VIRTIOFSD_BIN_PATHFILE="${VIRTIOFSD_BIN_PATHFILE:-/usr/lib/qemu/virtiofsd}"

QEMU_PID_PATHFILE="${QEMU_PID_PATHFILE:=${TEMP_PATH}/${VM_NAME_SANITIZED}_qemu.pid}"
MONITOR_SOCKET_PATHFILE="${MONITOR_SOCKET_PATHFILE:=${TEMP_PATH}/${VM_NAME_SANITIZED}_monitor.sock}"
QMP_SOCKET_PATHFILE="${QMP_SOCKET_PATHFILE:=${TEMP_PATH}/${VM_NAME_SANITIZED}_qmp.sock}"

VIRTIOFSD_LOG_LEVEL="${VIRTIOFSD_LOG_LEVEL:=debug}"
VIRTIOFSD_SOCKET_PATHFILE="${VIRTIOFSD_SOCKET_PATHFILE:=${TEMP_PATH}/${VM_NAME_SANITIZED}_virtiofsd.sock}"
VIRTIOFSD_LOG_PATHFILE="${VIRTIOFSD_LOG_PATHFILE:=${LOG_PATH}/${VM_NAME_SANITIZED}_virtiofsd.log}"
VIRTIOFSD_DEVICE_OPTS="${VIRTIOFSD_DEVICE_OPTS:=vhost-user-fs-pci,queue-size=1024,tag=${VIRTIOFS_GUEST_TAG},chardev=char0}"
VIRTIOFSD_CHARDEV_OPTS="${VIRTIOFSD_CHARDEV_OPTS:=socket,id=char0,path=${VIRTIOFSD_SOCKET_PATHFILE}}"

TPM_ENABLED="${TPM_ENABLED:=false}"
SWTPM_PATH="${SWTPM_PATH:=/var/lib/swtpm/$VM_NAME_SANITIZED}" # qui funziona ! non si capisce perchè se cambio percorso non funziona !
# SWTPM_PATH="/var/lib/swtpm/$VM_NAME_SANITIZED" # qui non funziona ! 
SWTPM_SOCKET_PATHFILE="$SWTPM_PATH/swtpm-sock"
SWTPM_LOG_PATHFILE="$LOG_PATH/swtpm.log"
SWTPM_PID_PATHFILE="$SWTPM_PATH/swtpm.pid"

SUDO_CMD=$([[ "$REQUIRE_SUDO_FOR_QEMU" == true ]] && echo "sudo" || echo "")
