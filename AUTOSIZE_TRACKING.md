# Tracciamento — Autosize SPICE / Remote Viewer

**Data aggiornamento:** 2026-12-25  
**Repository:** `Dave2K/qemu-launch`  
**Branch:** `fix/runtime-lifecycle-safety`  
**Stato:** problema aperto. Tre installazioni guest provate; autosize non risolto.

## 1. Obiettivo

Quando la finestra di Remote Viewer viene ridimensionata o massimizzata, la risoluzione del desktop guest deve adeguarsi automaticamente. Mouse, tastiera e finestre guest devono restare correttamente sincronizzati e utilizzabili.

## 2. Cronologia delle installazioni

### Prima installazione — Xubuntu (XFCE)

- Xubuntu era già un ambiente XFCE: proporre ora di installare XFCE o selezionare Xfce Session ripete una strada già tentata e non è una soluzione da riproporre.
- Connessione Remote Viewer tramite socket SPICE funzionante.
- `spice-vdagent` risultava installato nel guest.
- Autosize non funzionante.
- È stato provato il cambio manuale della risoluzione con `xrandr --output Virtual-1 --mode 1920x1080`; il cambio provocava perdita di sincronizzazione del mouse.
- La massimizzazione aveva inizialmente causato problemi di schermo/mouse/tastiera; dopo installazione di componenti guest alcuni blocchi non si ripresentavano, ma l'autosize restava assente.
- Non risulta acquisito un output diagnostico completo e conclusivo di `xrandr`, `xinput`, processi agente e sessione grafica.

### Seconda installazione — Lubuntu / Lubuntu Minimal

- Autosize ancora non funzionante.
- Dopo il resize: problemi di sincronizzazione del mouse.
- Segnalati anche problemi con massimizzazione/minimizzazione delle finestre interne.
- Lubuntu Minimal non includeva un browser; l'utente non vuole Snap e ha scelto Flatpak per Chromium.
- Questa installazione è stata abbandonata.

### Terza installazione — Ubuntu 26.04 Desktop (attuale)

- Ubuntu è installato nella VM QEMU e il problema autosize resta da risolvere.
- Non proporre una quarta reinstallazione.
- Non assumere che la sessione sia Wayland senza leggere `XDG_SESSION_TYPE` nel guest.
- Non assumere che aggiungere XFCE risolva: Xubuntu, già basato su XFCE, aveva lo stesso problema.

## 3. Verifica lato host QEMU

Verificati nel branch `fix/runtime-lifecycle-safety`:

- `ubuntu.conf`: `DISPLAY_REMOTE_VIEWER=true`, `VM_CLIPBOARD_ENABLED=true`, server SPICE su socket Unix.
- `modules/graphic.sh`: per Linux con Remote Viewer attivo genera `-vga qxl`, salvo override esplicito `VM_GRAPHIC_DEVICES`.
- `modules/qemu_arguments.sh`: con clipboard abilitato genera `virtio-serial-pci`, `spicevmc` e la porta `com.redhat.spice.0`.
- `launch.sh`: connette Remote Viewer al socket SPICE configurato.

Questa è una verifica del codice generatore, non una prova degli argomenti effettivamente passati al processo QEMU in esecuzione. Prima di dichiarare il lato host corretto in runtime, verificare la command line effettiva della VM e i device esposti.

## 4. Dati ancora mancanti

Non è stata ancora dimostrata la causa. Raccogliere una diagnosi completa nell'Ubuntu attuale, senza installare altri desktop e senza cambiare la configurazione QEMU:

1. Tipo di sessione grafica effettivo (X11/Wayland).
2. Processo agente SPICE della sessione utente e servizio daemon.
3. Presenza della porta `/dev/virtio-ports/com.redhat.spice.0`.
4. Controller video effettivo e modalità esposte dal guest.
5. Command line effettiva di QEMU, per confermare QXL, virtio-serial e spicevmc.
6. Versioni di QEMU, Remote Viewer e `spice-vdagent`.

## 5. Diagnostica guest da eseguire

Eseguire nell'Ubuntu attuale e riportare l'output completo:

```bash
echo "=== SESSIONE ==="
printf 'XDG_SESSION_TYPE=%s\nXDG_CURRENT_DESKTOP=%s\n' "$XDG_SESSION_TYPE" "$XDG_CURRENT_DESKTOP"

echo "=== SPICE AGENT ==="
dpkg-query -W spice-vdagent 2>&1
systemctl is-active spice-vdagentd
pgrep -a spice-vdagent || true

echo "=== PORTA VIRTIO ==="
ls -l /dev/virtio-ports/ 2>&1
ls -l /dev/virtio-ports/com.redhat.spice.0 2>&1

echo "=== VIDEO E RISOLUZIONI ==="
lspci -nnk | grep -A4 -Ei 'VGA|Display'
if [ "$XDG_SESSION_TYPE" = x11 ]; then xrandr --query; fi

echo "=== VERSIONI ==="
qemu-system-x86_64 --version 2>&1 | head -n 1
remote-viewer --version 2>&1 | head -n 1
```

## 6. Piano di diagnosi

1. Raccogliere prima i dati guest sopra.
2. Verificare dal lato host la command line del processo QEMU e i device effettivi.
3. Confrontare i dati e individuare il punto esatto in cui si interrompe il percorso resize: Remote Viewer/SPICE, canale virtio, spice-vdagent oppure server grafico guest.
4. Applicare una sola correzione mirata, senza reinstallare il sistema e senza introdurre workaround non dimostrati.
5. Ripetere resize in entrambe le direzioni, massimizzazione/ripristino, mouse, tastiera e clipboard.

## 7. Vincoli e decisioni

- Non reinstallare Ubuntu e non creare una quarta VM per tentativi.
- Non riproporre installazione XFCE: Xubuntu era già XFCE.
- Non cambiare socket Unix in TCP senza evidenza.
- Non modificare parametri QEMU già verificati senza prima controllare quelli effettivi a runtime.
- Non introdurre daemon Rust prima di aver identificato il punto di guasto.
- Nessun avvio/arresto della VM senza autorizzazione esplicita.
- Priorità esclusiva: risolvere autosize; il gestore multi-VM resta fuori ambito.
