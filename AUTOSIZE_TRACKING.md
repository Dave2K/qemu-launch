# Tracciamento — Autosize SPICE / Remote Viewer

**Data aggiornamento:** 2026-12-25  
**Repository:** `Dave2K/qemu-launch`  
**Branch di lavoro:** `fix/runtime-lifecycle-safety`  
**Sistema guest attuale:** Ubuntu 26.04 Desktop  
**Stato:** diagnosi host completata; sessione grafica guest incompatibile da sostituire.

## 1. Obiettivo

Ridimensionando o massimizzando la finestra di Remote Viewer, la risoluzione del desktop guest deve adeguarsi automaticamente alla dimensione della finestra.

## 2. Diagnosi verificata

La configurazione QEMU del progetto prevede già i componenti necessari per SPICE autosize:

- `ubuntu.conf`: `DISPLAY_REMOTE_VIEWER=true` e `VM_CLIPBOARD_ENABLED=true`.
- `modules/graphic.sh`: per guest Linux con Remote Viewer attivo genera `-vga qxl`.
- `modules/qemu_arguments.sh`: con clipboard abilitato genera `virtio-serial-pci`, il canale `spicevmc` e la porta `com.redhat.spice.0`.
- `SPICE_PARAMS`: server SPICE su socket Unix, collegato da Remote Viewer.

La sessione Ubuntu Desktop 26.04 basata su GNOME è esclusivamente Wayland. Il pacchetto Linux standard `spice-vdagent` è documentato come agente di sessione X11: la funzione di regolazione automatica della risoluzione opera sulla sessione X11. Installare il pacchetto nel guest Wayland non rende disponibile il supporto X11 mancante.

## 3. Decisione tecnica

Non modificare inutilmente i parametri QEMU già corretti e non reinstallare Ubuntu.

La strada da verificare è installare nell'Ubuntu esistente un desktop X11 compatibile, ad esempio Xfce, e accedere alla sessione **Xfce (X11)**. In quella sessione verificare l'avvio dell'agente SPICE e la presenza di:

`/dev/virtio-ports/com.redhat.spice.0`

Il passaggio a Xfce è una modifica del desktop guest, non una reinstallazione del sistema operativo.

## 4. Procedura guest da completare

1. Installare Xfce e il supporto Xorg nel guest Ubuntu.
2. Installare/verificare `spice-vdagent`.
3. Terminare la sessione e selezionare **Xfce Session** dalla schermata di accesso.
4. Verificare che `echo "$XDG_SESSION_TYPE"` restituisca `x11`.
5. Verificare processo `spice-vdagent`, servizio `spice-vdagentd` e porta virtio.
6. Provare resize, massimizzazione e ripristino di Remote Viewer; verificare anche mouse, tastiera e clipboard.

## 5. Comandi diagnostici guest

```bash
echo "SESSION_TYPE=$XDG_SESSION_TYPE"
echo "DESKTOP=$XDG_CURRENT_DESKTOP"
ls -l /dev/virtio-ports/com.redhat.spice.0
pgrep -a spice-vdagent
systemctl is-active spice-vdagentd
xrandr --query
```

Eseguire `xrandr` nella sessione X11.

## 6. Criteri di completamento

- Sessione guest X11 attiva.
- Porta SPICE agent presente.
- Agente di sessione e daemon attivi.
- Resize automatico verificato in entrambe le direzioni (finestra più grande e più piccola).
- Mouse, tastiera e clipboard funzionanti.

## 7. Vincoli

- Non reinstallare Ubuntu.
- Non cambiare trasporto SPICE/socket Unix senza evidenza.
- Non introdurre daemon Rust o workaround aggiuntivi prima di aver provato la sessione X11 standard.
- Non avviare o arrestare VM senza autorizzazione esplicita.
