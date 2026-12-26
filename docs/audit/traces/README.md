# Tracce dei lavori attivi

Questa directory contiene una TRACE per ogni lavoro non ancora concluso o abbandonato. Il registro sintetico ufficiale è [WORKS.md](../WORKS.md).

## Regole

- Ogni file corrisponde a un solo lavoro e usa l'ID permanente assegnato in WORKS.
- Nome file: `TRACE-NNN-descrizione-breve.md`.
- Usare il [modello TRACE](../templates/trace-record.md) per ogni nuovo lavoro.
- La TRACE è la cronologia dettagliata; WORKS ne riporta stato, priorità e prossimo passo.
- Ogni evento usa data e ora UTC nel formato `YYYY-MM-DD HH:MM`.
- La cronologia è append-only: non modificare o rimuovere eventi già registrati.
- Ogni cambio di stato deve indicare stato precedente, nuovo stato e motivazione.
- Non inventare date, orari, verifiche o risultati mancanti. Indicare esplicitamente quando un dato non è disponibile.
- Alla conclusione o all'abbandono, aggiornare WORKS e spostare la TRACE in [archive/](../archive/README.md), mantenendo invariati ID e cronologia.

## Tracce attive

- [TRACE-001 — Autosize SPICE / Remote Viewer](TRACE-001-autosize-spice.md)
- [TRACE-002 — Audit tecnico della repository Bash](TRACE-002-audit-bash.md)
- [TRACE-003 — Gestore multi-VM testuale](TRACE-003-vm-manager.md)
- [TRACE-004 — Standardizzazione della documentazione](TRACE-004-documentation-standards.md)\n- [TRACE-005 — Ricostruzione verificata e migrazione della documentazione](TRACE-005-documentation-reconstruction.md)
