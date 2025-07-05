================================================================================
                       BUS E OBJECT IN QEMU: GUIDA ESSENZIALE
================================================================================

1. Bus (controller) in QEMU
--------------------------------------------------------------------------------
Il "bus" è il canale o controller a cui un dispositivo è collegato.

Tipi comuni di bus:

- ide
  Controller IDE tradizionale, supporta master e slave su due canali (bus0 e bus1).
  Massimo di dispositivi: tipicamente 4 per controller, ma QEMU può permettere più controller.

- sata
  Controller SATA AHCI, più moderno rispetto a IDE.
  Supporta più dispositivi senza limiti rigidi come IDE.

- scsi
  Controller SCSI, permette molti dispositivi e funzionalità avanzate.

- virtioblk
  Bus paravirtualizzato, ottimizzato per prestazioni in ambienti virtualizzati.

- pflash
  Bus per dispositivi flash, usato spesso per firmware UEFI (OVMF).

Come specificare il bus in QEMU:

- Con il parametro `-device` si può specificare il bus con `bus=<bus_id>`
- Alcuni dispositivi si collegano implicitamente a bus standard (es. IDE al bus IDE standard)

Esempio:
  -device ide-drive,bus=ide.0,unit=0,file=disk.img

Nota:
  L’assegnazione dei bus e unità determina l’ordine e la priorità di boot, e come il guest vede i dispositivi.

--------------------------------------------------------------------------------
2. Object (oggetti QEMU)
--------------------------------------------------------------------------------
Gli object sono entità usate per configurare risorse comuni e condivise, come storage backend, socket, canali di comunicazione, ecc.

Esempi comuni di object:

- qcow2 backend
  Definisce un’immagine disco qcow2 con opzioni come cache e encryption.

- memory-backend
  Per definire memoria condivisa o hugepages.

- chardev
  Per canali di comunicazione, ad esempio per Spice, QMP, seriali.

Sintassi base:

  -object <type>,id=<id>,<parametri>

Esempio:

  -object memory-backend-file,id=mem1,size=2G,mem-path=/dev/hugepages,share=on

  -object secret,id=sec0,data=base64string

Come si collegano a device o bus:

- Molti device prendono come parametro `drive=drive_id` o `chardev=chardev_id` per collegarsi agli object.

- Permette di separare la definizione della risorsa dalla sua assegnazione al dispositivo.

--------------------------------------------------------------------------------
3. Collegare drive a bus tramite device e object

Esempio IDE con drive definito come object:

  -object driver=qcow2,file.filename=disk.qcow2,id=drive0

  -device ide-drive,drive=drive0,bus=ide.0,unit=0

Qui `drive0` è un object di tipo qcow2 backend, collegato tramite device IDE al bus IDE principale.

--------------------------------------------------------------------------------
4. Principali parametri bus/object

- bus=...
  Specifica il bus a cui il device si collega.

- unit=...
  Numero unità o slot nel bus (es. unit=0 per master)

- id=...
  Identificatore univoco dell'object o device.

- driver=...
  Tipo di backend/object (es. qcow2, memory-backend-file, etc.)

--------------------------------------------------------------------------------
5. Note importanti

- I bus hanno limiti pratici sul numero di dispositivi collegabili, a seconda del tipo.

- Usare object migliora la modularità e permette configurazioni avanzate (snapshot, encryption, memory sharing).

- Alcuni bus come virtioblk o scsi sono più flessibili e moderni rispetto a IDE.

================================================================================
