# Percezione e proprietà

Regole di design già decise e dove sta il codice: vista e udito, furti, visite e bussare, intrusi.
Spostato qui da `CLAUDE.md` (revisione dopo la 0.6). Chi cambia uno di questi sistemi aggiorna questo file nella stessa PR.

## Percezione e furti

Dove: `sim/perception/`, vedi la sezione 6 di `docs/ARCHITETTURA.md`.

Il corpo (`actors/npc/perception.gd`) misura angolo, distanza, muri e luce e passa i numeri a `PerceptionRules`; il risultato è un `Awareness` nella mente (`mind.awareness_of(id)`: misuratore 0..1, `detected`, `known_in_house`). Il luogo/casa di un personaggio viene dalla posizione (`Character.current_house`, `is_indoor`). `PerceptionRules.house_owner_at()` guarda prima i luoghi del proprio piano (entro `FLOOR_GAP` di quota) e una bottega pubblica aperta vale come luogo di nessuno: al banco del negozio non si è in casa della Pina e di Nino, che abitano di sopra; a negozio chiuso sì. Gli uffici pubblici (tag `pubblico`: municipio 8–19, caserma 7–21, ambulatorio 8–19; la cella sempre) in orario valgono come luoghi di nessuno: chi va dal sindaco, dall'appuntato o dal medico non entra in casa loro, che è di sopra. A ufficio chiuso, di notte, si è in casa loro. Rubare passa da `Character.steal_from()` → `TheftRules.attempt()` → `Inventory.transfer()`; le reazioni sono `Hostility.Level` in `Relationship.hostility` e calano da sole nel `tick`. Nuove situazioni di frasario (facoltative, c'è una battuta di ripiego): `insospettito`, `furto_sospetto`, `furto_avvertimento`, `furto_ostile`, `furto_fuga`. Prendere roba di un NPC da terra o da un contenitore passa da `Character.took_item()` → `WorldState.report_item_taken()` (regole in `HomeTheft`: testimoni, furto notato al ritorno a casa, sospetto su chi era in casa, `Household.become_cautious()`). Altre situazioni facoltative: `oggetto_sparito`, `oggetto_sparito_sospetto`.

## Il primo riflesso

Dove: `sim/perception/reflex.gd` (`Reflex`, regole pure), `actors/npc/npc_reflex.gd` (`NpcReflex`, il corpo), scheda 25.

Prima di pensare, un corpo vivo si accorge. Ogni stimolo passa da `WorldState.noise_made(posizione, raggio, tipo)`: spari ed esplosioni (`report_shot`), scassi e vetri (`make_noise`), una cosa che cade e batte per terra (`Pickup`, tipo `caduta`, sopra `IMPACT_SPEED`), uno che finisce a terra (`CharacterCombat`, tipo `a_terra`). Ogni abitante entro il raggio ha un riflesso a gradi (`Reflex.Grade`): **occhiata** (gira la testa), **si gira** (si ferma e si volta per due-tre secondi), **sobbalzo** (animazione `colpito`, resta inchiodato mezzo secondo, anche se poi deve scappare). Uno stimolo nuovo è una riga in `Reflex.KINDS`; un tipo sconosciuto fa voltare.

- **Mai tutti insieme**: il riflesso parte dopo 0,15–0,9 secondi veri, a caso, prima per chi è attento (`PerceptionRules.attention`). Per la stessa cosa parla uno alla volta (`BARK_GAP_SECONDS`), con battute di ripiego diverse.
- **Il carattere**: chi ha fegato non sobbalza, si gira; il curioso si gira anche per poco e guarda più a lungo; chi non lo è dà un'occhiata.
- **Assuefazione**: lo stesso stimolo entro `HABIT_SECONDS` vale un grado di meno (al terzo sparo nessuno sobbalza più).
- **Priorità**: il sobbalzo viene prima della fuga; il voltarsi viene dopo le reazioni al giocatore (ostilità, fuga) e prima della routine; in un dialogo si gira solo la testa. Chi dorme, chi è a terra e chi è in cella non ha riflessi. Da seduto resta seduto e guarda con la testa.
- Stato solo del corpo, di pochi secondi: non si salva.

