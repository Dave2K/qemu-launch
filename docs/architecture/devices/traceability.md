# Tracciabilità — Dispositivi

> Baseline da verificare.

| Requisito | Sorgente Bash da ispezionare | Elemento preciso da estrarre | Destinazione Python | Verifica richiesta | Stato |
|---|---|---|---|---|---|
| DEV-001 | `modules/vm_device.sh` | modello, ID, accessori e validazioni | `devices/models.py` | unicità e relazioni | UNVERIFIED |
| DEV-002 | `modules/device/drive.sh` | backend, drive e opzioni | `devices/storage/drive.py` | snapshot + QEMU | UNVERIFIED |
| DEV-003 | `modules/device/nvme.sh` | controller, namespace, seriali | `devices/storage/nvme.py` | multi-controller/namespace | UNVERIFIED |
| DEV-004 | `modules/device/sata.sh` | controller e drive | `devices/storage/sata.py` | configurazioni multiple | UNVERIFIED |
| DEV-005 | `modules/device/scsi.sh` | controller e drive | `devices/storage/scsi.py` | configurazioni multiple | UNVERIFIED |
| DEV-006 | `modules/device/virtioblk.sh` | backend e opzioni virtio-blk | `devices/storage/virtio_blk.py` | snapshot + QEMU | UNVERIFIED |
| DEV-007 | `modules/device/network.sh` | backend, MAC e rete | `devices/network.py` | MAC e argomenti | UNVERIFIED |
| DEV-008 | `modules/device/usb.sh` | controller, selezione e hotplug | `devices/usb.py`, QMP | attach/detach reale | UNVERIFIED |
| DEV-009 | `modules/audio.sh`, `modules/graphic.sh`, `modules/input.sh` | profili e parametri | `devices/audio.py`, `graphics.py`, `input.py` | snapshot per profilo | UNVERIFIED |

## Da tracciare

Estrarre tutte le funzioni e le opzioni, gli ID generati, l'ordine di emissione, le dipendenze tra controller e device, i default e gli errori. Verificare anche i device configurati ma disabilitati e le combinazioni non valide.
