# Vita quotidiana

Regole di design già decise e dove sta il codice: bisogni, soddisfazione, acqua, calendario, casa, posti a sedere, postazioni, interruzioni, hobby.
Spostato qui da `CLAUDE.md` (revisione dopo la 0.6). Chi cambia uno di questi sistemi aggiorna questo file nella stessa PR.

## Bisogni

Dove: 0..100, 100 = soddisfatto.

Fame, sete, energia, igiene, bagno, socialità, divertimento, scopo (sentirsi utili: lavoro, progetti). Ogni `Need` ha un `weight` nella soddisfazione.

## Bisogni del corpo, uguali per tutti

Dove: `sim/needs/need_rules.gd`, `NeedRules`.

Il giocatore ha fame, sete, energia ("sonno"), igiene e bagno (`PLAYER_NEEDS`), fatti calare da `WorldState._tick_player()` con `NeedRules.step(agent, ore, WorldState.player_doing)`. Quando un bisogno è a zero decide `NeedRules.hardship()` (chiamata da `AgentState.decay_needs()`, per tutti): fame e sete tolgono salute con `AgentCondition.suffer()` (agli abitanti mai sotto `NPC_STARVING_FLOOR`: la morte per stenti è solo del giocatore, che si risveglia), la vescica cede (`AgentState.accidents`). Il cibo sazia per tag (`FOOD_BY_TAG`, `NeedRules.eat()`, chiamata da `hands.gd`) e ridà salute (`NeedRules.health_value()`: `HEAL_PER_FOOD_POINT` per punto di fame, `HEAL_PER_DRINK_POINT` per punto di sete, con `AgentCondition.heal()`, che non rialza chi è moribondo o svenuto); cibo pronto e bevande (`pane`, `formaggio`, `salume`, `piatto`, `vino`, `latte`, `acqua_da_bere`, con il tag `bevanda` per quello che si beve) sono oggetti di `genera_oggetti.py`: un cibo nuovo è una riga in `CATALOGO`, i suoi tag in `DESCRIZIONI`, una riga in `FOOD_BY_TAG` se ha un tag nuovo e il prezzo nel listino; bere e mangiare riempiono la vescica (punti negativi di `bagno` in `satisfies`). Gli abitanti vanno in bagno con l'azione `gabinetto` (`target_tag = &"bagno"`, postazione `gabinetto`): luoghi col tag `bagno` sono le case, l'osteria (latrina, negli orari) e la stalla (latrina di Ottavio). I mobili che il giocatore usa col tasto E sono `world/mobile_uso.gd` (`UsableFixture`: materasso, rubinetto, secchio, gabinetti, latrine, la fontana della piazza), messi da `genera_paese.py` dai `house.mobili` di `arredo_interni.py` / `genera_case.py`: fanno la stessa `NpcAction` degli abitanti (`data/attivita/*.tres`, scritte da `tools/build_npcs.gd` con `player_activities()`), mettendola in `WorldState.player_doing`, e intanto il tempo corre (`SLEEP_SPEED`, `USE_SPEED`). Un mobile nuovo è una voce in `house.mobili`; un'attività nuova del giocatore è una riga in `player_activities()`. Le barre le disegna `ui/needs_hud.gd` (`NeedsHud`, in basso a destra, con gli avvisi).

## Soddisfazione

Dove: `AgentState.satisfaction`, letta anche come `NpcMind.satisfaction`; i bisogni stanno in `AgentState.needs`.

Umore generale, insegue lentamente la media pesata dei bisogni, con penalità per ogni bisogno sotto 20. Controlla gli altri sistemi tramite `satisfaction_factor()` (voglia di raccontare voci) e le condizioni delle frasi. Nuovi sistemi che dipendono dall'umore devono leggere questo valore.

## Acqua

"bere" usa `target_tag = &"acqua"`: va alla fonte APERTA più vicina, preferendo quella di casa (`home_preference`). Fonti: fontanella di casa, fontana pubblica in piazza, bancone dell'osteria (gratis, solo negli orari di apertura).

## Calendario

Giorno 1 = lunedì 1 ottobre, anno di 12 mesi da 30 giorni (`GameTime.weekday()`, `season()`, `date_string()`). Le azioni per giorno usano `WeekdayConsideration` (0 = lunedì).

## Casa

Dove: `sim/household.gd`, `NpcMind.household`, `WorldState.households`.

