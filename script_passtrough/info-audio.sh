#!/bin/bash

# 1. Informazioni PCI Audio
echo "==================== PCI AUDIO DEVICES ===================="
lspci -vnn | grep -i audio -A 12

# 2. Driver ALSA e Codec
echo -e "\n\n==================== ALSA DRIVER & CODEC ===================="
cat /proc/asound/card*/codec\#* > /tmp/alsa_codecs.txt
cat /tmp/alsa_codecs.txt
rm /tmp/alsa_codecs.txt

# 3. Configurazione PulseAudio/PipeWire attiva
echo -e "\n\n==================== PULSEAUDIO/PIPEWIRE STATE ===================="
pactl info
pactl list sinks
pactl list sink-inputs

# 4. Buffer e Latenze Audio
echo -e "\n\n==================== AUDIO BUFFERS ===================="
grep -H '' /sys/class/sound/card*/pcm*p/sub0/*buffer* /sys/class/sound/card*/pcm*p/sub0/*latency*

# 5. Connessioni HDMI
echo -e "\n\n==================== HDMI CONNECTIONS ===================="
xrandr --verbose | grep -A 10 HDMI | grep -E "connected|Audio"

# 6. Processi Audio in Tempo Reale
echo -e "\n\n==================== AUDIO PROCESSES ===================="
ps aux | grep -E "pulse|pipewire|wireplumb|als"

# 7. Dmesg (ultimi 50 righe relative ad audio)
echo -e "\n\n==================== KERNEL DMESG (AUDIO) ===================="
dmesg | grep -i snd | tail -n 50

# 8. Moduli Kernel Caricati
echo -e "\n\n==================== LOADED KERNEL MODULES ===================="
lsmod | grep -E "snd|hda|audio"

# 9. Parametri GRUB Attuali
echo -e "\n\n==================== CURRENT GRUB PARAMETERS ===================="
cat /proc/cmdline

# 10. Stato IRQ Audio
echo -e "\n\n==================== AUDIO IRQ STATUS ===================="
grep -H . /proc/irq/*/snd_hda_intel 2>/dev/null