La vista è tarata sull'ora di gioco di 150 secondi veri (`Awareness.SIGHT_RATE` 225): uno guardato in pieno da vicino è visto in meno di un secondo. Chi **vede** arrivare qualcuno in piena vista non chiede più «Chi c'è?» (`Awareness.seeing`): lo segue con lo sguardo; la domanda resta per chi sente e non vede.

Prove: `test_reflex.gd`, e sulla scena vera `tests/soak/reattivita.gd` (in CI con `tools/ci/reattivita.sh`; con `tutte` misura anche le scene non ancora costruite).

## Occhiate, curiosità e buone maniere

Dove: `sim/perception/glance.gd`, `investigate.gd`, `manners.gd` (regole pure) e i corpi `actors/npc/npc_glance.gd`, `npc_investigate.gd`, `npc_manners.gd`; scheda 25, R2–R6.

- **Occhiate tra abitanti** (`Glance`): ogni mezzo secondo, sfalsati e solo entro 30 m dal giocatore, ognuno guarda chi ha intorno sullo stesso piano: alza gli occhi su chi passa entro 6 m o gli arriva entro 2,5 m (non sempre: di più i curiosi e i socievoli), fa un cenno (`salutare`) a chi stima almeno `GREET_REGARD`, al massimo ogni cinque minuti veri per persona. Uno a terra entro 12 m, in vista, fa partire il riflesso forte (`a_terra`) come se l'avesse visto cadere. Un solo raggio, per chi ha scelto.
- **Uno va a vedere** (`Investigate`): quando il riflesso è partito, chi si è girato si chiede se andare. Per un rumore va **uno solo** (da uno a terra due), se ha fegato (`CHECK_COURAGE`) o curiosità; i bambini e chi è lontano no; verso spari ed esplosioni nessuno, e nemmeno per una porta che si apre o si chiude (chi ci andava restava piantato sulla soglia: la porta richiudendosi rifaceva rumore). Chi va lo dice («Vado a vedere»), cammina fin lì, si guarda intorno tre secondi, dice cos'ha trovato e torna alla sua vita. Tra chi resta a guardare, uno su tre indica. È un fatto del corpo di pochi secondi, come `NpcApproach`; l'allerta che dura ore resta `Alertness` (scheda 20).
- **Il modo di fare del giocatore** (`Manners`): addosso (meno di 0,9 m davanti per 1,5 s, il doppio per chi lo stima) fa un passo indietro e lo dice; in mezzo alla strada di chi cammina, «Permesso!»; dietro a chi cammina per 18 secondi, si volta e chiede (a un amico no); un'arma da fuoco puntata entro 10 gradi e 20 m, se lo vede, lo gela: chi ha paura alza le mani e arretra, chi ha fegato (`DEFIANT`) sfida. Al piano di sopra non conta. Situazioni di frasario facoltative `modi_*`.
- **Gesti** (`tools/build_character_model.gd`): `mani_alzate`, `indicare`, `coprirsi` (per uno sparo o uno scoppio ci si china con le mani sulla testa invece di sobbalzare).
- **Porte e notte**: una porta che si apre o si chiude (`Door`, stimolo `porta`) fa alzare gli occhi a chi è entro 6 m, non a chi l'ha aperta; di notte quello che vale un'occhiata fa girare.

Prove: `test_glance.gd`, `test_investigate.gd`, `test_manners.gd`, e la misura `tests/soak/reattivita.gd` (con `tutte`).

## In casa vuol dire tra i muri

