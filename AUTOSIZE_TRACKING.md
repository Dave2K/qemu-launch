# Tracciamento — Autosize SPICE / Remote Viewer

**Data aggiornamento:** 2026-12-24  
**Repository:** `Dave2K/qemu-launch`  
**Branch di lavoro:** `fix/phase1-stabilization`  
**Stato:** problema ancora aperto; nessuna modifica applicativa proposta in questo documento.

## 1. Problema

Nella VM Xubuntu avviata con QEMU, Remote Viewer si collega correttamente al server SPICE tramite socket Unix e funziona quando la finestra non è massimizzata.

Il ridimensionamento automatico della risoluzione del guest (**autosize**) non funziona. In precedenza, massimizzando Remote Viewer si verificavano anche blocco del mouse, schermo nero e tastiera non funzionante. Dopo l'installazione di componenti nel guest questi blocchi non si sono più ripresentati, ma l'autosize continua a non funzionare.

**Obiettivo:** ottenere il ridimensionamento automatico della risoluzione del desktop guest quando si ridimensiona o massimizza la finestra di Remote Viewer.

## 2. Configurazione attuale rilevante

File `xubuntu.conf`:

```bash
VM_NAME="Xubuntu"
VM_OS_TYPE="LINUX"
QEMU_DAEMONIZE=true
QEMU_NODEFAULTS=true
DISPLAY_SPICEAPP=false
DISPLAY_REMOTE_VIEWER=true
VM_CLIPBOARD_ENABLED=true
SPICE_SOCKET_PATHFILE="/run/user/1000/qemu/VM-Xubuntu/spice.sock"
SPICE_PARAMS="unix=on,addr=${SPICE_SOCKET_PATHFILE},disable-ticketing=on,seamless-migration=on"
```

Componenti QEMU generati dal progetto:

- Video: `-vga qxl`.
- Bus seriale: `-device virtio-serial-pci,id=virtio-serial0`.
- Canale agente SPICE:
  `-chardev spicevmc,id=vdagent,name=vdagent`.
- Porta agente:
  `-device virtserialport,chardev=vdagent,name=com.redhat.spice.0`.
- Server SPICE: socket Unix definito da `SPICE_PARAMS`.
- `launch.sh` attende il socket e avvia Remote Viewer con URI `spice+unix:///run/user/1000/qemu/VM-Xubuntu/spice.sock`.

## 3. Verifiche e risultati riportati

- Connessione Remote Viewer tramite socket Unix: funzionante.
- Remote Viewer non massimizzato: funzionamento regolare.
- Guest Xubuntu: il componente `spice-vdagent` risulta presente, secondo quanto verificato dall'utente.
- Dopo l'installazione dei componenti guest: non si ripresentano i precedenti blocchi in massimizzazione.
- Autosize: **non funzionante**.
- Non è stato acquisito un output conclusivo di `xrandr --query`.
- Non è stata accertata in modo conclusivo la sessione grafica effettiva (X11 oppure Wayland) né l'attività dell'agente nella sessione utente.

## 4. Parametri SPICE già confrontati

La configurazione del progetto è funzionalmente equivalente, per il canale agente, a quella che usa:

- `-vga qxl`
- `-device virtio-serial-pci`
- `-chardev spicevmc,id=spicechannel0,name=vdagent`
- `-device virtserialport,chardev=spicechannel0,name=com.redhat.spice.0`

L'identificativo `vdagent` oppure `spicechannel0` è un nome interno: non cambia il funzionamento se il riferimento è coerente.

La differenza `-spice port=5930,...` rispetto a `-spice unix=on,addr=...` riguarda il trasporto (TCP contro socket Unix), non la presenza del server SPICE. Non c'è al momento una ragione dimostrata per passare a TCP.

## 5. Ipotesi ancora da verificare

L'autosize richiede che l'agente SPICE nella sessione grafica guest riceva e applichi gli eventi di ridimensionamento, con supporto del server grafico (ad esempio X11/RandR).

Possibili punti da verificare, senza considerarli diagnosi già confermate:

1. Agente SPICE di sistema e agente della sessione utente effettivamente attivi.
2. Sessione grafica X11 o Wayland e supporto del relativo desktop.
3. Rilevamento e applicazione delle modalità di risoluzione da parte del server grafico.
4. Compatibilità specifica tra desktop environment, QXL e versione di `spice-vdagent`.

## 6. Prossima prova consigliata

Se si decide di cambiare distribuzione guest, prima prova consigliata:

**Debian 13 con GNOME avviato in sessione Xorg.**

È una prova comparativa, non una soluzione già verificata. Mantenere invariati QEMU, QXL, canale SPICE agent e trasporto socket Unix, così da isolare la variabile desktop/distribuzione.

Non modificare ulteriormente i parametri QEMU alla cieca e non sostituire il socket Unix con TCP senza una necessità concreta.

## 7. Commit applicati in precedenza

- `da5fac90674b5be0682f28b1d193b010de69e916` — `Use Unix SPICE socket for Xubuntu`
- `6f24dfc0e4b3d6f5c9fbe99e4e85eb1e9fa30647` — `Support Unix SPICE sockets in Remote Viewer`
- `bad986026f13d724d4056c91b0ed68bc7cd23da5` — `Use VM-Xubuntu directory for SPICE socket`

---

**Punto di ripartenza:** risolvere l'autosize del guest. La connessione SPICE tramite socket Unix è già funzionante; il problema residuo è il ridimensionamento della risoluzione dentro Xubuntu.
