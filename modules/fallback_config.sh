# File: modules/fallback_config.sh
# Descrizione: Definisce valori di fallback e parametri predefiniti con valori dinamici tipo-specifici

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
VM_SMP_CORES="${VM_SMP_CORES:=1}"
VM_SMP_THREADS="${VM_SMP_THREADS:=1}"
VM_SMP_SOCKETS="${VM_SMP_SOCKETS:=1}"
VM_CPU_PINNING_MODE="${VM_CPU_PINNING_MODE:=off}"

QEMU_DAEMONIZE=${QEMU_DAEMONIZE:=false}

QEMU_WINDOW="${QEMU_WINDOW:=true}"  
VIRTIOFS_ENABLED="${VIRTIOFS_ENABLED:=false}"
VIRTIOFS_HOST_PATH="${VIRTIOFS_HOST_PATH:=${WORKSPACE_PATH}}"
VIRTIOFS_GUEST_TAG="${VIRTIOFS_GUEST_TAG:=Shared_Folder}"

# =============== SEZIONE STORAGE AVANZATA ===============
if ! declare -p VM_STORAGE_DEVICES &>/dev/null; then
  declare -A VM_STORAGE_DEVICES=()
fi

declare -gA VM_STORAGE_TYPE_DEFAULTS=(
  # ============= PROFILO DEFAULT (massima compatibilità) =============

  # ============= OVMF-CODE =============
  ["ovmf-code/default/driver"]="pflash"
  ["ovmf-code/default/format"]="raw"
  ["ovmf-code/default/readonly"]="true"
  ["ovmf-code/default/file"]=""
  ["ovmf-code/default/order"]=""

  # ============= OVMF-VARS =============
  ["ovmf-vars/default/driver"]="pflash"
  ["ovmf-vars/default/format"]="raw"
  ["ovmf-vars/default/file"]=""
  ["ovmf-vars/default/order"]=""
  
  # ============= SCSI - DEFAULT =============
  ["scsi/default/driver"]="virtio-scsi-pci"
  ["scsi/default/format"]="qcow2"
  ["scsi/default/cache"]="writeback"
  ["scsi/default/aio"]="threads"
  ["scsi/default/discard"]="unmap"
  ["scsi/default/detect-zeroes"]="off"
  ["scsi/default/queues"]="4"
  ["scsi/default/iothread"]="false"
  ["scsi/default/file"]=""
  ["scsi/default/order"]=""

  # ============= SCSI - PERFORMANCE =============
  ["scsi/performance/queues"]="8"
  ["scsi/performance/cache"]="none"
  ["scsi/performance/aio"]="io_uring"
  
  # NVMe
  ["nvme/default/driver"]="nvme"
  ["nvme/default/format"]="qcow2"
  ["nvme/default/cache"]="writeback"
  ["nvme/default/max_ioqpairs"]="8"
  
  # SATA
  ["sata/default/driver"]="ahci"
  ["sata/default/format"]="qcow2"
  ["sata/default/cache"]="writeback"
  ["sata/default/ports"]="6"
  
  # VirtIO
  ["virtio/default/driver"]="virtio-blk-pci"
  ["virtio/default/format"]="qcow2"
  ["virtio/default/cache"]="writeback"
  ["virtio/default/queues"]="2"
  
  # IDE
  ["ide/default/driver"]="ide-hd"
  ["ide/default/format"]="qcow2"
  ["ide/default/cache"]="writethrough"
  
  # CDROM
  ["cdrom/default/driver"]="ide-cd"
  ["cdrom/default/format"]="raw"
  ["cdrom/default/readonly"]="true"
  
  # ============= PROFILO PERFORMANCE =============
  ["scsi/performance/queues"]="8"
  ["scsi/performance/cache"]="none"
  ["scsi/performance/aio"]="io_uring"
  ["scsi/performance/iothread"]="true"

  ["nvme/performance/max_ioqpairs"]="16"
  ["nvme/performance/cache"]="none"
  ["nvme/performance/aio"]="io_uring"
  
  ["virtio/performance/queues"]="4"
  ["virtio/performance/cache"]="none"
  ["virtio/performance/aio"]="io_uring"
)

# Array per dispositivi finali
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
VIRTIOFSD_SOCKET_PATHFILE="${VIRTIOFSD_SOCKET_PATHFILE:=${WORKSPACE_TEMP_PATH}/${VM_NAME_SANITIZED}_virtiofsd.socket}"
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

VM_HAS_VIRTIO=${VM_HAS_VIRTIO:=false}
GRAPHIC_AUTORESIZE=${GRAPHIC_AUTORESIZE:=false}