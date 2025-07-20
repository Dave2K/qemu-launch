#!/bin/bash

echo ">> Verifica driver NVIDIA in uso:"
/usr/bin/lspci -nnk | grep -A 3 -i 'nvidia'

echo ""
echo ">> Verifica moduli NVIDIA caricati nel kernel:"
lsmod | grep -i nvidia

echo ""
echo ">> Verifica bind driver nel sysfs:"
echo "Device 02:00.0:"
driver=$(readlink -f /sys/bus/pci/devices/0000:02:00.0/driver 2>/dev/null || echo "none")
echo "$driver"

if [[ "$driver" == *"vfio-pci"* ]]; then
  echo "✅ GPU NVIDIA pronta per il passthrough (vfio-pci)"
  exit 0
elif [[ "$driver" == *"nvidia"* ]]; then
  echo "❌ GPU NVIDIA è ancora gestita dall’host (driver nvidia)"
  exit 1
else
  echo "⚠️ Driver GPU NVIDIA non identificato o diverso"
  exit 2
fi
