# Dispositivi virtuali

> Stato della specifica: PROPOSED.\n> Stato implementazione target Python: NOT_IMPLEMENTED.

## Responsabilità

Rappresentare i dispositivi VM come oggetti tipizzati, validare le relazioni tra dispositivi e produrre descrizioni indipendenti dalla command line. La traduzione in opzioni QEMU appartiene al package `qemu`.

## Famiglie individuate nella repository

- Storage: drive generico, NVMe, SATA, SCSI e VirtIO Block.
- Rete.
- USB, inclusi controller e hotplug.
- Dispositivi multimediali e input: audio, grafica, input.
- Dispositivi e profili ausiliari definiti dalla configurazione.

File Bash già presenti includono `modules/device/drive.sh`, `network.sh`, `nvme.sh`, `sata.sh`, `scsi.sh`, `usb.sh`, `virtioblk.sh`, oltre ai moduli audio, graphic e input.

## Requisiti del modello

- Identificatori stabili e univoci per device, controller, namespace e I/O thread.
- Relazioni esplicite: drive/controller/namespace e dipendenze tra device.
- Validazione di compatibilità tra tipo, profilo e parametri.
- Ordine di emissione deterministico.
- Distinzione tra device configurato, device preparato e device collegato a runtime.
- Nessuna modifica implicita della configurazione globale durante la generazione degli argomenti.
- Errori con riferimento al device e al parametro responsabile.

## Hotplug

USB hotplug e rimozione devono passare attraverso il servizio QMP, con verifica del risultato e aggiornamento dello stato solo dopo conferma. Le operazioni devono gestire device scollegati, permessi mancanti, duplicati e disconnessioni concorrenti.

## Criteri di accettazione

Per ogni famiglia: fixture di configurazione, oggetto validato, argomenti QEMU attesi e test d'integrazione con la versione QEMU supportata. Verificare anche combinazioni multiple, ID duplicati, controller condivisi e ordine dei dispositivi.

## Inventario da completare

La matrice di parità deve elencare ogni parametro dei builder Bash e ogni profilo supportato. Non considerare sufficiente un test che controlla soltanto la presenza di una stringa nell'output.