Dispensa (`uses_pantry` consuma, `restocks_pantry` riempie, `PantryConsideration` per la spesa), luci, porta chiusa a chiave secondo `KeyHabit` (aperta di giorno / sempre chiusa / chiave sotto lo zerbino), `spare_key_spot` = dove sta la chiave di scorta. Le porte vere leggono `door_locked` e `can_open()`. I luoghi hanno `owner_id`: con `target_tag` un NPC usa solo luoghi pubblici o propri (`OwnerFilter.ANY`), `OWN` per il letto, `OTHERS` per le visite.

**Case con più abitanti** (scheda 14, N2): chi ha lo stesso `home_place` abita nella stessa `Household`. `Household.join()` (da `WorldState.register_npc()`) mette la mente che arriva in `members` della casa che c'è già, con la dispensa comune; `owner_id` è il padrone della serratura di casa (`LockDefinition.owner`, porta e chiavi di partenza), qualunque sia l'ordine in cui le menti si registrano. Una casa vecchia (Ricomincia, Carica) non si riusa: se la mente c'è già tra i membri, la casa si rifà. Luci e porta le decide `update_family()` da chi è in casa: luce accesa finché qualcuno dentro è sveglio, e la notte la porta la chiude chi va a letto per ultimo. "Casa sua" vale anche per i luoghi di chi ci abita con lui: `Household.same_home(a, b)`, `Household.of(id)`, `WorldContext.lives_at(id, luogo)` e `WorldState.is_at_home(id)` (filtri `ANY` / `OWN` / `OTHERS`, porte chiuse a chiave in `is_shut_out()`, chi si accorge di un intruso, fuga dagli zombie, armi in casa). Si bussa a una casa se c'è dentro uno qualunque di casa (`owner_at_home()`), e ad aprire va il primo sveglio che è dentro (`WorldState.door_host()`); l'ospite di uno è ospite di tutti (`_share_guest()`). I membri non si salvano: li rifà la scena dalle schede. **Casa sopra la bottega** (N4): la Pina e Nino abitano sopra il negozio, ma il luogo `negozio` è la bottega; la loro casa è il luogo `casa_pina` (al lavello di sopra, tag `acqua`/`casa`/`bagno`), con `letto_pina` e la brandina `letto_nino`. Tutto quello che sta al piano di sopra di una bottega (lavabo, gabinetto, cucina, tavola: `arreda_sopra()` in `tools/modelli/edifici_paese.py`) è della casa di chi ci abita, non della bottega: `luogo_di()` in `genera_paese.py` cambia il segnaposto `CASA_SOPRA` in `casa_di(owner, edificio)` per chi è in `CASE_NPC`, così la Pina, Nino e il sindaco si lavano al loro catino, vanno al loro gabinetto e mangiano seduti a casa loro. Una bottega dove non abita ancora nessuno (caserma, ambulatorio) tiene i suoi posti finché il suo abitante non entra in `CASE_NPC`. La **spesa** (tag `spesa`) si fa al negozio, non più al bancone dell'osteria: quando la Pina non c'è il negozio è chiuso e la spesa aspetta. **Letto**: il filtro `OWN` vale per i luoghi propri e per quelli del coniuge (`Childhood.SPOUSES` in `NpcMind.family`), non per quelli dei figli: Ernesto e Ines dormono nel letto matrimoniale, Michele nella sua brandina (`letto_michele`), Gigi nel letto di Rosa. I bambini non pagano niente (osteria, spesa) e tra marito e moglie non ci si paga (`Livelihood.cost_of()`). **Comune e scuola** (N5): il sindaco Aldo abita sopra il municipio (`("aldo", "municipio")` in `CASE_NPC`: casa `casa_aldo`, letto `letto_aldo`); il luogo `municipio` resta pubblico (il comune e la scuoletta al piano terra). La maestra Chiara abita nella `casa_maestra` (serratura e chiave sue). **La scuola** è un impegno fisso di Michele e Nino, dal lunedì al sabato alle 8:30 per quasi quattro ore (`scuola` in `tools/build_npcs.gd`): l'azione `scuola` usa l'animazione seduta `scrivere` senza postazione, così i bambini prendono i banchi (posti a sedere del municipio); la maestra `insegnare` sta alla postazione omonima, alla lavagna, con l'animazione `parlare`. I compiti si fanno il pomeriggio a casa. Il sindaco `timbrare` alla scrivania la mattina e `pratiche` il pomeriggio dei feriali, fa il giro della piazza a mezzogiorno e la sera va all'osteria. Le ordinanze come eventi del regista arrivano dopo.

