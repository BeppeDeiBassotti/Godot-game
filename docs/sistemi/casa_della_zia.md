# La casa della zia

Regole di design già decise e dove sta il codice: i lavori per sistemare la casa del giocatore. Progetto completo, tabella dei lavori e passi futuri in `docs/schede/21_cose_da_fare_e_casa.md`. Chi cambia questo sistema aggiorna questo file nella stessa PR.

## Lavori

Dove: `sim/house/`, dati in `data/casa/*.tres` scritti da `tools/build_renovation.gd`.

Un lavoro è un `RenovationJob` (modello condiviso: parte della casa, materiali che si consumano, attrezzi che restano, ore, ore minime d'aiuto, chi è del mestiere, cosa dà alla casa, lavori da finire prima). Tutti insieme stanno in `RenovationCatalog` (`WorldState.house_jobs`). Lo stato vivo è `HouseState` (`WorldState.house`): materiali posati, ore del giocatore, ore di ogni aiutante, ora in cui un lavoro è finito. **Lo stato di un lavoro si calcola** (`RenovationRules.status()`: aspetta un altro lavoro, mancano materiali, pronto, a metà, serve una mano, fatto), non si salva.

`HouseState` cambia solo da `RenovationRules` (R6): `deliver()` porta al cantiere quello che c'è in un inventario (escono con `Inventory.consume()`, mai più di quello che manca, anche prima che il lavoro sia sbloccato); `work()` aggiunge ore del giocatore se i materiali ci sono tutti e ha gli attrezzi addosso, fino a `hours − min_help_hours`; `add_help()` aggiunge le ore di un abitante. Un lavoro è finito quando le ore ci sono tutte e l'aiuto minimo è arrivato. `why_not()` dà la frase per l'avviso.

Quattro effetti da 0 a 1 (`RenovationRules.level()`: `riparo`, `tepore`, `riposo`, `acqua`; `comfort()` è la media): si leggono in F3 e decidono come si vive in casa (sotto, "Vivere meglio").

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

## Ogni lavoro si vede

Dove: `world/aspetto_casa.gd` (`HouseLook`), modello `assets/modelli/casa_giocatore_lavori.glb` da `tools/modelli/casa_zia.py` (mobili) e da `kit_casa.py` / `vestito_casa.py` (tetto e finestre, `Style.lavori`).

`casa_giocatore.glb` tiene quello che non cambia. Ogni pezzo che un lavoro trasforma è un nodo di `casa_giocatore_lavori.glb`: **`<id del lavoro>_prima`** si vede finché il lavoro non è finito, **`<id del lavoro>_dopo`** da quando lo è (`HouseComfort.shows()`). Nessuno stato in più: si legge `WorldState.house`, anche dopo un caricamento. I pezzi si combinano in ogni ordine (il telaio del letto e il pagliericcio stanno alla stessa quota). Un lavoro nuovo chiede il suo pezzo: lo controlla `tests/unit/test_house_comfort.gd`.

Si rigenera con `genera_case.py casa_giocatore`. I vetri nuovi si chiamano `…_Vetri`: di notte li accende `world/luci_stanze.gd` come quelli delle altre case. Le foto prima e dopo le fa `tools/foto/foto_casa_zia.gd`.

## Vivere meglio

Dove: `sim/house/house_comfort.gd` (`HouseComfort`, pura), porte in `autoload/world_house.gd` (`adapted()`, `wake_up()`, `warm_up()`), prove in `tests/unit/test_house_comfort.gd`. 1 = come a casa di un abitante.

| Cosa | In rovina | Casa finita | Da quali effetti |
| --- | --- | --- | --- |
| Un'ora di sonno | × 0,75 (− 0,1 con la nebbia e il tetto aperto) | × 1,4 | riposo 0,35, riparo 0,15, tepore 0,15 |
| Bere e lavarsi al rubinetto | × 0,7 | × 1,3 | acqua |
| Umore al risveglio (dopo almeno 4 ore) | − 6 | + 10 | la qualità della notte |
| Salute dormendo | come sempre | + 3 all'ora | tepore |
| Riposato: ci si stanca il 40% in meno | mai | fino a 12 ore da sveglio | notte buona almeno 0,6 (`AgentState.rested_hours`, si salva) |
| Stufa accesa, stando in casa | è rotta | + 3 salute e + 4 umore all'ora | tepore |

- I mobili di casa (`UsableFixture` con `owner_id` del giocatore) usano una **copia** dell'attività con il bisogno principale moltiplicato: i modelli in `data/attivita/` non si toccano, e vale anche facendo passare il tempo.
- La **stufa** (`Stove.needs_job`) non si accende finché `stufa_focolare` non è finito; poi va a legna come le altre e fa fumare il camino.
- La finestra dei lavori dice **a cosa serve** ogni lavoro (`HouseComfort.benefit_text()`); a lavoro finito lo ripete l'avviso, e al risveglio si legge com'è andata la notte.

## Cosa manca

Mancano l'animazione del lavoro, l'aiuto a pagamento, cucinare in casa, il paese che ne parla. Ordine nella scheda 21, sezione 7.
