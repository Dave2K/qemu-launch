# File: modules/audio.sh

build_qemu_audio_args() {
    local -n args_ref=$1


    args_ref=(
        ## bisogna installare i driver su windows di ac97
        # -device AC97,audiodev=win_audio
        # -audiodev alsa,id=win_audio,out.buffer-length=100,timer-period=1000,out.mixing-engine=off
  
        # -audiodev pa,id=pa0,server=/run/user/1000/pulse/native 
        # -device virtio-snd-pci,audiodev=pa0 

        # -audiodev pa,id=snd0,out.frequency=44100,out.channels=2,out.buffer-length=100
        # -device ich9-intel-hda -device hda-output,audiodev=snd0

        -device ich9-intel-hda
        -device hda-micro,audiodev=hda
        -audiodev pa,id=hda,server=unix:/run/user/1000/pulse/native
    )
}