## Posti a sedere

`world/sedile.gd` (classe `Seat`, gruppo `sedili`, generati da `genera_paese.py` dai `punti["sedili"]` degli edifici e dalle panchine). Un'azione con un'animazione da seduti (`seduto`, `mangiare_seduto`, `scrivere`...) fa andare l'NPC al posto libero più vicino dello stesso luogo (entro 8 m, `Seat.place_id`); `seduto` usa l'animazione `seduto_panca`; senza posti si siede per terra. Mobili nuovi con sedute: aggiungi i loro posti in `punti["sedili"]`.

## Postazioni

Un'azione con `station` (tipo di `Workstation`, `world/postazione.gd`: `cucina`, `dietro_banco`, `carte`, `mungere`, `altare`, `campana`, `zappare`, `spaccare_legna`, `intagliare`, `leggere`, `scrivere`, `lavarsi`, `posta`, `fotografare`) si fa alla postazione libera di quel tipo nel luogo, girati dalla parte giusta; le animazioni da seduti (`NpcSpot.SEATED`) senza postazione cercano un posto a sedere. Lo gestisce `actors/npc/npc_spot.gd` (`NpcSpot`, aiutante di `npc.gd`).

## Interruzioni

Un bisogno sotto 15 interrompe un'azione lunga interrompibile che non lo soddisfa. Dormire non è interrompibile.

## Hobby

Dove: `sim/character/hobby_*.gd`, scheda 10 sezione 5.

I passatempi stanno in `data/hobbies/catalogo.tres` (generato da `tools/build_hobbies.gd`; dopo una modifica rilancialo), ognuno con un'`NpcAction` modello (animazione e luogo che esistono già, `at_home` = a casa di chi lo sceglie, fascia del pomeriggio, soddisfa `divertimento`) e l'affinità con assi, tratti e valori. `NpcMind.from_definition()` chiama `HobbyChooser.give()`: ognuno tiene i `HOBBIES` più affini (sopra `MIN_AFFINITY`, in `mind.hobbies`) e aggiunge le attività che non fa già (stessa animazione = già sua). Un hobby non passa mai sopra un impegno: vale il punteggio normale, non il richiamo dell'agenda. Un passatempo nuovo è una riga nel generatore; se chiede un'animazione nuova, va prima nel generatore del modello.

## Sostanze

Alcol, tabacco e droghe (scheda 16, `docs/schede/16_sostanze.md`). Codice in `sim/substances/`: `SubstanceRules` (cosa fa ogni oggetto in `BY_ITEM`, effetti in `EFFECTS`: velocità e bisogni; `take()` aggiunge a `AgentCondition` un malessere a tempo per dose, quindi si salva con l'agente; `speed_factor()`, `inverts_look()` da `INVERT_AT` dosi d'alcol, `garbles_talk()`, `signs()`, `step()` sui bisogni, chiamato da `WorldState._tick_player()`), `SubstanceSight` (chi vede il giocatore conciato: ricordo `seen_high` una volta al giorno e voce, peso secondo la moralità, chi ha l'effetto nei `likes` è complice, davanti a uno strafatto chi ha moralità alta chiude il discorso; situazioni `mondo_brillo`, `mondo_ubriaco`, `mondo_fatto`, `mondo_agitato`, `mondo_strafatto`, `mondo_complice` con ripiego in `LINES`; nel dialogo da `DialogueSession.start()`, da lontano da `WorldState._check_high()` e `NpcVoice`), `SubstanceTalk` (parole storpiate e scelte che partono storte, usato da `ui/dialogue_box.gd`). Il corpo: `Character.current_speed()` × `substance_speed()` per tutti, visuale al contrario in `player.gd`, schermo in `ui/condition_overlay.gd`, uso col clic in `hands.gd` (categoria `sostanza`; il trinciato e le cime chiedono la pipa). Un abitante prende una sostanza con un'azione che ha `consumes_item` (`NpcAction.start()`). Una sostanza nuova è una riga in `BY_ITEM`, l'oggetto in `genera_oggetti.py` e il prezzo nel listino. Dipendenza (`Dependence`: contatore per sostanza in `AgentCondition.dependence`, voglia, astinenza; spinge le scelte in `NpcAction.score()`), offrire nel dialogo (`OfferTalk`, riga `OFFER`; chi ha bevuto si apre di più con `SubstanceRules.loose_tongue()` in `LineGrammar.rapport()`) e abitanti che esagerano (`SubstanceHabits`: dose in più, scenata o canto da ubriachi, da `WorldState._check_act_up()`).

## Saltare il tempo e velocità del gioco

Nel menu di pausa (Esc) si sceglie un'ora con ‹ › (a mezz'ore) e "Fai passare il tempo". Regole in `sim/world/time_skip.gd` (`TimeSkip`), il giro sulle menti in `autoload/world_skip.gd` (`WorldSkip`, aiutante di `WorldState`: `WorldState.skipping.skip_to_hour(ora)`).

