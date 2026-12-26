================================================================================
                            QEMU: SUPPORTO NVMe — GUIDA COMPLETA
================================================================================

QEMU fornisce supporto completo per la virtualizzazione di dispositivi NVMe
(Non-Volatile Memory Express), con emulazione di controller e namespace.

NVMe in QEMU è strutturato in due componenti principali:
1. **Drive backend** (opzione `-drive` con `if=none`)
2. **Device frontend** (opzione `-device nvme`, `-device nvme-ns`)

--------------------------------------------------------------------------------
STRUTTURA MINIMA NVMe
--------------------------------------------------------------------------------

- Un controller NVMe viene creato con:
    - `-device nvme,...`

- Un namespace (unità logica) viene collegato al controller via:
    - `-device nvme-ns,drive=<id>,bus=<controller>,nsid=<n>`

- Il `-drive` associato deve avere `if=none`, quindi gestito direttamente.

--------------------------------------------------------------------------------
ESEMPIO BASE
--------------------------------------------------------------------------------

-drive file=disk.qcow2,if=none,id=disk1,format=qcow2
-device nvme,serial=nvme0
-device nvme-ns,drive=disk1,bus=nvme0.0,nsid=1

================================================================================
PARAMETRI SPECIFICI: -device nvme
================================================================================

Questi si riferiscono al controller NVMe:

--------------------------------------------------------------------------------
serial
--------------------------------------------------------------------------------
Descrizione:
  Numero di serie del controller (obbligatorio, se non fornito viene generato).

Valori:
  Stringa identificativa alfanumerica (max 20 caratteri)

Default:
  "1"

--------------------------------------------------------------------------------
id
--------------------------------------------------------------------------------
Descrizione:
  ID univoco del controller (usato come riferimento in altri parametri, es. bus).

Obbligatorio:
  No, ma raccomandato per configurazioni complesse.

--------------------------------------------------------------------------------
max_ioqpairs
--------------------------------------------------------------------------------
Descrizione:
  Numero massimo di I/O Submission & Completion Queue pairs.

Valori:
  Intero >= 1

Default:
  64

Note:
  Aumentare per prestazioni elevate con più vCPU o guest multiprocessor.

--------------------------------------------------------------------------------
ioeventfd
--------------------------------------------------------------------------------
Descrizione:
  Abilita l'uso di eventfd per ottimizzare la notifica di I/O al guest.

Valori:
  on | off

Default:
  on

--------------------------------------------------------------------------------
cmb_size_mb
--------------------------------------------------------------------------------
Descrizione:
  Dimensione della Contiguous Memory Buffer in MB.

Valori:
  Intero (es. 64 per 64MB)

Default:
  0 (disabilitato)

--------------------------------------------------------------------------------
use_cmb
--------------------------------------------------------------------------------
Descrizione:
  Se abilitato, abilita l'uso della Contiguous Memory Buffer.

Valori:
  on | off

Default:
  off

--------------------------------------------------------------------------------
msix
--------------------------------------------------------------------------------
Descrizione:
  Abilita/disabilita MSIX per gestione interrupt.

Valori:
  on | off

Default:
  on

--------------------------------------------------------------------------------
shm
--------------------------------------------------------------------------------
Descrizione:
  Abilita lo sharing della memoria tra host e guest (Shared Memory Region).

Valori:
  Nome di una regione shm precedentemente creata con `-object memory-backend-file`

Esempio:
  -object memory-backend-file,id=shm0,share=on,mem-path=/dev/shm/qemu_nvme, size=64M
  -device nvme,...,shm=shm0

================================================================================
PARAMETRI SPECIFICI: -device nvme-ns
================================================================================

--------------------------------------------------------------------------------
drive
--------------------------------------------------------------------------------
Descrizione:
  Riferimento a un `-drive` già definito (`if=none`), contenente l'immagine.

Valori:
  ID del drive

Obbligatorio:
  SÌ

--------------------------------------------------------------------------------
nsid
--------------------------------------------------------------------------------
Descrizione:
  ID del namespace (integer 1–256).

Valori:
  Intero unico per controller

Obbligatorio:
  SÌ

Note:
  Ogni nsid rappresenta un namespace logico e deve essere univoco per controller.

--------------------------------------------------------------------------------
bus
--------------------------------------------------------------------------------
Descrizione:
  Riferimento al controller NVMe (es. `nvme0.0`)

Obbligatorio:
  SÌ

Default:
  Nessuno. Va sempre specificato.

================================================================================
PARAMETRI DI -drive CHE IMPATTANO NVMe (addizionali)
================================================================================

Oltre ai classici `file`, `id`, `format`, `cache`, ecc. (già trattati), i seguenti
sono **rilevanti/consigliabili specificatamente per NVMe**:

--------------------------------------------------------------------------------
aio
--------------------------------------------------------------------------------
Descrizione:
  Metodo per gestire I/O asincrono (prestazioni).

Valori:
  native      : usa librerie kernel (più veloci)
  threads     : thread user-space (più compatibile)

Default:
  native

--------------------------------------------------------------------------------
discard
--------------------------------------------------------------------------------
Descrizione:
  Comportamento del dispositivo in presenza di comandi `discard`/`TRIM`.

Valori:
  unmap       : abilita supporto per comandi discard
  ignore      : disabilita discard

Default:
  ignore

--------------------------------------------------------------------------------
detect-zeroes
--------------------------------------------------------------------------------
Descrizione:
  Ottimizza lo storage se il guest scrive solo zeri (zero detection).

Valori:
  on | off | unmap

Default:
  off

Note:
  Impatta su performance e spazio disco.

================================================================================
NOTE OPERATIVE
================================================================================

✔ Per ogni drive NVMe:
   - Devi creare un `-drive if=none,...` con un ID
   - Collegarlo a un namespace con `-device nvme-ns,...`
   - Collegare il namespace al bus del controller NVMe (`nvmeX.0`)

✔ Un singolo controller NVMe può supportare fino a 256 namespaces.

✔ I namespace condividono lo stesso controller ma sono visti dal guest come
   dispositivi separati (come dischi virtuali NVMe indipendenti).

✔ In guest Linux: visibili come `/dev/nvme0n1`, `/dev/nvme0n2`, ecc.
   In guest Windows: visibili come dischi fisici NVMe.

================================================================================

ESEMPIO COMPLETO
================================================================================

-drive file=/vm/disks/win11_nvme.qcow2,if=none,id=nvmeDisk1,format=qcow2,discard=unmap,aio=native
-device nvme,id=nvme0,serial=SER123456
-device nvme-ns,drive=nvmeDisk1,nsid=1,bus=nvme0.0

================================================================================
