# Tracciamento — Autosize SPICE / Remote Viewer

**Data aggiornamento:** 2026-12-24  
**Repository:** `Dave2K/qemu-launch`  
**Branch di lavoro:** `fix/runtime-lifecycle-safety`  
**Stato:** attività corrente; problema ancora aperto.

## 1. Priorità corrente

La prossima attività del progetto è risolvere l'autosize della VM **Xubuntu**.

L'obiettivo è ottenere l'aggiornamento automatico della risoluzione del desktop guest quando la finestra di Remote Viewer viene ridimensionata o massimizzata.

Non iniziare in parallelo il gestore multi-VM: resta un'implementazione futura documentata in `docs/future-implementations.md`.

## 2. Problema

Nella VM Xubuntu avviata con QEMU, Remote Viewer si collega correttamente al server SPICE tramite socket Unix e funziona quando la finestra non è massimizzata.

Il ridimensionamento automatico della risoluzione del guest (**autosize**) non funziona. In precedenza, massimizzando Remote Viewer si verificavano anche blocco del mouse, schermo nero e tastiera non funzionante. Dopo l'installazione di componenti nel guest questi blocchi non si sono più ripresentati, ma l'autosize continua a non funzionare.

## 3. Configurazione attuale rilevante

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

## 4. Verifiche e risultati riportati

- Connessione Remote Viewer tramite socket Unix: funzionante.
- Remote Viewer non massimizzato: funzionamento regolare.
- Guest Xubuntu: il componente `spice-vdagent` risulta presente, secondo quanto verificato dall'utente.
- Dopo l'installazione dei componenti guest: non si ripresentano i precedenti blocchi in massimizzazione.
- Autosize: **non funzionante**.
- Non è stato acquisito un output conclusivo di `xrandr --query`.
- Non è stata accertata in modo conclusivo la sessione grafica effettiva (X11 oppure Wayland) né l'attività dell'agente nella sessione utente.

## 5. Ipotesi da verificare

L'autosize richiede che l'agente SPICE nella sessione grafica guest riceva e applichi gli eventi di ridimensionamento, con supporto del server grafico.

Verificare, senza considerare le ipotesi come diagnosi già confermate:

1. Agente SPICE di sistema e agente della sessione utente effettivamente attivi.
2. Tipo di sessione grafica X11 o Wayland.
3. Rilevamento e applicazione delle modalità di risoluzione da parte del server grafico (incluso `xrandr --query` quando applicabile).
4. Compatibilità tra Xubuntu/XFCE, QXL, SPICE e versione di `spice-vdagent`.

## 6. Piano di lavoro

1. Raccogliere nel guest Xubuntu le informazioni mancanti: sessione grafica, processi e servizi SPICE agent, dispositivi video e output di `xrandr`.
2. Verificare il percorso completo degli eventi resize da Remote Viewer al guest.
3. Correggere prima la configurazione o il componente responsabile, se la causa è identificabile.
4. Se XFCE non gestisce correttamente gli eventi SPICE, valutare un piccolo daemon guest che rilevi il cambio dimensione e applichi la risoluzione disponibile.
5. Valutare Rust per l'eventuale daemon solo dopo aver dimostrato che serve un componente aggiuntivo; non è una soluzione già scelta né implementata.
6. Ripetere i test di ridimensionamento, massimizzazione, ripristino finestra, mouse, tastiera e clipboard.

Mantenere invariati QEMU, QXL, canale SPICE agent e trasporto socket Unix durante la diagnosi iniziale, così da isolare la variabile guest. Non passare a TCP o cambiare parametri QEMU senza evidenza tecnica.

## 7. Commit applicati in precedenza

- `da5fac90674b5be0682f28b1d193b010de69e916` — `Use Unix SPICE socket for Xubuntu`
- `6f24dfc0e4b3d6f5c9fbe99e4e85eb1e9fa30647` — `Support Unix SPICE sockets in Remote Viewer`
- `bad986026f13d724d4056c91b0ed68bc7cd23da5` — `Use VM-Xubuntu directory for SPICE socket`

---

**Punto di ripartenza:** diagnosi e correzione dell'autosize nella VM Xubuntu. La connessione SPICE tramite socket Unix è già funzionante; il problema residuo è il ridimensionamento della risoluzione dentro il guest.
