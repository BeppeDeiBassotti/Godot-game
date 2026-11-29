# Registro aggiornamenti — Pianvecchio

Cosa è entrato in `main`, una riga per novità, dal più recente.
Registro completo per sistema (anche PR aperte e cose da fare): [documento online](https://claude.ai/artifact/GVw2NydtohzizCYVFdWNHw).

Come si aggiorna: ogni PR aggiunge le sue righe in cima, sotto **In arrivo**, raggruppate per sistema
(Mondo, IA NPC, Interazione, Modelli e asset, Strumenti). Quando si prepara una versione, **In arrivo** diventa una data.

## In arrivo

### IA NPC
- Nuovi bisogni (sete, igiene, divertimento, scopo), soddisfazione generale come umore, scelta della fonte d'acqua più vicina (casa, fontana, osteria aperta), interruzione per bisogni urgenti (PR #2).
- Frasi di base comuni a tutti gli NPC più frasario per NPC, scelte per situazione, umore, ora e affetto (PR #2).
- Un'animazione per ogni azione degli NPC (dormire, bere, lavarsi, orto, intagliare, mangiare, osteria, giro in piazza, stare seduto), colori e statura nella scheda `.tres` (PR #5).
- Ernesto va nel bosco a prendere la legna solo se ne ha poca e la consuma intagliando; la catasta nel bosco si riforma (PR #NEWPR).

### Interazione
- Base comune `Character` per giocatore e NPC: stesso corpo low-poly animato, stesse azioni fisiche, inventario a peso e posti; raccogliere (E) e posare (G) oggetti (PR #5).
- Inventario spostato nella simulazione (`AgentState`, visibile alla mente degli NPC e al salvataggio); tipi di oggetto in `data/items/*.tres`; id degli oggetti stabili dati da un registro salvabile (PR #NEWPR).

### Strumenti
- Guida di architettura `docs/ARCHITETTURA.md`: regole R1–R13 e debiti tecnici noti (PR #6).
- Generatore dell'omino e delle animazioni (`tools/build_character_model.gd`) e galleria delle animazioni (`tools/animation_gallery.tscn`, F6) (PR #5).
- Registro aggiornamenti (`CHANGELOG.md`) e regola in `CLAUDE.md` per tenerlo aggiornato (PR #4).

## 2026-11-29

### Modelli e asset
- Modelli low-poly generati da codice (`tools/modelli/`, guida in `docs/MODELLI.md`): sei case visitabili dentro (5 NPC + giocatore) e la fontana, con anteprima in `world/anteprima_modelli.tscn` (PR #3).

### Mondo
- Piazza di Pianvecchio in greybox (CSG), ciclo giorno/notte, orologio di gioco (1 min reale = 1 ora) (PR #1).
- Luoghi registrati con `Marker3D` + `place_marker.gd` (PR #1).

### IA NPC
- Ernesto, primo NPC, definito come dati (`data/npcs/ernesto.tres`) (PR #1).
- Bisogni, scelta delle azioni con Utility AI, routine come "spinta" (PR #1).
- Memoria, relazioni e voci che passano tra NPC (`RumorExchange`) (PR #1).

### Interazione
- Controller in prima persona (PR #1).

### Strumenti
- Simulazione separata dalle scene (`sim/`), schermata di debug (F3) (PR #1).
- 15 test automatici e CI che li esegue su ogni PR (PR #1).
