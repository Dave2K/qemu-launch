================================================================================
                        PARAMETRI -drive DI QEMU: GUIDA COMPLETA
================================================================================

Sintassi generale:
  -drive file=<path>,if=<interfaccia>,format=<formato>,id=<id>,cache=<modalità>,
         readonly=<on|off>,media=<tipo>,[altri parametri...]

--------------------------------------------------------------------------------
file
--------------------------------------------------------------------------------
Descrizione:
  Percorso al file immagine o device fisico da usare come disco o dispositivo.

Esempi:
  /path/to/disk.qcow2
  /dev/sdb

Obbligatorio: SÌ

--------------------------------------------------------------------------------
if (interfaccia)
--------------------------------------------------------------------------------
Descrizione:
  Tipo di controller o bus a cui il dispositivo è collegato.

Valori comuni:
  none       : Nessun controller assegnato (dispositivo scollegato)
  ide        : Controller IDE tradizionale (max 4 dispositivi, 2 canali master/slave)
  scsi       : Controller SCSI
  sata       : Controller SATA AHCI
  floppy     : Controller floppy disk
  virtio     : Dispositivo paravirtualizzato (prestazioni elevate)
  pflash     : Dispositivo flash (es. BIOS/UEFI OVMF)

Valore di default:
  none (ma spesso va specificato)

Note:
  Alcuni controller hanno limiti sul numero di dispositivi supportati.

--------------------------------------------------------------------------------
format
--------------------------------------------------------------------------------
Descrizione:
  Formato del file immagine disco.

Valori comuni:
  raw        : Immagine bitstream pura, veloce ma senza metadati
  qcow2      : Formato QEMU Copy-On-Write, supporta snapshot, compressione, crittografia
  vmdk, vdi, cloop, cow, ecc. : Altri formati supportati

Valore di default:
  QEMU tenta di autodeterminare, ma è consigliato specificare sempre.

--------------------------------------------------------------------------------
id
--------------------------------------------------------------------------------
Descrizione:
  Identificatore univoco del dispositivo, usato internamente per riferimenti.

Valori:
  Qualsiasi stringa univoca

Obbligatorio:
  No, ma utile per configurazioni complesse

--------------------------------------------------------------------------------
cache
--------------------------------------------------------------------------------
Descrizione:
  Modalità di caching per I/O su disco.

Valori:
  none        : Nessuna cache, I/O diretto (più lento ma più sicuro)
  writeback   : Cache attiva, prestazioni migliori, rischio perdita dati in crash
  writethrough: Dati scritti sia in cache che su disco (sicuro ma più lento)
  directsync  : I/O diretto sincronizzato
  unsafe      : Massime prestazioni, nessuna sicurezza (rischio perdita dati)

Valore di default:
  Dipende da dispositivo e sistema host, spesso "writeback" o "writethrough"

--------------------------------------------------------------------------------
readonly
--------------------------------------------------------------------------------
Descrizione:
  Imposta il dispositivo in sola lettura.

Valori:
  on          : Abilita sola lettura
  off         : Abilita scrittura (default)

Valore di default:
  off

--------------------------------------------------------------------------------
media
--------------------------------------------------------------------------------
Descrizione:
  Specifica il tipo di media per il dispositivo.

Valori comuni:
  disk        : Disco rigido o immagine di dati (default)
  cdrom       : Immagine CD-ROM o DVD-ROM
  floppy      : Immagine floppy disk

Obbligatorio:
  No, ma necessario per dischi di sola lettura o ottici

--------------------------------------------------------------------------------
Note aggiuntive:
  - Per controller IDE, max 4 dispositivi: 2 canali (bus0 e bus1), ciascuno con master e slave
  - Collegamenti IDE tipici: if=ide, id=dev_x, media=cdrom o disk
  - Per migliorare prestazioni usare cache=none con formati raw o qcow2
  - Per dispositivi UEFI usare if=pflash con immagine OVMF
  - Il parametro "if" determina il controller, se omesso può causare errori o default non desiderati

================================================================================
