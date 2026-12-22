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

## Il cantiere nel gioco

Dove: `world/cantiere_casa.gd` (`HouseWorksite`), `ui/house_works_screen.gd` (`HouseWorksScreen`), `sim/house/renovation_view.gd` (`RenovationView`).

Il cantiere è un cavalletto con due assi dentro la casa del giocatore: un nodo solo in `world/test_scene.tscn`, che si mette da sé dentro l'edificio (`house_path`, `spot` in coordinate della casa) e fa il suo modello con delle scatole, in attesa di uno vero. Con E apre la finestra dei lavori: per ogni lavoro lo stato, cosa manca, cosa hai addosso, gli attrezzi, le ore, chi ha dato una mano, e due bottoni. **Posa i materiali** chiama `WorldState.house_works.deliver()`; **Lavora un'ora** chiama `work_slice()`, che lavora `RenovationView.WORK_SLICE` e fa passare quel tempo davvero con `WorldSkip` (il paese vive l'ora fuori scena, fame e sete calano come quando si aspetta). La finestra non decide niente: le righe sono di `RenovationView.rows()` (pura, con i test), che nomina solo gli abitanti che il giocatore conosce.

**Chiedere una mano nel dialogo** non ha righe scritte apposta: `WorldHouse.refresh_favours()` tiene in `NpcMind.favours` di ogni abitante i favori d'aiuto dei lavori per cui adesso un aiuto serve (`RenovationHelp.offered()`: materiali tutti posati, lavoro non finito, al massimo due insieme, prima quelli che da soli non si finiscono; mai ai bambini). Così "Mi darebbe una mano a…?" compare tra le chiacchiere come ogni altro favore (`GoalTalk`), con la sua percentuale (`Persuasion.favour_chance`, dall'intesa `help_rapport` del lavoro) e le battute `favore_si` / `favore_no` di ognuno. Il giro si rifà a ogni posa, ora lavorata, aiuto arrivato e dopo un caricamento.

La pagina **Casa** del taccuino (`NotebookScreen._fill_house`, righe di `RenovationView.notebook()`) ha una voce per parte della casa; il numero sulla linguetta sono i lavori finiti. A lavoro finito il cantiere lo dice con un avviso.

## Dove si trovano i materiali

Dove: `tools/modelli/genera_paese.py` (`CONTENUTI`, `MATERIALI_SPARSI`, `materiali_sparsi()`, `materiali_luoghi()`, `CAPIENZA`), controllato da `tests/unit/test_house_materials_in_world.gd` (legge `world/paese.tscn`: per ogni materiale ce ne sono almeno quanti ne servono a tutta la casa, gli attrezzi sono in casa, la dispensa del negozio e la credenza della zia tengono tutto).

- **Dalla Pina**, in vendita dalla dispensa del negozio (`credenza_pina_2`): chiodi, vetri, mastice, guarnizioni, il rubinetto, calce, tela, tubi dell'acqua, cardini e qualche asse. La dispensa ora ha 48 caselle e 200 kg (`CAPIENZA`), prima la merce in più si perdeva.
- **Da Ernesto**: otto assi accatastate in due strati contro il muro ovest, accanto alla legnaia. Sono sue: prenderle senza chiedere è rubare.
- **Alla miniera**: sei mattoni refrattari in due strati e due tubi da stufa in piedi, accanto al banco del fabbro, di nessuno.
- **Alla cascina**: cinque fasci di paglia impilati nella stalla, accanto alla mangiatoia, di nessuno.
- **Dietro la casa della zia**: dieci piode cadute dal tetto, impilate in due pile contro il muro, del giocatore.
- **Gli attrezzi della zia** (martello, sega, cacciavite, chiave inglese, secchio) sono nella credenza di casa.

I materiali per terra non sono sparsi: sono **cataste** ordinate (`Catasta` in `genera_paese.py`: quanti per strato, passo, altezza di uno strato), tutte ferme (`freeze`) finché qualcuno non prende un pezzo. Quelle accanto alle case sono in coordinate dell'edificio con un `anchor` (-1/0/+1 per la metà della larghezza e della profondità): seguono la pianta se le case cambiano misura.

## Cosa manca

Mancano l'animazione del lavoro, l'aiuto a pagamento, gli effetti sui bisogni, il modello della casa che cambia, il paese che ne parla. Ordine nella scheda 21, sezione 7.
