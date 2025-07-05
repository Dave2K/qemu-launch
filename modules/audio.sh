# File: modules/audio.sh

build_qemu_audio_args() {
    local -n args_ref=$1


    args_ref=(
        # virtio installato
        # -audiodev pa,id=snd0,out.frequency=48000,out.channels=2,in.frequency=48000,in.channels=2 \
        # -device virtio-snd-pci,audiodev=snd0

        # # SENZA virtio installato
        # -audiodev pa,id=snd0,out.frequency=48000,out.channels=2,in.frequency=48000,in.channels=2 \
        # -device ich9-intel-hda -device hda-duplex,audiodev=snd0

        # -device ich9-intel-hda  
        # -device hda-duplex,audiodev=pa
        # -audiodev pa,id=pa,server=unix:/run/user/$(id -u)/pulse/native,out.buffer-length=16384

        # -device ich9-intel-hda -device hda-duplex

        -audiodev alsa,id=audio0,out.frequency=44100,out.channels=2
        -device ich9-intel-hda
        -device hda-duplex,audiodev=audio0

    )
}
