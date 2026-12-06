# La casa della zia

Regole di design già decise e dove sta il codice: i lavori per sistemare la casa del giocatore. Progetto completo, tabella dei lavori e passi futuri in `docs/schede/21_cose_da_fare_e_casa.md`. Chi cambia questo sistema aggiorna questo file nella stessa PR.

## Lavori

Dove: `sim/house/`, dati in `data/casa/*.tres` scritti da `tools/build_renovation.gd`.

Un lavoro è un `RenovationJob` (modello condiviso: parte della casa, materiali che si consumano, attrezzi che restano, ore, ore minime d'aiuto, chi è del mestiere, cosa dà alla casa, lavori da finire prima). Tutti insieme stanno in `RenovationCatalog` (`WorldState.house_jobs`). Lo stato vivo è `HouseState` (`WorldState.house`): materiali posati, ore del giocatore, ore di ogni aiutante, ora in cui un lavoro è finito. **Lo stato di un lavoro si calcola** (`RenovationRules.status()`: aspetta un altro lavoro, mancano materiali, pronto, a metà, serve una mano, fatto), non si salva.

`HouseState` cambia solo da `RenovationRules` (R6): `deliver()` porta al cantiere quello che c'è in un inventario (escono con `Inventory.consume()`, mai più di quello che manca, anche prima che il lavoro sia sbloccato); `work()` aggiunge ore del giocatore se i materiali ci sono tutti e ha gli attrezzi addosso, fino a `hours − min_help_hours`; `add_help()` aggiunge le ore di un abitante. Un lavoro è finito quando le ore ci sono tutte e l'aiuto minimo è arrivato. `why_not()` dà la frase per l'avviso.

Quattro effetti da 0 a 1 (`RenovationRules.level()`: `riparo`, `tepore`, `riposo`, `acqua`; `comfort()` è la media): per ora si leggono in F3 e non toccano i bisogni.

## Aiuto degli abitanti

Dove: `sim/house/renovation_help.gd`, `autoload/world_house.gd`.

Chiedere una mano è un favore (vedi `agenda_e_obiettivi.md`): `RenovationHelp.favour(job)` è un `GoalDefinition` con un passo solo, l'azione `visita` a casa del giocatore (`GoalStep.at_place`, che vale per qualunque passo da fare in un luogo preciso). `WorldHouse.ask_help(mind, job_id)` lo fa nascere, `WorldHouse.on_goal()` (chiamata da `WorldState._on_goal_changed`) conta le ore quando riesce: `help_session` × `RenovationHelp.factor()` (chi è del mestiere quello che dice il lavoro, gli altri 0,6). Un abitante non entra in una casa chiusa a chiave: se il giocatore chiude, il favore scade. I bambini non aiutano. Tutte le menti imparano i favori alla nascita (`WorldHouse.teach()`), perché i modelli degli obiettivi non si salvano.

Le porte per mobili e dialoghi sono `WorldState.house_works.deliver()`, `work()`, `ask_help()`; a lavoro finito `WorldState.house_job_done(job_id)`.

## Cosa manca

I materiali esistono come oggetti (`data/items/`, tag `materiale`, prezzi nel listino) ma non sono ancora in nessun posto del paese (`genera_paese.py`). Mancano anche il cantiere da usare con E, la riga di dialogo per chiedere una mano, la pagina del taccuino, gli effetti sui bisogni, il modello della casa che cambia. Ordine nella scheda 21, sezione 7.