- **Solo in avanti**, al massimo un giorno: un'ora già passata oggi vuol dire domani a quell'ora (ricordi, impegni e voci sono legati al momento in cui succedono, tornare indietro li romperebbe).
- **Gli abitanti vivono le ore saltate fuori scena**, a passi di un quarto d'ora con il tick di sempre: bisogni, agenda, obiettivi, sostanze, chiacchiere, case e botteghe. Fuori scena nessuno cammina: chi ha una meta ci è già (`TimeSkip.place_minds`), così gli impegni risultano fatti e non saltati. Alla fine `GameClock.time_skipped` fa ricomparire ogni corpo sulla meta della sua mente (`Npc._on_time_skipped`), già arrivato; chi è a terra resta dov'è.
- A salto finito parte prima `GameClock.time_skipped` (i corpi vanno al loro posto), poi `hour_changed` e `day_changed` **una volta sola** (il regista guarda l'ora nuova, niente campane a raffica). Regista, fonti di funghi e animali contano quindi un'ora sola per tutto il salto.
- Durante il salto `WorldState.skipping.active` è vero: le chiacchiere fuori scena non si dicono ad alta voce e non si origliano (`NpcVoice`). Percezione degli abitanti e il Lungo ricominciano a contare da dopo il salto (le ore saltate non sono ore passate a guardarti). **Nel salto non muore nessuno** (scelta dell'utente, 02/12/2026: è uno strumento da sviluppatore): `TimeSkip.keep_alive` dopo ogni passo rimette la salute di prima, annulla una morte e ferma l'orologio di chi è moribondo, che dopo il salto ha ancora le stesse ore per essere soccorso. Vale per gli abitanti e per il giocatore (anche i veleni e le sostanze non uccidono).
- **Il giocatore** (scelta dell'utente, 02/12/2026): in piedi tutti i bisogni calano come se avesse aspettato, ma mai sotto `TimeSkip.PLAYER_FLOOR` (10): un salto non fa male e non uccide, nemmeno partendo con fame o sete a zero (`TimeSkip.step_player` rimette salute e incidenti della vescica). Gli effetti già in corso (un fungo velenoso mangiato prima) scorrono con le ore saltate, ma non uccidono. Sdraiato sul materasso, Esc apre il menu di pausa e il salto si fa **dormendo**: il sonno risale con la stessa regola del materasso (`NeedRules.step` con l'attività `dormire`).
- **Velocità del gioco** (stesso menu, x1, x2, x4, x8): `GameClock.set_game_speed()` fa correre tutto (`Engine.time_scale`, con più passi di fisica al secondo), come la velocità della barra "Game" dell'editor; gli abitanti camminano più in fretta e arrivano in tempo agli impegni. `GameClock.speed` resta la velocità del solo orologio, usata dal materasso.
- F3 (completa) mostra l'ultimo salto e quanto è costato. Test: `tests/unit/test_time_skip.gd`; prova sulla scena vera: `tests/soak/salto_di_tempo.gd`.

## Controllo delle routine

`tests/soak/routine_abitanti.gd` confronta le schede (`data/npcs/*.tres`) con la scena vera, senza far passare il tempo: per ogni abitante casa con acqua e bagno, letto suo o del coniuge, catino e gabinetto in casa, ogni azione con il suo luogo e la sua postazione, luoghi aperti nelle ore della routine e degli impegni, impegni che chiamano azioni che ha, passi degli obiettivi, chiavi delle porte chiuse dei posti dove va (errore se è casa sua o il suo posto di lavoro), postazioni contese da più abitanti alla stessa ora. Esce con 1 se manca qualcosa davvero. Con `-- json=percorso` scrive anche la routine di tutti, da cui si fa la tabella Excel. Va lanciato quando si aggiunge un abitante o si cambiano case, postazioni o chiavi.

