# File: modules/host_info.sh
# Descrizione: Rileva informazioni sull'hardware e sul sistema operativo dell'host,
#              utili per il supporto a virtualizzazione e passthrough.

# Popola un array associativo con le info relative al passthrough hardware
function detect_host_info() {
    # Inizializza l'array HOST_INFO
    declare -gA HOST_INFO
    
    # CPU virtualization support
    if grep -qE 'vmx' /proc/cpuinfo; then
        HOST_INFO["cpu_vendor"]="intel"
        HOST_INFO["cpu_virtualization"]="vmx"
    elif grep -qE 'svm' /proc/cpuinfo; then
        HOST_INFO["cpu_vendor"]="amd"
        HOST_INFO["cpu_virtualization"]="svm"
    else
        HOST_INFO["cpu_vendor"]="unknown"
        HOST_INFO["cpu_virtualization"]="absent"
    fi

    # Kernel boot parameters
    HOST_INFO["kernel_cmdline"]="$(cat /proc/cmdline)"
    case "${HOST_INFO[kernel_cmdline]}" in
        *intel_iommu=on*|*iommu=on*|*iommu=pt*|*amd_iommu=on*)
            HOST_INFO["iommu_enabled"]="yes"
            ;;
        *)
            HOST_INFO["iommu_enabled"]="no"
            ;;
    esac

    # dmesg check
    if sudo -n true 2>/dev/null; then
        # HOST_INFO["iommu_dmesg"]="$(sudo dmesg | grep -Ei 'iommu|vt-d|amd-vi|dmar' | tail -n 50-Ei \"iommu|vt-d|amd-vi|dmar\"')"
        HOST_INFO["iommu_dmesg"]="$(sudo dmesg | grep -Ei 'iommu|vt-d|amd-vi|dmar' | tail -n 50)"
    fi

    # Fallback: rilevamento da dmesg
    if [[ "${HOST_INFO[iommu_enabled]}" == "no" ]] && grep -qEi 'iommu|vt-d|dmar|amd-vi' <<< "${HOST_INFO[iommu_dmesg]}"; then
        HOST_INFO["iommu_enabled"]="detected_via_dmesg"
    fi

    # IOMMU groups
    if [ -d /sys/kernel/iommu_groups ]; then
        HOST_INFO["iommu_groups_detected"]="yes"
        HOST_INFO["iommu_groups_count"]="$(find /sys/kernel/iommu_groups/ -type l | wc -l)"
    else
        HOST_INFO["iommu_groups_detected"]="no"
    fi

    # Kernel modules
    HOST_INFO["kvm_modules"]="$(lsmod | grep -E 'kvm|kvm_intel|kvm_amd' || true)"
    HOST_INFO["vfio_modules"]="$(lsmod | grep -E 'vfio' || true)"

    HOST_INFO["kernel_version"]=$(uname -r)

    # OS detection (nome, versione, famiglia)
    if [[ -r /etc/os-release ]]; then
        . /etc/os-release

        HOST_INFO["os_name"]="${NAME:-Unknown}"
        HOST_INFO["os_version"]="${VERSION_ID:-Unknown}"

        # if [[ "$ID" =~ debian|ubuntu || "$ID_LIKE" =~ debian ]]; then
        if [[ "$ID" =~ debian|ubuntu ]]; then
            HOST_INFO["os_family"]="debian"
        elif [[ "$ID" =~ arch ]]; then
            HOST_INFO["os_family"]="arch"
        else
            HOST_INFO["os_family"]="other"
        fi
        HOST_INFO["os_codename"]="${VERSION_CODENAME:-Unknown}"
    else
        HOST_INFO["os_name"]="Unknown"
        HOST_INFO["os_version"]="Unknown"
        HOST_INFO["os_family"]="Unknown"
    fi
}

function is_cpu_virtualization_supported() {
    [[ "${HOST_INFO[cpu_virtualization]}" == "vmx" || "${HOST_INFO[cpu_virtualization]}" == "svm" ]]
}

function is_iommu_enabled() {
    [[ "${HOST_INFO[iommu_enabled]}" == "yes" || "${HOST_INFO[iommu_enabled]}" == "detected_via_dmesg" ]]
}

function is_iommu_groups_present() {
    [[ "${HOST_INFO[iommu_groups_detected]}" == "yes" ]]
}

function is_kvm_loaded() {
    [[ -n "${HOST_INFO[kvm_modules]}" ]]
}

function is_vfio_loaded() {
    [[ -n "${HOST_INFO[vfio_modules]}" ]]
}

function get_os_name() {
    echo "${HOST_INFO[os_name]}"
}

function get_os_version() {
    echo "${HOST_INFO[os_version]}"
}

function get_os_family() {
    echo "${HOST_INFO[os_family]}"
}

function get_os_codename() {
    echo "${HOST_INFO[os_codename]}"
}

function is_os_supported() {
    [[ "${HOST_INFO[os_family]}" == "debian" || "${HOST_INFO[os_family]}" == "arch" ]]
}
