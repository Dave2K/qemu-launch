# IOMMU
sudo dmesg | grep IOMMU

# VIRTUALIZZAZIONE 
    Per Intel: sudo dmesg | grep VT-d
    Per AMD: sudo dmesg | grep AMD-Vi

# GRUPPI IOMMU E DEVICES ASSOICIATI
#!/bin/bash
for d in /sys/kernel/iommu_groups/*/devices/*; do
  n=${d#*/iommu_groups/*}; n=${n%%/*}
  printf 'IOMMU Group %s ' "$n"
  lspci -nns "${d##*/}"
done

# PATH OVMF dopo sudo apt install ovmf
ls /usr/share/OVMF

# HUGEPAGES
sudo apt install libhugetlbfs-bin

# PINNGING 
lscpu -e

# SMBIOS
dmidecode

# NVIDIA
nvidia-smi