Dove: `sim/world/building_zones.gd` (`BuildingZones`, in `WorldState.buildings`), `world/navigazione.gd` (li registra all'avvio dalle scatole dei modelli), `Character._update_house()`.

`Character.current_house` vale il padrone solo se il personaggio sta **dentro la pianta dell'edificio**, tolta la gronda (`EAVE_MARGIN`). Il soffitto sopra la testa e i muri attorno non bastano (quello resta `is_indoor`, "al chiuso", che vale anche in miniera o sotto una tettoia e serve a luce, zombie e Lungo): sotto una gronda, accanto all'orto o alla legnaia si è all'aperto, e una cosa presa lì non è "presa in casa". Lo controlla sulla scena vera `tests/soak/case_dalla_posizione.gd` (in CI). Un edificio nuovo entra da solo (è un figlio di `Case` in `paese.tscn`).

## Gravità e reputazione

Dove: `sim/perception/offense.gd` (`Offense`), porte in `autoload/world_property.gd` (`WorldProperty`, aiutante di `WorldState`).

Regola del progetto: **niente è vietato, tutto ha conseguenze, e le conseguenze sono proporzionate**. Ogni fatto che il paese ricorda ha un grado (`Offense.GRADES`, per verbo): `ODD` stramberia (ha preso in mano roba d'altri, `moved_thing`), `NUISANCE` bravata (se l'è portata via `took_away`, girava attorno a casa `loitered`, è entrato in casa), `THEFT`, `VIOLENCE`, `GRAVE` (un morto, uno quasi ammazzato, una bestia ammazzata per il suo padrone e per chi gli vuole bene). Dal grado vengono l'etichetta con cui ne parlano (`label()`: un tipo strambo, un teppista, un ladro, un molestatore, un violento, un assassino), la voglia di dirlo in giro (`spread_urge()`: di più se è toccato a lui o a un suo caro) e se gli rivolgono ancora la parola (`shuns()`: solo per `GRAVE`).

- **Roba d'altri in mano** (`CharacterGrab` → `GrabRules`): sollevarla o spostarla è una stramberia (`WorldState.report_item_moved()`: chi vede e sa di chi è lo rimprovera una volta ogni due ore di gioco per oggetto, `mind.rebukes`); portarla via è una bravata (`report_item_carried_off()`: chi vede avverte, il padrone la segna con `HomeTheft.record(..., seen_taker)`); diventa **furto** solo se dopo `HomeTheft.CARRIED_GRACE_HOURS` non è tornata al suo posto. Rimetterla a posto calma chi era solo in allarme (`report_item_returned()` → `Offense.on_returned()`).
- **Le parole di chi guarda** dipendono da chi è il padrone: il padrone dice "ridammelo" (`furto_*`, `roba_posa_mia`, `roba_riporta_mia`), gli altri "mettilo giù, non è tuo" (`roba_posa`, `roba_riporta`, `furto_altrui_*` con `{padrone}`).
- **La prima volta è un avvertimento**: `Hostility.reaction_to_theft()` dà `HOSTILE` solo a chi è già stato colto (`thefts_seen`, intrusioni) o se la rabbia supera `FURIOUS_AT`. Così resta modo di spiegarsi (vedi "Spiegarsi" in `dialoghi.md`).
- **Convincere chi si ha vicino** (`WorldProperty.check_denounce()` → `Offense.denounce()`): chi vede il giocatore, sa di lui una cosa da `NUISANCE` in su e ha un abitante entro 12 m glielo dice ad alta voce (`denuncia`). Chi ascolta si convince, resta nel dubbio o non ci crede (`belief()`: stima e fiducia per chi parla, stima per l'accusato, carattere; di uno che non conosce un sospetto gli viene sempre) e risponde (`denuncia_crede`, `denuncia_dubbio`, `denuncia_non_crede`). Lo stesso fatto esce anche nelle chiacchiere normali (`RumorExchange._burning()`). Segnale `WorldState.denounced`.
- **Fatti gravi** (`actors/npc/npc_dread.gd`, `Offense.stance()`): a chi ha ammazzato non parlano più; secondo coraggio e carattere gli si rivoltano contro (`grave_aggressivo`), restano impietriti e tremano (`grave_terrore`) o scappano (`grave_fuga`); i bambini scappano sempre.

In F3: "per lui sei … (grado)", se ti chiederà conto, come ti sta davanti, da quanto sei nel suo cortile. Prove: `test_offense.gd`, e sulla scena vera `tests/soak/reazioni_umane.gd` (in CI).

## Attorno a casa

Dove: `sim/property/yard_rules.gd` (`YardRules`), chiamato da `actors/npc/perception.gd`, stato in `Awareness` (`loiter_hours`, `loiter_stage`, salvato).

**In casa** si è solo tra i muri: la scatola dell'edificio è la pianta dei muri che il generatore scrive su ogni casa (`metadata/muri` in `paese.tscn`, da `muri()` in `genera_paese.py`, letta da `world/navigazione.gd`), non il modello intero che comprende orto, legnaia e scala fuori (05/12/2026: l'orto di Ernesto contava come casa). Il cortile di uno è la fascia a ridosso dei muri di casa sua (`BuildingZones.YARD_MARGIN`) e l'intorno delle sue postazioni all'aperto (orto, legnaia: `SPOT_RADIUS`); botteghe, chiesa e luoghi senza padrone non ne hanno. **Passarci non è niente.** Solo se il padrone ti vede restarci a lungo (`ASK_AFTER`, circa un minuto vero; di notte la metà) ti chiede cosa ci fai (`cortile_chiede`) e ti viene incontro ad aprire il dialogo con le solite righe (`NpcApproach.call_over()`, da `NpcVoice._on_yard_event`), poi ti manda via (`cortile_via`, fatto `loitered`), poi avverte (`cortile_basta`, `WARNING`). Chi ti stima (`FRIENDLY`) ti saluta e basta (`cortile_saluto`); ospiti e gente di casa stanno dove vogliono. Fuori dal cortile il conto cala in fretta (`COOL_FACTOR`: passarci davanti più volte non si somma), chi ha appena bussato aspetta alla porta senza che conti, e dopo `FORGET_HOURS` senza vederti lì si riparte da zero.

## La soglia della parte privata

In una bottega o in un ufficio aperti (luoghi con tag `bottega` o `pubblico`) il piano terra è di tutti; la casa di chi ci abita sta di sopra, nello stesso edificio. Chi comincia a salire (più di `ThresholdRules.CLIMB_START` sopra il pavimento del locale, con i piedi per terra: un salto non conta) sotto gli occhi o le orecchie di chi ci abita, che deve essere lì dentro e sveglio, viene fermato: si apre il dialogo `ThresholdTalk` ("Dove vai? Di sopra è casa mia"). Lo chiama da dove si trova, anche dal bancone, fino a `CallOut.CALL_DISTANCE` (9 m, dal 15/12/2026; vedi `dialoghi.md`, "Dialoghi forzati"). Risposte: torno giù (niente), una scusa inventata ("Cercavo il bagno", percentuale di inganno di `ThresholdTalk.excuse_chance`: se ci crede niente, se no sospetto e fiducia giù; la seconda scusa è più difficile), davo un'occhiata (sospetto), posso salire? (stessa percentuale di "Posso entrare?", un sì = ospite con `VisitRules.invite`), non sono affari tuoi (ostilità su di un grado, `refused_at_door`), "[Fai finta di niente e sali]" o Esc (`ThresholdTalk.ignore`: stima, fiducia e sospetto, `refused_at_door`, te lo grida dietro e se sali sei un intruso subito, senza il tempo per tornare giù). La domanda vale `ASK_AGAIN_HOURS`: chi dopo `GRACE_HOURS` è ancora oltre la soglia e non è ospite è un intruso (`WorldState.report_intrusion`, una volta per visita insieme a `_remember_entry`). Chi ha fiducia da `VisitRules.WELCOME_TRUST` passa; con chi non gli rivolge più la parola salta la domanda. A locale chiuso vale la regola di prima (è già casa d'altri).

