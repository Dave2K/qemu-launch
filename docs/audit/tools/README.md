# Audit strumenti e interfacce runtime

Sorgenti: `tools.sh`, `tools_utils.sh`.

## Ricognizione corrente

- [Strumenti runtime correnti](tools-runtime-current.md): menu, USB, monitor, shutdown, terminazione e diagnostica.

## Funzionalità da tracciare

- Menu principale e navigazione.
- Menu USB, rilevamento dispositivi, permessi, hotplug e retry.
- Shutdown guest e terminazione QEMU.
- Lettura del monitor QEMU.
- Parametri, uptime, CPU, memoria, storage, rete, audio/video, SPICE e TPM.
- Ripristino/focus finestra viewer.

## Attività

- [ ] Separare rendering/menu da casi d'uso.
- [ ] Identificare tutti i comandi HMP/QMP o le utility usate.
- [ ] Documentare parsing delle risposte e dipendenza dal testo.
- [ ] Tracciare timeout, retry e fallimenti di connessione.
- [ ] Documentare permessi USB e privilegi.
- [ ] Definire API di dominio per la futura CLI/TUI.
- [ ] Definire test non interattivi per ogni flusso.

## Vincolo

L'interfaccia futura non deve possedere processi QEMU, costruire argomenti o gestire direttamente il lifecycle: deve invocare servizi applicativi.
