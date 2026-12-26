================================================================================
                        PARAMETRI -drive DI QEMU: GUIDA COMPLETA
================================================================================

Sintassi generale:
  -drive file=<path>,if=<interfaccia>,format=<formato>,id=<id>,cache=<modalità>,
         readonly=<on|off>,media=<tipo>,aio=<modalità>,discard=<modalità>,
         snapshot=<on|off>,index=<numero>,serial=<stringa>,detect-zeroes=<on|off>,
         write-verify=<on|off>,driver=<driver>,file.locking=<on|off>,logical-blocksize=<val>,
         physical-blocksize=<val>,file.nocache=<on|off>,discard.zeroes_data=<on|off>,
         aio-nr=<val>,[altri parametri...]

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
  none          : Nessun controller assegnato (dispositivo scollegato)
  ide           : Controller IDE tradizionale (max 4 dispositivi, 2 canali master/slave)
  scsi          : Controller SCSI
  sata          : Controller SATA AHCI
  floppy        : Controller floppy disk
  virtioblk        : Dispositivo paravirtualizzato (prestazioni elevate)
  pflash        : Dispositivo flash (es. BIOS/UEFI OVMF)
  virtio-scsi-pci : Controller virtio SCSI PCI

Valore di default:
  none (ma spesso va specificato)

--------------------------------------------------------------------------------
format
--------------------------------------------------------------------------------
Descrizione:
  Formato del file immagine disco.

Valori comuni:
  raw           : Immagine bitstream pura, veloce ma senza metadati
  qcow2         : Formato QEMU Copy-On-Write, supporta snapshot, compressione, crittografia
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
  none          : Nessuna cache, I/O diretto (più lento ma più sicuro)
  writeback     : Cache attiva, prestazioni migliori, rischio perdita dati in crash
  writethrough  : Dati scritti sia in cache che su disco (sicuro ma più lento)
  directsync    : I/O diretto sincronizzato
  unsafe        : Massime prestazioni, nessuna sicurezza (rischio perdita dati)

Valore di default:
  Dipende da dispositivo e sistema host, spesso "writeback" o "writethrough"

--------------------------------------------------------------------------------
readonly
--------------------------------------------------------------------------------
Descrizione:
  Imposta il dispositivo in sola lettura.

Valori:
  on            : Abilita sola lettura
  off           : Abilita scrittura (default)

Valore di default:
  off

--------------------------------------------------------------------------------
media
--------------------------------------------------------------------------------
Descrizione:
  Specifica il tipo di media per il dispositivo.

Valori comuni:
  disk          : Disco rigido o immagine di dati (default)
  cdrom         : Immagine CD-ROM o DVD-ROM
  floppy        : Immagine floppy disk

Obbligatorio:
  No, ma necessario per dischi di sola lettura o ottici

--------------------------------------------------------------------------------
aio
--------------------------------------------------------------------------------
Descrizione:
  Modalità di I/O asincrono per il dispositivo.

Valori:
  native        : Usa AIO nativo del sistema operativo (più performante)
  threads       : Usa thread per emulare I/O asincrono (compatibile ma meno performante)
  off           : Disabilita AIO asincrono (default)

Valore di default:
  off (dipende da versione e sistema)

--------------------------------------------------------------------------------
discard
--------------------------------------------------------------------------------
Descrizione:
  Abilita il supporto per il comando TRIM/UNMAP sul dispositivo virtuale.

Valori:
  on            : Abilita discard/TRIM
  off           : Disabilita discard (default)

Valore di default:
  off

--------------------------------------------------------------------------------
snapshot
--------------------------------------------------------------------------------
Descrizione:
  Se abilitato, modifica il dispositivo in modalità snapshot (non altera il file originale).

Valori:
  on            : Attiva snapshot
  off           : Disattiva snapshot (default)

--------------------------------------------------------------------------------
index
--------------------------------------------------------------------------------
Descrizione:
  Specifica l'indice del dispositivo su un controller.

Valori:
  Numeri interi da 0 in su (es. 0, 1, 2,...)

--------------------------------------------------------------------------------
serial
--------------------------------------------------------------------------------
Descrizione:
  Numero seriale o identificativo del dispositivo.

Valori:
  Qualsiasi stringa

--------------------------------------------------------------------------------
detect-zeroes
--------------------------------------------------------------------------------
Descrizione:
  Abilita il rilevamento di blocchi di zeri per ottimizzare le scritture.

Valori:
  on            : Attiva rilevamento
  off           : Disattiva (default)

--------------------------------------------------------------------------------
write-verify
--------------------------------------------------------------------------------
Descrizione:
  Attiva la verifica scrittura per garantire l'integrità dei dati.

Valori:
  on            : Abilita verifica
  off           : Disabilita (default)

--------------------------------------------------------------------------------
driver
--------------------------------------------------------------------------------
Descrizione:
  Specifica il driver usato per accedere al file immagine (es. qcow2, raw, host_device).

Valori:
  raw, qcow2, host_device, file, ecc.

--------------------------------------------------------------------------------
file.locking
--------------------------------------------------------------------------------
Descrizione:
  Controlla il locking sul file immagine.

Valori:
  on            : Abilita locking (default)
  off           : Disabilita locking (utile in alcuni casi per prestazioni)

--------------------------------------------------------------------------------
logical-blocksize
--------------------------------------------------------------------------------
Descrizione:
  Dimensione del blocco logico emulato dal dispositivo, in byte.

Valori:
  Valori tipici: 512, 4096

--------------------------------------------------------------------------------
physical-blocksize
--------------------------------------------------------------------------------
Descrizione:
  Dimensione fisica del blocco disco, in byte.

Valori:
  Valori tipici: 512, 4096

--------------------------------------------------------------------------------
file.nocache
--------------------------------------------------------------------------------
Descrizione:
  Disabilita la cache a livello file system per il file immagine.

Valori:
  on            : Disabilita cache
  off           : Usa cache (default)

--------------------------------------------------------------------------------
discard.zeroes_data
--------------------------------------------------------------------------------
Descrizione:
  Specifica come il discard deve trattare i dati zero.

Valori:
  on            : Considera i blocchi zero come candidati per discard
  off           : Ignora blocchi zero (default)

--------------------------------------------------------------------------------
aio-nr
--------------------------------------------------------------------------------
Descrizione:
  Numero massimo di operazioni AIO concorrenti supportate.

Valori:
  Intero positivo

--------------------------------------------------------------------------------
Note aggiuntive:
  - Alcuni parametri sono specifici per tipi di device e formati file.
  - Alcuni valori di default possono dipendere dalla versione QEMU e sistema operativo.
  - Per i dispositivi IDE, si possono collegare massimo 4 device: 2 canali master/slave.
  - Per dispositivi UEFI usare if=pflash con immagine OVMF.
  - Il parametro "if" determina il controller, se omesso può causare errori o default non desiderati.
  - aio=native è raccomandato se supportato per prestazioni ottimali.
  - discard=on è utile per ottimizzare l’uso dello spazio su dispositivi virtuali SSD.

================================================================================
