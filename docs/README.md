# Documentazione qemu-launch

## Documentazione tecnica esistente

- [Bus e object QEMU](bus_object.md)
- [Comandi vari](comandi_vari.md)
- [Drive QEMU](drive.md)
- [NVMe QEMU](nvme.md)

## Architettura e migrazione Python

La documentazione della futura architettura e del piano di migrazione è raccolta in [architecture/README.md](architecture/README.md).

- [Architettura target](architecture/README.md)
- [Inventario repository corrente](architecture/migration/current-inventory.md)
- [Matrice di parità funzionale](architecture/migration/functional-parity.md)
- [Piano di migrazione](architecture/migration/README.md)
- [Registro decisioni](architecture/migration/decisions.md)
- [Tracciabilità generale](architecture/traceability.md)

## Audit della repository Bash

Prima di implementare il motore Python, l'attuale repository viene analizzata e documentata in [audit/README.md](audit/README.md).

- [Piano operativo dell'audit](audit/plan.md)
- [Mappa iniziale dei sorgenti](audit/source-map.md)
- [Inventari e modelli](audit/inventories/README.md)
- [Prima scheda di launch.sh](audit/entrypoint/launch.sh.md)

L'audit è una fase preliminare: la struttura e i registri sono stati creati, ma le voci non ancora verificate restano TODO/UNVERIFIED. Non indicano che la migrazione Python sia iniziata o che la parità funzionale sia stata dimostrata.
