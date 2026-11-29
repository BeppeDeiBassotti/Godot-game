# Registro aggiornamenti — Pianvecchio

Cosa è entrato in `main`, una riga per novità, dal più recente.
Registro completo per sistema (anche PR aperte e cose da fare): [documento online](https://claude.ai/artifact/GVw2NydtohzizCYVFdWNHw).

Come si aggiorna: ogni PR aggiunge le sue righe in cima, sotto **In arrivo**, raggruppate per sistema
(Mondo, IA NPC, Interazione, Modelli e asset, Strumenti). Quando si prepara una versione, **In arrivo** diventa una data.

## In arrivo

### IA NPC
- Corpo low-poly animato per gli NPC (colori e statura nella scheda `.tres`) e un'animazione per ogni azione: dormire, bere, lavarsi, orto, intagliare, mangiare, osteria, giro in piazza, stare seduto (PR #5).
- Gli NPC raccolgono e usano oggetti: Ernesto va nel bosco a prendere la legna e la consuma intagliando; la catasta si riforma (PR #5).

### Interazione
- Giocatore e NPC condividono la stessa base `Character`: camminare, correre, accovacciarsi, saltare, raccogliere (E), posare (G), tenere in mano (PR #5).
- Inventario comune con limite di peso e di posti; tipi di oggetto in `data/items/*.tres`, ogni oggetto unico con proprietario e storia (PR #5).

### Strumenti
- Generatore dell'omino e delle sue animazioni (`tools/build_character_model.gd`) e galleria delle animazioni (`tools/animation_gallery.tscn`, F6) (PR #5).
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
