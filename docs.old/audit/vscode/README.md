# Audit integrazione editor/workspace

Sorgenti: `.vscode/` e `qemu-launch.code-workspace`.

## Baseline osservata

Nell'albero del commit di riferimento è presente `.vscode/launch.json`; non è stato trovato `.vscode/tasks.json`.

## Attività

- [ ] Leggere configurazioni di launch e workspace.
- [ ] Cercare task dichiarati in file alternativi o workspace.
- [ ] Identificare comandi shell, directory di lavoro e variabili d'ambiente.
- [ ] Verificare terminali interattivi, pause e prompt che possono bloccare task automatizzati.
- [ ] Separare automazioni di sviluppo da funzionalità del prodotto.
- [ ] Definire task futuri per test essenziali e verbosi senza dipendenza dal terminale VS Code.

Non introdurre dipendenze da VS Code nel motore Python.
