###### lista usb da device
for dev in /sys/bus/usb/devices/*; do
  [[ -f $dev/idVendor ]] && \
  echo "$(cat $dev/idVendor):$(cat $dev/idProduct) - $(cat $dev/product 2>/dev/null)"
done
######

###### Unisce desciione dev e descizione lsusb
#!/bin/bash

declare -A lsusb_map

# Costruisce mappa da lsusb (vendorid:productid -> descrizione)
while read -r line; do
    id=$(echo "$line" | awk '{print $6}')
    desc=$(echo "$line" | cut -d ' ' -f 7-)
    lsusb_map["$id"]="$desc"
done < <(lsusb)

# Scorri i dispositivi sysfs e stampa le info combinate
for dev in /sys/bus/usb/devices/*; do
    [[ -f "$dev/idVendor" && -f "$dev/idProduct" ]] || continue

    vendorid=$(cat "$dev/idVendor")
    productid=$(cat "$dev/idProduct")
    product_sysfs=$(cat "$dev/product" 2>/dev/null || echo "N/A")
    id_full="${vendorid}:${productid}"
    lsusb_desc="${lsusb_map[$id_full]:-N/D}"

    printf "%-25s | %-40s | %s\n" "$product_sysfs" "$lsusb_desc" "$id_full"
done
######

-device VGA                # standard VGA compatibile
-device qxl                # scheda video usata con SPICE
-device virtio-gpu-pci     # accelerazione grafica, moderna
-device vmware-svga        # emula SVGA II (VMware)

-display sdl              # finestra SDL classica
-display gtk              # frontend GTK (moderno)
-display none             # nessuna finestra (headless)
-display spice-app        # client Spice nativo
-display vnc=:1           # server VNC sulla porta 5901

