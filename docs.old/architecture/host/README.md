# Integrazione con l'host Linux

> Stato della specifica: PROPOSED.\n> Stato implementazione target Python: NOT_IMPLEMENTED.

## Responsabilità

Rilevare capacità host e applicare le operazioni necessarie per eseguire QEMU in modo controllato. Separare il rilevamento (read-only) dalle modifiche al sistema.

## Ambiti individuati

- OS e versione supportati.
- CPU, virtualizzazione hardware e KVM.
- Gruppo KVM e privilegi.
- Moduli kernel e permessi dei device.
- IOMMU, gruppi IOMMU e VFIO.
- HugePages e CPU pinning.
- USB e permessi dei dispositivi.
- Dipendenze binarie e pacchetti.

## Regole di sicurezza

- Preferire API di sistema e accesso diretto ai file di stato quando appropriato; usare subprocess solo per strumenti esterni necessari.
- Ogni operazione privilegiata deve essere identificata, motivata e limitata al comando/risorsa necessari.
- Non usare `shell=True` per concatenare comandi o dati di configurazione.
- Non modificare GRUB, moduli kernel, udev o configurazioni host senza un'azione esplicita, conferma e piano di rollback.
- Il rilevamento non deve modificare il sistema.
- Errori di permesso devono produrre istruzioni precise; non elevare automaticamente l'intero launcher.
- Documentare le differenze tra distribuzioni supportate.

## Passthrough

Gli script in `script_passtrough/` sono parte dell'inventario funzionale ma richiedono una valutazione di sicurezza dedicata. Prima di portarli nel motore principale, specificare prerequisiti, file modificati, backup, rollback e modalità di recupero.

## Criteri di accettazione

Test read-only su host non privilegiato; test con comandi simulati per operazioni privilegiate; test manuali documentati per KVM, USB e VFIO. Nessun test automatico deve alterare il bootloader o i driver dell'host.