È il primo aggancio della scheda 20, fatto con le quote perché le stanze vere (`RoomMap`) arrivano con le piante nuove; allora la soglia sarà la porta della parte privata e questa regola passerà a `RoomRules`.

Dove: `sim/property/threshold_rules.gd`, `sim/dialogue/threshold_talk.gd`, `WorldProperty.threshold_public()` / `threshold_step()`, `_watch_threshold` in `actors/npc/perception.gd`. Prove: `tests/unit/test_threshold.gd`, `tests/soak/soglia_privata.gd` (in CI con `tools/ci/soglia_privata.sh`).

## Stanze e allerta (regole pronte, non ancora collegate)

Dove: `sim/world/room_info.gd`, `sim/world/room_map.gd`, `sim/property/room_rules.gd`, `sim/property/room_watch.gd`, `sim/perception/alertness.gd`, `sim/items/world_items.gd`; progetto e piano degli agganci in `docs/schede/20_case_e_stanze.md` (versione 0.10).

Sono **regole pure con i loro test**, che niente chiama ancora: nel gioco oggi vale quello scritto sopra. Chi le collega (PR H2–H6 della scheda) aggiorna questa sezione e toglie l'avviso.

- **Stanze** (`RoomInfo`, `RoomMap`): ogni edificio diviso in stanze con padrone e livello (`OPEN` all'aperto, `PUBLIC`, `GUESTS`, `PRIVATE`, `FORBIDDEN`), scritte dal generatore in `data/terreno/stanze.json` nelle coordinate dell'edificio. `RoomMap.room_at(posizione)`: un punto in una scatola; vince il chiuso sull'aperto e la stanza più piccola. `check()` trova gli errori del generatore.
- **In casa** (`RoomRules.is_in_house()`): la sola definizione. Al chiuso, in una stanza con padrone che adesso è riservata. Orti e cortili (`OPEN`) non sono mai casa: lì vale solo "Attorno a casa" (decisione dell'utente, 05/12/2026). Una stanza `PUBLIC` chiusa con un padrone vale come privata; le stanze degli ospiti di notte pure.
- **Chi può starci** (`RoomRules.verdict()`): libero, di casa, ospite, ospite fuori posto, intruso, proibito. Per id: vale anche tra abitanti. Nella stanza proibita non entra nemmeno chi abita lì, solo il padrone e i `keepers`. Aprire un mobile vuole più fiducia che stare nella stanza (`may_open()`).
- **A gradini** (`RoomRules.step()`, stato in `RoomWatch`): conta il tempo sotto gli occhi del padrone; ti rimanda di là, chiede, ti mette alla porta, e solo se resti scatta l'intrusione (da applicare con `WorldState.report_intrusion()`). Di notte o in una stanza privata niente domande; nella stanza proibita basta farsi vedere. La pazienza viene da carattere, stima, volte precedenti e allerta. Situazioni facoltative: `stanza_di_la_no`, `stanza_chiede`, `stanza_fuori`, `stanza_proibita`, `stanza_basta`.
- **Allerta** (`Alertness`): `level` (l'allarme del momento, cala in ore) e `unease` (l'inquietudine, resta giorni). Uno stimolo è una riga in `STIMULI`. Effetti da leggere: `attention_factor()`, `patience_factor()`, `locks_door()`, `hides_spare_key()`, `sleeps_lightly()`, `check_pull()` per l'azione `controllare`, `respond()` (tende l'orecchio, va a vedere, si chiude in casa, corre a chiamare, scappa) secondo fegato e carattere. Si attacca tra abitanti (`catch_from()`).
- **Oggetti per terra** (`WorldItems`): dove sono, da quando, chi li ha messi lì, e il loro posto (`out_of_place()`: spostati o spariti). È il registro del debito S-a.

Prove: `test_rooms.gd`, `test_alertness.gd`, `test_world_items.gd`.

## Visite e bussare

Dove: `sim/property/visit_rules.gd`.

B su una porta d'ingresso → `Door.knock()` → `WorldState.knock_on_door()`; il padrone in casa va alla porta (`NpcDoorVisit`) e apre il dialogo sulla soglia (`DialogueBox.open_for(npc, player, true)`, opzione `DialogueOption.Kind.ASK_ENTER` → `VisitRules.decide()`). Chi viene visto in casa per la prima volta in una visita passa da `WorldState.report_intrusion()` (`VisitRules.on_intruder()`: ospite, di casa o allarme). Situazioni facoltative: `porta_chiede`, `porta_entra`, `porta_rifiuta`, `porta_ostile`, `intruso`, `intruso_amico`. Nuovi sistemi che dipendono dall'essere visti (allerta, proprietà, fiducia) leggono `Awareness`, non rifanno i raggi.

## Botteghe

Dove: `sim/world/shop_rules.gd` (`ShopRules`), stato vivo in `WorldState.shops`.

Una bottega è un luogo con il tag `bottega` (l'osteria di Rosa e Gigi; il negozio della Pina, 7:30–19:30, con la serratura `negozio`: una chiave ce l'ha lei, l'altra Nino, che così rientra anche a bottega chiusa). È **aperta solo se è l'orario del luogo e dentro c'è, sveglio e in piedi, qualcuno che ci lavora** (`NpcDefinition.workplaces`, ruolo `lavoro` di `RoleRules`). `WorldState._update_shops()` la ricalcola dopo ogni tick; quando cambia, la serratura con lo stesso id del luogo (`data/locks/osteria.tres`, chiave `chiave_osteria`: una addosso a Rosa, una a Gigi, una nella credenza; chi lavora in una bottega con la serratura ne ha sempre la chiave, lo controlla `test_role_and_shops.gd`) si chiude o si apre, e il segnale `shop_changed` fa spalancare o chiudere la porta (`Door.shop_id`, scritto da `BOTTEGHE` in `genera_paese.py`). Chiusa, la porta dice "Chiuso: Rosa non c'è" (o "Apre alle 7"); ci entra solo chi ci lavora (con la chiave) oppure chi la scassina o la forza, come una casa. Una bottega chiusa senza serratura è comunque tra i `ctx.locked_places`: gli abitanti non ci vanno a mangiare, a bere o a fare la spesa. Lo stato si salva con il mondo (`shops` nella sezione `mondo`) e al caricamento `WorldState.restore_shops()` lo rimette senza toccare le serrature, che hanno il loro stato: una serratura scassinata a bottega chiusa resta aperta dopo F9, e così la porta di una casa (in F3, "Botteghe"). Da dentro una porta si apre sempre, anche chiusa a chiave, per gli abitanti e per il giocatore: nessuno resta chiuso dentro. L'armeria vicino alla fermata non è una bottega: per scelta dell'utente (02/12/2026) resta un capanno abbandonato con le armi libere, sempre aperto.

## La campana a martello

Dove: `sim/world/bell_alarm.gd` (`BellAlarm`, regole pure, stato in `WorldState.bell`, salvato nella sezione `mondo`), il giro in `WorldState.report_bell_rung()`, chiamato da `world/campana_chiesa.gd` quando il giocatore suona dalla cella del campanile. La sente tutta la valle (`BellAlarm.RADIUS`, segnale `noise_made` di tipo `campana`): ognuno ha la reazione `ALARM` e un colpo all'umore, chi dorme si sveglia. Gli adulti che hanno l'azione `visita` si mettono in agenda "Vedere chi suona la campana" in piazza per un'ora (voce con `place`, come le visite: niente comanda il corpo); i bambini no. Chi è vicino e sveglio lo grida (situazione di frasario facoltativa `campana_martello`). Chi vedeva il campanaro ricorda `rang_bell` con il suo nome, gli altri con "qualcuno"; `rang_bell` è una bravata in `Offense.GRADES` ed è una notizia di paese (`WorldTalk.PUBLIC`). Suonare di nuovo entro `REPEAT_HOURS` fa solo rumore, non un altro allarme.

## Testimoni: bisogna guardare

Dal 13/12/2026 c'è un posto solo che dice chi sta guardando qualcuno: `WorldState.seeing(id)` (`WorldProperty.seeing`: sveglio, in piedi, `Awareness.watching`). Lo usano colpi, colpi dell'appuntato, bestie ferite, furti e roba spostata: un controllo nuovo sui testimoni passa da lì, non da un giro scritto a mano sulle menti. Chi è svenuto, moribondo o morto non percepisce niente (`actors/npc/perception.gd` esce subito e spegne `seeing`). La vista parte dalla **testa** (`Npc.gaze_forward()`: se un riflesso gli ha fatto girare la testa, vede da quella parte), e il raggio non si ferma sugli oggetti (strato `Pickup.ITEM_LAYER`) né su un altro personaggio in mezzo (fino a `SEE_PAST`).

`Awareness.detected` ("scoperto", quello che mostra l'indicatore VISTO) resta vero per un paio di secondi dopo che uno è sparito dietro un muro, e finché lo si sente muoversi. Per fare da **testimone** di una cosa (colpi, spari, bestie ferite, borseggi, roba portata via) non basta: serve `Awareness.watching(now)`, cioè scoperto e sotto gli occhi adesso o un attimo fa (`GLANCE_HOURS`). Il registro della partita scrive per ogni fatto del giocatore chi erano i testimoni, a che distanza, se lo guardavano, se lui era in piedi o accovacciato e cosa diceva l'indicatore (`RumorBus.fact_witnessed` → `GameLogEvents`); se l'indicatore diceva NASCOSTO o un testimone non guardava, una riga di AVVISO.

**Armi**: conta solo quello che uno ha in mano (`ArmedRules.BELT_SHOWS` falso): un'arma nella barra rapida non si vede addosso, quindi nessuno la nota.

**Paura di un'arma, non di un ladro** (rapporto delle prove del 13/12/2026): `NpcVoice.reaction_line` chiede ad `ArmedRules.situation_for(mind, other, level)`: se lo ricorda armato o a sparare e non gli ha visto rubare niente, la battuta è `arma_fuga` (scappa) o `arma_ostile` (lo caccia), ripiego in `ArmedRules.FEAR_LINES`, non più quelle del furto.
