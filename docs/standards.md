# Standard comuni della documentazione

Questo documento definisce le convenzioni applicabili a tutta la documentazione della repository. Le singole aree possono aggiungere regole più specifiche nei propri README; in caso di sovrapposizione, lo standard di area integra quello comune senza contraddirlo.

## 1. Lingua e terminologia

- Usare l'italiano per la spiegazione, salvo documenti destinati esplicitamente a un pubblico tecnico internazionale.
- Conservare in inglese nomi di API, comandi, opzioni, identificatori, stati definiti da strumenti e termini tecnici per i quali la traduzione sarebbe ambigua.
- Usare la stessa denominazione per lo stesso componente in tutti i documenti.
- Definire un acronimo alla prima occorrenza quando non è già comune nel contesto (ad esempio QMP, VFIO, IOMMU).

## 2. Struttura e scopo dei documenti

- Un documento deve avere uno scopo riconoscibile e non diventare un contenitore di argomenti non correlati.
- Usare `README.md` come indice e presentazione di una directory o area.
- Le specifiche di dettaglio appartengono al documento dell'area competente; evitare duplicazioni. Se un'informazione è già mantenuta altrove, collegarla.
- Preferire titoli gerarchici e descrittivi: un solo H1 per documento, poi H2 e H3 senza salti arbitrari.
- Aprire con una breve descrizione dello scopo. Inserire metadati di stato e ambito solo quando aiutano a interpretare il documento.
- Le guide operative devono dichiarare ambito, prerequisiti, privilegi, procedura, risultato atteso e modalità di recupero quando pertinenti.
- Le specifiche devono distinguere responsabilità, requisiti, contratti, vincoli e criteri di accettazione.
- Gli indici devono descrivere la funzione delle aree e rimandare ai documenti di dettaglio, non replicarne il contenuto.

## 3. Fatti, ipotesi e decisioni

- Distinguere esplicitamente comportamento osservato, ipotesi, proposta, decisione approvata e risultato verificato.
- Non presentare una proposta come requisito definitivo o come funzionalità implementata.
- Non dichiarare verificato un comportamento sulla sola base della presenza di codice o documentazione.
- Quando un'affermazione dipende da una specifica versione o da una baseline, indicare il riferimento a file, versione, branch o commit.
- Se un dato non è disponibile, dichiararlo; non ricostruire date, valori o risultati per supposizione.
- Le decisioni approvate e la loro evoluzione seguono il registro ADR; la cronologia dei lavori segue WORKS/TRACE.

## 4. Stato e maturità

Non esiste un unico stato valido per ogni tipo di documento. Ogni area definisce il proprio vocabolario e il significato degli stati.

Quando un documento descrive un sistema in evoluzione, distinguere almeno:
- maturità della decisione o della specifica;
- stato di implementazione;
- stato di verifica/evidenza.

Una decisione approvata non implica implementazione. Codice presente non implica verifica superata. Non usare etichette generiche come `completo` senza definire il criterio.

## 5. Formattazione Markdown

- Usare elenchi per elementi omogenei e tabelle per confronti o registri con colonne stabili.
- Usare il grassetto con moderazione per identificare termini o avvisi importanti.
- Usare backtick per comandi, percorsi, variabili, opzioni, nomi di file, identificatori e valori letterali.
- Specificare il linguaggio nei blocchi di codice (ad esempio ```bash, ```python, ```json).
- Gli esempi devono essere minimali, riproducibili e coerenti con la versione dichiarata.
- Marcare esplicitamente gli esempi illustrativi che non rappresentano una configurazione approvata.
- Non inserire segreti, token, password o dati personali nei documenti o negli esempi.

## 6. Percorsi, link e nomi dei file

- Usare percorsi relativi alla root del repository quando si citano file sorgente.
- Usare link Markdown relativi per i collegamenti interni; evitare URL GitHub che puntano a branch temporanei quando è sufficiente un link relativo.
- Verificare che ogni link interno punti a un file o a un anchor esistente.
- Usare nomi file descrittivi in minuscolo e kebab-case, ad esempio `functional-parity.md`.
- Riservare `README.md` agli indici e alle presentazioni di directory.
- Prima di rinominare, spostare o rimuovere un documento, aggiornare tutti gli indici e i riferimenti interni.

## 7. Date e orari

- Per le date usare `YYYY-MM-DD`.
- Per eventi che richiedono un orario usare `YYYY-MM-DD HH:MM UTC`.
- Non mescolare fusi orari nello stesso registro.
- Se la fonte originale non contiene un orario, scrivere che non è disponibile invece di assegnare un valore convenzionale.

## 8. Percorsi e comandi negli esempi

- Preferire `$HOME`, percorsi relativi o segnaposto espliciti ai percorsi personali dell'autore.
- Non proporre comandi distruttivi senza descrivere l'effetto, i prerequisiti e la protezione dei dati.
- Distinguere comandi read-only da comandi che modificano host, VM o dati persistenti.
- Per procedure con privilegi, indicare perché sono necessari e limitare l'azione al comando strettamente richiesto.
- Non usare dati di esempio che possano essere scambiati per valori reali della macchina dell'utente.

## 9. Manutenzione

- Aggiornare gli indici nella stessa modifica che aggiunge, sposta, rinomina o rimuove un documento.
- Aggiornare le specifiche e le matrici quando cambiano requisiti, contratti, codice o test.
- Conservare le evidenze e le cronologie secondo lo standard dell'area; non cancellare la storia per rendere il documento più breve.
- Prima del commit, controllare formattazione, link interni, coerenza degli ID e corrispondenza tra stato dichiarato ed evidenze disponibili.
