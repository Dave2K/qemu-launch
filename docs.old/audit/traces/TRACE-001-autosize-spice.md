# TRACE-001 — Risoluzione autosize SPICE / Remote Viewer

## Identificazione

- **ID:** TRACE-001
- **Titolo:** Risoluzione autosize SPICE / Remote Viewer per Ubuntu 26.04 Desktop
- **Descrizione:** individuare e correggere la causa per cui il ridimensionamento o la massimizzazione di Remote Viewer non adegua correttamente la risoluzione del desktop guest.
- **Data apertura:** non ricostruibile dalle evidenze disponibili; il tracciamento preesistente riporta un aggiornamento del 2026-12-25, senza orario.
- **Data inizio effettivo:** non ricostruibile dalle evidenze disponibili.
- **Data conclusione:** Non concluso.
- **Stato:** Bloccato.
- **Motivo dello stato:** mancano gli output diagnostici completi del guest Ubuntu attuale e la conferma della command line QEMU effettiva. Senza questi dati non è possibile individuare in modo verificabile il punto di guasto.
- **Ultimo aggiornamento:** 2026-12-26 11:14 UTC.

## Obiettivo

Ottenere un comportamento coerente tra finestra Remote Viewer e desktop guest: resize e massimizzazione devono adeguare la risoluzione senza perdere la sincronizzazione di mouse e tastiera.

## Ambito

- Diagnosi della catena Remote Viewer → SPICE → virtio-serial → spice-vdagent → server grafico guest.
- Verifica dei device e degli argomenti QEMU realmente attivi.
- Correzione mirata, seguita da verifiche di resize, massimizzazione/ripristino, mouse, tastiera e clipboard.

## Fuori ambito e vincoli

- Non reinstallare Ubuntu e non creare una quarta VM per tentativi.
- Non riproporre l'installazione di XFCE: Xubuntu, già basato su XFCE, è stato provato.
- Non cambiare socket Unix in TCP senza evidenza.
- Non modificare parametri QEMU già verificati senza controllare prima quelli effettivi a runtime.
- Non introdurre daemon Rust prima di aver identificato il punto di guasto.
- Non avviare o arrestare VM senza autorizzazione esplicita.
- Il gestore multi-VM resta subordinato alla conclusione di questo lavoro.

## Criteri di completamento

- Causa del problema identificata con evidenze guest e host.
- Correzione circoscritta e motivata.
- Resize in entrambe le direzioni verificato.
- Massimizzazione e ripristino verificati.
- Mouse, tastiera e clipboard verificati.
- Risultati e ambiente di prova registrati nella cronologia.

## Dipendenze e impedimenti

- Diagnostica guest dell'Ubuntu 26.04 Desktop.
- Verifica host della command line effettiva del processo QEMU e dei device esposti.
- Accesso alla VM e raccolta output da parte dell'utente.

## Cronologia

| Data/ora UTC | Evento |
|---|---|
| 2026-12-26 11:14 | Creata la TRACE sulla base di [AUTOSIZE_TRACKING.md](../../../AUTOSIZE_TRACKING.md). La cronologia precedente non è stata ricostruita perché il documento sorgente non riporta timestamp puntuali per i singoli eventi. |
| 2026-12-26 11:14 | Stato registrato come **Bloccato**: la diagnosi deve proseguire dopo la raccolta degli output mancanti. Non viene attribuita una causa senza evidenza. |

## Risultato finale

Non concluso.

## Riferimenti

- [Tracciamento autosize preesistente](../../../AUTOSIZE_TRACKING.md)
- [WORKS.md](../WORKS.md)
- Baseline codice host da verificare: branch `fix/runtime-lifecycle-safety`; le verifiche statiche riportate nel documento sorgente non sostituiscono una verifica runtime.
