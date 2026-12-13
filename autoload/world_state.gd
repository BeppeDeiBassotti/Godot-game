extends Node
## Autoload "WorldState": registro di NPC, luoghi e indicatori del paese.
## Fa anche i tick cognitivi degli NPC, sfalsati nel tempo.

## Secondi reali tra due tick cognitivi di uno stesso NPC (sfalsati a caso).
const TICK_MIN_SECONDS := 0.5
const TICK_MAX_SECONDS := 2.0
const LOCKS_DIR := "res://data/locks/"

## Un rumore (scasso, colpi): per l'audio e per chi vuole reagire. `kind`: &"scasso", &"forzare".
signal noise_made(position: Vector3, radius: float, kind: StringName)
## Qualcuno ha visto `thief_id` prendere roba di `victim_id` (i corpi dei testimoni reagiscono).
signal theft_witnessed(thief_id: StringName, victim_id: StringName, witnesses: Array[StringName])
## Qualcuno (`visitor`, il nodo) ha bussato alla porta di casa di `owner_id`.
signal door_knocked(owner_id: StringName, visitor_id: StringName, door: Node3D, visitor: Node3D)
## `owner_id` ha trovato `intruder_id` in casa sua: `reaction` è VisitRules.Intrusion.
signal intruder_found(owner_id: StringName, intruder_id: StringName, reaction: int)
## `owner_id` si è accorto che gli manca `item_id` (sospettato: &"" se nessuno).
signal thing_missed(owner_id: StringName, item_id: StringName, suspect: StringName)
## Qualcuno ha in mano, si porta via o ha rimesso a posto una cosa d'altri (Offense):
## `lines` = chi dice cosa (npc_id -> situazione di Offense.LINES).
@warning_ignore("unused_signal")
signal thing_meddled(taker_id: StringName, owner_id: StringName, item_id: StringName, lines: Dictionary)
## Il padrone `owner_id` dice qualcosa a `who`, fermo da un pezzo attorno a casa sua
## (YardRules): `situation` = cortile_saluto, cortile_chiede, cortile_via, cortile_basta.
@warning_ignore("unused_signal")
signal yard_event(owner_id: StringName, who: StringName, situation: StringName)
## `npc_id` ha trovato il corpo di `dead_id` (WorldCombat.check_corpses).
@warning_ignore("unused_signal")
signal corpse_found(npc_id: StringName, dead_id: StringName)
## `npc_id` corre a dire del morto `dead_id` a chi di dovere (LawRules).
@warning_ignore("unused_signal")
signal report_started(npc_id: StringName, dead_id: StringName)
## `informer_id` ha detto a `listener_id` (l'appuntato, il sindaco, o chi ha trovato) che
## `dead_id` è morto; `culprit` = chi ha visto ammazzarlo (&"" = non l'ha visto).
## È l'aggancio per la legge: chi fa l'autorità reagisce da qui.
@warning_ignore("unused_signal")
signal death_reported(informer_id: StringName, listener_id: StringName, dead_id: StringName, culprit: StringName)
## `accuser_id` ha messo in guardia `listener_id` su `about` (Offense.Verdict).
@warning_ignore("unused_signal")
signal denounced(accuser_id: StringName, listener_id: StringName, about: StringName, verdict: int)
## `attacker_id` ha colpito `victim_id`: `reactions` = id dell'NPC (vittima o testimone)
## -> Hostility.Level scelto. I corpi dicono la loro battuta (NpcVoice).
## Un abitante ha visto il giocatore armato e lo dice ad alta voce (NpcVoice):
## situazione di frasario `mondo_arma_*` e segnaposto (WorldTalk.LINES fa da ripiego).
## Un legame tra due abitanti è cambiato: `what` = Bonds.TOGETHER, Bonds.LET_DOWN o &"broke_up".
signal bond_changed(a_id: StringName, b_id: StringName, what: StringName)
## Il giocatore ha origliato una voce da `speaker_id`.
signal overheard(memory: Memory, speaker_id: StringName, listener_id: StringName)
## Una bottega ha aperto o chiuso (ShopRules): la porta la segue.
signal shop_changed(place_id: StringName, open: bool)
## Un salvataggio è stato appena caricato: chi mostra lo stato (porte, luci, interfaccia) si riallinea.
@warning_ignore("unused_signal")
signal loaded
## Un debito è nato, cambiato o stato saldato (per chi li mostra: taccuino, F3).
@warning_ignore("unused_signal")
signal debts_changed
## Una cosa che un abitante ha percepito, saputo o deciso (scheda 26: sparo_visto,
## sparo_sentito, aggressione_vista, grido_sentito, riferisce, decide, fugge, va_a_vedere,
## arriva_e_vede, chiede_spiegazioni, grida, ci_ripensa, avverte_autorita, autorita_sa,
## bestia_uccisa_vista, affronta, non_lo_trova, si_sveglia, messaggero_fermato, versione, resta_in_guardia).
## Lo ascolta il registro di gioco. `detail`: StringName per persone e luoghi, float per le distanze.
@warning_ignore("unused_signal")
signal npc_event(npc_id: StringName, kind: StringName, detail: Dictionary)
signal armed_seen(npc_id: StringName, situation: StringName, values: Dictionary)
@warning_ignore("unused_signal")
signal hit_reported(attacker_id: StringName, victim_id: StringName, knocked_out: bool, reactions: Dictionary)
## Un abitante è morto (per sempre) o è stato soccorso, o qualcuno va a soccorrerlo.
@warning_ignore("unused_signal")
signal agent_died(npc_id: StringName, killer_id: StringName)
@warning_ignore("unused_signal")
signal rescued(victim_id: StringName, rescuer_id: StringName)
@warning_ignore("unused_signal")
signal rescue_started(rescuer_id: StringName, victim_id: StringName)
## Un lavoro della casa della zia è finito (scheda 21): il cantiere cambia aspetto.
@warning_ignore("unused_signal")
signal house_job_done(job_id: StringName)

var minds: Dictionary = {}        # npc_id -> NpcMind
var places: Dictionary = {}       # place_id -> PlaceInfo
## Dove finiscono i muri di ogni edificio (le scatole le registra world/navigazione.gd).
var buildings := BuildingZones.new()
var npc_places: Dictionary = {}   # npc_id -> place_id (&"" se in cammino)
var npc_positions: Dictionary = {}
## I corpi dei morti: id -> posizione (la dice il corpo, Npc). Chi ci arriva vicino lo trova.
var corpses: Dictionary = {}
var households: Dictionary = {}     # place_id della casa -> Household  # npc_id -> Vector3
## Le botteghe (ShopRules): place_id -> aperta adesso. Si rifà da chi c'è al banco.
var shops: Dictionary = {}
var rng := RandomNumberGenerator.new()
## Giocatore e NPC: id -> AgentState (inventario e, in futuro, bisogni).
var agents: Dictionary = {}
## Registro degli oggetti: assegna id unici e salvabili.
var items := ItemRegistry.new()
## Gli animali con un nome e un padrone: se mancano, da quando (sim/nature/animal_registry.gd).
var animals := AnimalRegistry.new()
## Spari ed esplosioni già raccontati, per non fare di una raffica trenta ricordi.
var gunfire := Gunfire.new()
## La campana suonata a martello dal giocatore (BellAlarm): quando, per non ripetere l'allarme.
var bell := BellAlarm.new()
## Chi è morto in paese (per sempre: scheda 2, C4).
var deaths := DeathRegistry.new()
## Le menti di chi è morto: non pensano più, ma i ricordi degli altri le nominano.
var dead_minds: Dictionary = {}
## Colpi, spari, morte e soccorso (aiutante: autoload/world_combat.gd).
var combat := WorldCombat.new(self)
## Roba d'altri, cortili, e chi mette in guardia i vicini (vedi WorldProperty).
var property := WorldProperty.new(self)
## Le sezioni del salvataggio che riguardano la simulazione (aiutante: autoload/world_save.gd).
var saving := WorldSave.new(self)
## Il salto di tempo dal menu di pausa (aiutante: autoload/world_skip.gd).
var skipping := WorldSkip.new(self)
## Serrature di porte e contenitori (data/locks/*.tres + stato vivo).
var locks := LockRegistry.new()
## I segreti (scheda 18): patti e conseguenze già scattate; i modelli stanno in
## SecretCatalog, chi sa cosa nelle menti e in player_knowledge.clues.
var secrets := SecretBook.new()
## La legge (scheda 15): chi l'appuntato insegue, chi ha già pagato, chi è in cella.
var law := LawBook.new()
## Le porte della legge: casi, multe, cella, cauzione, evasioni (autoload/world_law.gd).
var policing := WorldLaw.new(self)
## Le emergenze in corso e cosa ne sa ognuno (scheda 26, sim/alarm/); la colla è `alarm_watch`.
var alarms := AlarmBook.new()
var alarm_watch := WorldAlarm.new(self)
## Il registro dei debiti: chi deve quanto a chi (sim/economy/debt_book.gd), e le sue
## porte in paese: saldi, solleciti, credito perso, prestiti (autoload/world_debts.gd).
var debts := DebtBook.new()
var lending := WorldDebts.new(self)
## Le ordinanze del sindaco e il registro dei patentini (scheda 17, data/ordinanze/).
var ordinances := OrdinanceBook.new()
## Chi viola le ordinanze e chi lo vede; il patentino dal sindaco (autoload/world_ordinances.gd).
var ordinance_watch := WorldOrdinances.new(self)
## La casa della zia (scheda 21): a che punto sono i lavori (si salva nella sezione `casa`)
## e i modelli dei lavori (data/casa/, non hanno stato).
var house := HouseState.new()
var house_jobs := RenovationCatalog.load_all()
## Le porte dei lavori: posare i materiali, lavorare, l'aiuto degli abitanti (autoload/world_house.gd).
var house_works := WorldHouse.new(self)
## Le scene scritte a mano (scheda 19): quali sono successe e com'è finita ognuna (si
## salva nella sezione `scene`), e la colla che le fa girare (autoload/world_scenes.gd).
var scenes := SceneBook.new()
var scene_works := WorldScenes.new(self)
## Porte aperte e stufe accese (i nodi le scrivono qui e le rileggono dopo un caricamento).
var fixtures := FixtureStates.new()
## Quello che sa il giocatore: argomenti sbloccati, voci sentite (vedi PlayerKnowledge).
var player_knowledge := PlayerKnowledge.new()
## Le missioni (docs/sistemi/missioni.md): a che punto è il giocatore (si salva nella
## sezione `missioni`) e i modelli di data/missioni/ (senza stato).
var quests := QuestLog.new()
var quest_defs := QuestRules.load_all()
## Il Lungo e il giocatore (StalkerRules): inquietudine, avvistamenti, notti.
var stalker := StalkerState.new()
## L'orda a ondate dell'arena degli zombie (WaveRules): ondata in corso e primati.
var waves := WaveState.new()
## Il Lungo si accende dal menu di pausa: di base è spento (per chi non ama l'horror). È una
## preferenza di chi gioca, non della partita: sta in GAME_SETTINGS_PATH, non nel salvataggio.
var stalker_enabled := false
const GAME_SETTINGS_PATH := "user://impostazioni_gioco.cfg"
## Contenitori (comodini, bauli, frighi): id -> {inventory, place, owner}.
var containers: Dictionary = {}

var _next_tick_in: Dictionary = {}     # npc_id -> secondi reali
## La fotografia del mondo condivisa dai tick dello stesso fotogramma (_context()).
var _frame_ctx: WorldContext = null
var _last_tick_hours: Dictionary = {}  # npc_id -> ore di gioco totali


func _ready() -> void:
	# la partita comincia da forestiero: il giocatore non conosce nessuno (Acquaintance)
	player_knowledge.knows_everyone = false
	for file in DirAccess.get_files_at(LOCKS_DIR):
		var path := LOCKS_DIR + file.trim_suffix(".remap")
		if path.ends_with(".tres"):
			locks.register(load(path) as LockDefinition)
	ordinance_watch.post_all()
	GameClock.hour_changed.connect(_on_hour_secrets)
	var cfg := ConfigFile.new()
	if cfg.load(GAME_SETTINGS_PATH) == OK:
		stalker_enabled = bool(cfg.get_value("gioco", "lungo", false))


## Dopo un caricamento: dimentica i conti del momento (tick, porte già allineate,
## blocchi recenti), così il primo tick non vede un salto di ore.
func forget_runtime() -> void:
	var now := GameClock.time.total_hours
	for id: StringName in _last_tick_hours.keys():
		_last_tick_hours[id] = now
	# le serrature hanno il loro stato salvato: non si riallineano all'abitudine di casa
	# (una porta scassinata resta aperta finché il padrone non decide di richiudere)
	for id: StringName in minds:
		_doors_synced[id] = true
	stuck_log.clear()


## Dopo un caricamento: le botteghe tornano com'erano al salvataggio (`saved`: place_id
## -> aperta), senza toccare le serrature, che hanno il loro stato salvato: una
## serratura scassinata a bottega chiusa resta aperta. Chi manca in `saved` (un
## salvataggio vecchio) parte da chi c'è al banco adesso. Poi _update_shops() riprende
## dai cambiamenti, come sempre.
func restore_shops(saved: Dictionary) -> void:
	shops = ShopRules.states(places, GameClock.time.hour(), minds)
	for id: StringName in shops:
		if saved.has(String(id)):
			shops[id] = bool(saved[String(id)])


func register_place(info: PlaceInfo) -> void:
	places[info.id] = info


## Il luogo con `tag` più vicino a `pos` entro `radius` metri (null se nessuno).
func place_with_tag_near(pos: Vector3, tag: StringName, radius: float) -> PlaceInfo:
	var best: PlaceInfo = null
	for p: PlaceInfo in places.values():
		if p.tags.has(tag) and p.position.distance_to(pos) <= radius and (best == null or p.position.distance_to(pos) < best.position.distance_to(pos)):
			best = p
	return best


func place_position(place_id: StringName, fallback: Vector3) -> Vector3:
	var p: PlaceInfo = places.get(place_id)
	return p.position if p != null else fallback


func register_agent(agent: AgentState) -> void:
	if not agents.has(agent.id) and agent.id == AgentState.PLAYER_ID:
		Money.give_start(agent)  # gli abitanti li hanno già da NpcMind.from_definition()
	agents[agent.id] = agent


## L'AgentState di `id`, creato e registrato se non c'è ancora (es. il giocatore).
func agent_for(id: StringName) -> AgentState:
	if not agents.has(id):
		register_agent(AgentState.create(id))
	return agents[id]


func register_npc(mind: NpcMind) -> void:
	minds[mind.npc_id] = mind
	Household.join(mind, households)
	# il padrone di una casa con più abitanti è quello della serratura, non chi arriva prima
	var home := mind.household
	if home != null and locks.definition(home.house_id) != null and home.has_member(locks.definition(home.house_id).owner_id):
		home.owner_id = locks.definition(home.house_id).owner_id
	if mind.agent != null:
		register_agent(mind.agent)
	npc_places[mind.npc_id] = &""
	_next_tick_in[mind.npc_id] = rng.randf_range(0.0, TICK_MAX_SECONDS)
	_last_tick_hours[mind.npc_id] = GameClock.time.total_hours
	mind.talked_with.connect(RumorBus.conversation.bind(mind.npc_id))
	mind.goal_changed.connect(_on_goal_changed.bind(mind))
	house_works.teach(mind)
	mind.commitment_resolved.connect(_on_commitment_resolved.bind(mind))
	mind.broke_up.connect(_on_broke_up.bind(mind))


## Un contenitore si registra qui all'avvio. L'Inventory deve avere owner_id = `id`,
## così la storia di un oggetto dice in quale contenitore sta.
## I mobili di `owner_id` nel luogo dove si trova adesso (quello che può vendere lì).
func stock_of(owner_id: StringName) -> Array[Inventory]:
	var out: Array[Inventory] = []
	var here: StringName = npc_places.get(owner_id, &"")
	for id: StringName in containers:
		if containers[id]["owner"] == owner_id and here != &"" and containers[id]["place"] == here:
			out.append(containers[id]["inventory"])
	return out


func register_container(id: StringName, inventory: Inventory, place_id: StringName, owner_id: StringName) -> void:
	containers[id] = {"inventory": inventory, "place": place_id, "owner": owner_id}


## id contenitore -> id proprietario.
func container_owners() -> Dictionary:
	var out := {}
	for id: StringName in containers:
		out[id] = containers[id]["owner"]
	return out


## Un rumore in `pos`: lo sentono gli NPC entro `radius` metri, e `fact`
## (se c'è) diventa un loro ricordo (R6: passa da RumorBus.report()).
func make_noise(pos: Vector3, radius: float, kind: StringName, fact: Memory = null) -> void:
	noise_made.emit(pos, radius, kind)
	var witnesses: Array[StringName] = []
	for npc_id: StringName in npc_positions:
		if pos.distance_to(npc_positions[npc_id]) <= radius:
			witnesses.append(npc_id)
	if fact != null and not witnesses.is_empty():
		RumorBus.report(fact, witnesses)


## Un fatto visto da qualcuno (lo chiama RumorBus.report, da cui passano furti, scassi,
## intrusi e voci messe in giro): l'unico aggancio con cui il regista viene a sapere di
## quello che succede senza di lui.
func notable(fact: Memory, witnesses: Array[StringName]) -> void:
	if fact != null and not witnesses.is_empty():
		Director.logic.notable(GameClock.time.total_hours, fact.emotional_weight)


## Il luogo in cui si trova chi sta in `pos` (R9: dalla posizione, vedi PlaceLocator).
## `preferred` è il luogo dove sta andando, che vince se è entro `radius`.
func place_at(pos: Vector3, radius: float, preferred: StringName = &"") -> StringName:
	return PlaceLocator.place_at(pos, places, radius, preferred)


func set_npc_place(npc_id: StringName, place_id: StringName) -> void:
	npc_places[npc_id] = place_id


## Dove si trova il giocatore, detto dal suo corpo (Character): gli NPC lo leggono da ctx.player_place.
var player_place: StringName = &""
## E la sua posizione (aggiornata insieme al luogo, qualche volta al secondo).
var player_position := Vector3.ZERO
## L'attività che il giocatore sta facendo a un mobile di casa (dormire sul materasso,
## bere al rubinetto, il secchio): la stessa NpcAction degli abitanti, data/attivita/.
## null = niente. La scrive il mobile (world/), la legge _tick_player().
var player_doing: NpcAction = null
var _player_last_hours := -1.0


## Un NPC è rimasto bloccato e ha rinunciato alla meta: resta nel registro
## (gli ultimi STUCK_LOG_SIZE) per il pannello di debug e per i test.
const STUCK_LOG_SIZE := 20
var stuck_log: Array[Dictionary] = []


func report_stuck(npc_id: StringName, pos: Vector3, target: StringName) -> void:
	stuck_log.append({"npc": npc_id, "position": pos, "target": target, "hours": GameClock.time.total_hours})
	if stuck_log.size() > STUCK_LOG_SIZE:
		stuck_log.pop_front()


func set_npc_position(npc_id: StringName, pos: Vector3) -> void:
	npc_positions[npc_id] = pos


## Vero se `npc_id` è adesso in un luogo di casa sua (o di chi ci abita con lui).
func is_at_home(npc_id: StringName) -> bool:
	var here: PlaceInfo = places.get(npc_places.get(npc_id, &""))
	return here != null and Household.same_home(here.owner_id, npc_id, households)


## Aggiorna luci e serratura della casa di un NPC (chiamata dopo ogni suo tick).
var _doors_synced: Dictionary = {}  # npc_id -> true dopo il primo allineamento della porta


func _update_household(mind: NpcMind) -> void:
	if mind.household == null:
		return
	var home := {}
	var asleep := {}
	for id: StringName in mind.household.members:
		var m: NpcMind = minds.get(id)
		if m != null:
			home[id] = is_at_home(id)
			asleep[id] = m.is_asleep()
	var was_locked := mind.household.door_locked
	mind.household.update_family(GameClock.time.hour(), home, asleep)
	# La porta vera (LockRegistry) segue l'abitudine solo quando il padrone decide di
	# chiudere o aprire: se nel frattempo qualcuno l'ha aperta o forzata, resta così.
	if mind.household.door_locked != was_locked or not _doors_synced.has(mind.npc_id):
		_doors_synced[mind.npc_id] = true
		locks.set_locked(mind.household.house_id, mind.household.door_locked)
	elif mind.household.door_locked and home.get(mind.npc_id, false) and not mind.is_asleep() \
			and not locks.is_locked(mind.household.house_id) and not locks.is_broken(mind.household.house_id):
		# qualcuno l'ha aperta (una chiave, uno scasso): chi è in casa sveglio se ne accorge
		# e rigira la chiave. Una serratura forzata resta rotta finché non si ripara.
		locks.set_locked(mind.household.house_id, true)


## Apre e chiude le botteghe secondo chi c'è al banco (ShopRules). Come per le case, la
## serratura vera (stesso id del luogo) cambia solo quando cambia la bottega: se intanto
## qualcuno l'ha scassinata o forzata, resta così.
func _update_shops() -> void:
	var now := ShopRules.states(places, GameClock.time.hour(), minds)
	for id: StringName in now:
		if shops.get(id) == now[id]:
			continue
		shops[id] = now[id]
		if locks.has_lock(id):
			locks.set_locked(id, not now[id])
		shop_changed.emit(id, now[id])


## Vero se il luogo è aperto: una bottega solo con qualcuno al banco, gli altri a orario.
func is_shop_open(place_id: StringName) -> bool:
	if shops.has(place_id):
		return shops[place_id]
	var p: PlaceInfo = places.get(place_id)
	return p == null or p.is_open(GameClock.time.hour())


## Cosa c'è scritto sulla porta di una bottega chiusa.
func shop_closed_text(place_id: StringName) -> String:
	var names: Array[String] = []
	for id in ShopRules.keepers(place_id, minds):
		names.append((minds[id] as NpcMind).first_name())
	return ShopRules.closed_text(places.get(place_id), GameClock.time.hour(), names)


## Un obiettivo riuscito che riguardava un altro abitante lascia il segno anche a lui:
## un'intenzione realizzata (SocialIntentions.carry_out) o una visita che fa bene
## (GoalTriggers.comfort).
func _on_goal_changed(event: GoalBook.Event, goal: Goal, mind: NpcMind) -> void:
	house_works.on_goal(mind, event, goal)
	var other: NpcMind = minds.get(goal.about)  # null se non è un abitante, o se è morto
	if event != GoalBook.Event.ACHIEVED or other == null:
		return
	var def: GoalDefinition = mind.goals.definitions.get(goal.goal_id)
	if def != null and def.intention == Intention.SPITE:
		_spite(mind, other)
	elif def != null and def.intention != &"":
		SocialIntentions.carry_out(mind, other, def.intention, GameClock.time.total_hours, items)
	else:
		GoalTriggers.comfort(def, goal, mind.npc_id, other, GameClock.time.total_hours)


## Un abitante è arrivato a casa di un altro per fargli un dispetto (NpcTheft): se non
## c'è il padrone gli porta via qualcosa dai mobili, e il furto passa dalla porta di tutti
## i furti. Chi era in casa sveglio l'ha visto.
func _spite(thief: NpcMind, victim: NpcMind) -> void:
	var home := victim.home_place
	var present: Array[StringName] = []
	for id: StringName in minds:
		var other: NpcMind = minds[id]
		if id != thief.npc_id and npc_places.get(id, &"") == home and not other.is_asleep() and not other.is_knocked_out():
			present.append(id)
	if _owner_at_home(victim) and not present.has(victim.npc_id):
		present.append(victim.npc_id)  # è di sotto o in un'altra stanza: c'è
	var stock: Array[Inventory] = []
	for id: StringName in containers:
		if containers[id]["owner"] == victim.npc_id:
			stock.append(containers[id]["inventory"])
	var got := NpcTheft.carry_out(thief, victim, stock, present, GameClock.time.total_hours, rng)
	if not got.is_empty():
		report_item_taken(thief.npc_id, got["item"], home, got["seen_by"])


## Il padrone è tra i muri di casa sua (anche a un altro piano), dalla posizione.
func _owner_at_home(victim: NpcMind) -> bool:
	var home: PlaceInfo = places.get(victim.home_place)
	if home == null or not npc_positions.has(victim.npc_id):
		return false
	return NpcTheft.owner_in_building(buildings.building_at(home.position), buildings.building_at(npc_positions[victim.npc_id]))


## Chi ha in agenda il dispetto e trova il padrone in casa (anche di sotto, al lavoro)
## ci rinuncia per oggi invece di salirgli in camera: riproverà un altro giorno.
func _check_spite_visit(mind: NpcMind) -> void:
	var now := GameClock.time.total_hours
	var due := mind.agenda.due(now)
	if due.is_empty() or due.get("goal", "") == "":
		return
	var def: GoalDefinition = mind.goals.definitions.get(StringName(due["goal"]))
	var goal := mind.goals.find(StringName(due["goal"]))
	if def == null or goal == null or def.intention != Intention.SPITE:
		return
	var victim: NpcMind = minds.get(goal.about)
	if victim != null and not victim.is_asleep() and _owner_at_home(victim):
		Agenda.give_up(due, now)


## Un impegno preso in due (invito) si è chiuso: resta il ricordo della serata o della buca.
func _on_commitment_resolved(entry: Dictionary, mind: NpcMind) -> void:
	var other: NpcMind = minds.get(StringName(entry.get("with", "")))
	if entry.get("with", "") == String(AgentState.PLAYER_ID):
		SocialIntentions.after_date_with_player(mind, entry, GameClock.time.total_hours, rng)
	elif other != null:
		SocialIntentions.after_date(mind, entry, other, GameClock.time.total_hours, rng)
		_settle_bond(mind, other)
		_settle_bond(other, mind)
		_seen_courting(mind, other)


## Una serata con chi gli piace, quando uno dei due è sposato con un terzo: chi c'era
## l'ha visto ("fa il filo a Ines"), e da lì la voce arriva anche al marito o alla
## moglie (Bonds.spouse_jealousy).
func _seen_courting(a: NpcMind, b: NpcMind) -> void:
	if Bonds.attraction(a, b.npc_id) < Bonds.CRUSH:
		return
	var married := false
	for m: NpcMind in [a, b]:
		var p := Bonds.partner_of(m)
		married = married or (p != &"" and p != a.npc_id and p != b.npc_id)
	if not married:
		return
	var place: StringName = npc_places.get(a.npc_id, &"")
	var witnesses: Array[StringName] = []
	for id: StringName in minds:
		if place != &"" and id != a.npc_id and id != b.npc_id and npc_places.get(id, &"") == place and not (minds[id] as NpcMind).is_asleep():
			witnesses.append(id)
	if not witnesses.is_empty():
		RumorBus.report(RumorBus.make_fact(a.npc_id, Bonds.VERB_FLIRTED, b.npc_id, place, -5.0), witnesses)


## Dopo una serata in due: si mettono insieme, o uno si dichiara e l'altro dice di no
## (Bonds.settle). Il fatto lo sanno i due e chi è lì con loro, e da lì gira.
func _settle_bond(a: NpcMind, b: NpcMind) -> void:
	var what := Bonds.settle(a, b, GameClock.time.total_hours)
	if what == &"":
		return
	var place: StringName = npc_places.get(a.npc_id, &"")
	var witnesses: Array[StringName] = [a.npc_id, b.npc_id]
	for id: StringName in minds:
		if place != &"" and npc_places.get(id, &"") == place and not witnesses.has(id) and not (minds[id] as NpcMind).is_asleep():
			witnesses.append(id)
	if what == Bonds.TOGETHER:
		RumorBus.report(RumorBus.make_fact(a.npc_id, Bonds.VERB_TOGETHER, b.npc_id, place, 25.0), witnesses)
	else:
		witnesses.erase(a.npc_id)  # a chi ci è rimasto male il ricordo l'ha già lasciato Bonds
		RumorBus.report(RumorBus.make_fact(b.npc_id, Bonds.VERB_LET_DOWN, a.npc_id, place, -20.0), witnesses)
	bond_changed.emit(a.npc_id, b.npc_id, what)


## `mind` ha lasciato `other_id` (Bonds.daily): la storia finisce anche per l'altro, e si sa.
func _on_broke_up(other_id: StringName, mind: NpcMind) -> void:
	var other: NpcMind = minds.get(other_id)
	if other == null:
		return
	Bonds.left(other, mind.npc_id, GameClock.time.total_hours)
	RumorBus.report(RumorBus.make_fact(mind.npc_id, Bonds.VERB_LEFT, other_id, npc_places.get(mind.npc_id, &""), -30.0), [mind.npc_id] as Array[StringName])
	bond_changed.emit(mind.npc_id, other_id, &"broke_up")


## Il giocatore era a portata d'orecchio mentre `speaker_id` raccontava una voce a un
## altro abitante (`listener_id`): ora la sa anche lui (una volta sola per voce).
func overhear(memory: Memory, speaker_id: StringName, listener_id: StringName = &"") -> void:
	if player_knowledge == null or player_knowledge.rumors.knows(memory.key()):
		return
	player_knowledge.hear(memory.retold(speaker_id, 0.0, rng), GameClock.time.total_hours)
	overheard.emit(memory, speaker_id, listener_id)


## id dell'abitante -> età (per Bonds).
func ages() -> Dictionary:
	var out := {}
	for id: StringName in minds:
		out[id] = (minds[id] as NpcMind).age
	return out


## Una fotografia nuova del mondo per chi la chiede da fuori (dialoghi, regista, salti di
## tempo: chi la modifica, come WorldSkip, ne ha una sua). Dentro _process i tick e i
## controlli dello stesso fotogramma ne usano una sola (_context()): costa circa un
## quinto di un tick, rifarla per ogni controllo era la voce più cara dopo la mente.
func make_context() -> WorldContext:
	var ctx := WorldContext.new()
	ctx.day = GameClock.time.day()
	ctx.hour = GameClock.time.hour()
	ctx.npc_places = npc_places.duplicate()
	ctx.npc_positions = npc_positions.duplicate()
	ctx.places = places
	ctx.households = households
	ctx.items = items
	ctx.animals = animals
	ctx.player_place = player_place
	ctx.player = agents.get(AgentState.PLAYER_ID)
	ctx.secrets = secrets
	ctx.agents = agents
	ctx.stalker = stalker if stalker_enabled else null  # spento: in paese non se ne parla
	ctx.ordinances = ordinances
	ctx.quests = quests
	ctx.quest_defs = quest_defs
	ctx.debts = debts
	ctx.minds = minds
	ctx.house = house
	ctx.house_jobs = house_jobs
	ctx.buildings = buildings
	# un giro solo sulle menti: età (Bonds), umore in faccia, chi dorme, chi è in cella
	for id: StringName in minds:
		var mind: NpcMind = minds[id]
		ctx.ages[id] = mind.age
		ctx.moods[id] = mind.satisfaction
		if mind.is_asleep():
			ctx.asleep[id] = true
		if law.is_jailed(id):
			ctx.jailed[id] = true
	for id in locks.locked_ids():
		if places.has(id):
			ctx.locked_places[id] = locks.definition(id).owner_id
	for id: StringName in shops:
		ctx.on_duty[id] = ShopRules.keepers_on_duty(id, minds)
		# una bottega chiusa senza serratura: non ci entra nessuno, tranne chi ci lavora
		if not shops[id] and not ctx.locked_places.has(id):
			var keepers := ShopRules.keepers(id, minds)
			ctx.locked_places[id] = keepers[0] if not keepers.is_empty() else &""
	ctx.rng = rng
	ctx.alarms = alarms
	return ctx


## La fotografia del fotogramma in corso: dentro _process è una sola per tutti i tick e
## i controlli (nessuno di loro la modifica); fuori è nuova come make_context().
func _context() -> WorldContext:
	if _frame_ctx == null:
		return make_context()
	return _frame_ctx


func _process(delta: float) -> void:
	if GameClock.paused:
		return
	for npc_id: StringName in minds:
		_next_tick_in[npc_id] -= delta
		if _next_tick_in[npc_id] > 0.0:
			continue
		_next_tick_in[npc_id] = rng.randf_range(TICK_MIN_SECONDS, TICK_MAX_SECONDS)
		var now := GameClock.time.total_hours
		var delta_hours: float = now - _last_tick_hours[npc_id]
		_last_tick_hours[npc_id] = now
		if _frame_ctx == null:
			_frame_ctx = make_context()
		minds[npc_id].tick(delta_hours, _frame_ctx)
		_update_household(minds[npc_id])
		_check_missing_keys(minds[npc_id])
		_check_armed(minds[npc_id])
		_check_high(minds[npc_id])
		_check_culprit(minds[npc_id])
		_check_act_up(minds[npc_id])
		_check_stolen_items(minds[npc_id])
		property.check_denounce(minds[npc_id])
		combat.check_dead_animals(minds[npc_id])
		combat.check_corpses(minds[npc_id])
		policing.check(minds[npc_id])
		lending.check(minds[npc_id])
		_check_covert_seen(minds[npc_id])
		_check_spite_visit(minds[npc_id])
		ordinance_watch.check(minds[npc_id])
	if _frame_ctx != null:
		_frame_ctx = null
		_update_shops()  # una volta per giro: chi è al banco cambia con i tick appena fatti
	combat.watch_the_fallen(delta)
	alarm_watch.update()
	policing.update()
	_tick_player(GameClock.time.total_hours)


## I bisogni del giocatore calano come quelli degli abitanti (NeedRules.step).
func _tick_player(now: float) -> void:
	var agent: AgentState = agents.get(AgentState.PLAYER_ID)
	if agent == null:
		return
	if agent.needs.is_empty():
		agent.needs = NeedRules.player_needs()
	if _player_last_hours < 0.0 or now < _player_last_hours:
		_player_last_hours = now
		return
	NeedRules.step(agent, now - _player_last_hours, player_doing)
	SubstanceRules.step(agent, now - _player_last_hours, now)  # la canapa mette fame, la cocaina tiene svegli
	_player_last_hours = now


## Un abitante che vede il giocatore armato (ArmedRules.notice): la prima volta del
## giorno resta il ricordo "girava armato", e lo dice ad alta voce.
func _check_armed(mind: NpcMind) -> void:
	# il contesto costa: prima i controlli che non ne hanno bisogno
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	if aw == null or not aw.detected or not ArmedRules.is_due(mind, GameClock.time.total_hours):
		return
	var seen := ArmedRules.notice(mind, _context())
	if seen.is_empty():
		return
	if seen["first"]:
		var fact := RumorBus.make_fact(AgentState.PLAYER_ID, ArmedRules.VERB, mind.npc_id, npc_places.get(mind.npc_id, &""), seen["weight"])
		RumorBus.report(fact, [mind.npc_id] as Array[StringName])
	armed_seen.emit(mind.npc_id, seen["situation"], {"arma": MemoryText.that(seen["item"].display_name)})


## Scheda 24, gioco punitivo: un abitante che vede il giocatore dopo una cosa grave (ha
## sparato in paese, ha ammazzato) torna terrorizzato (Terror.on_culprit_seen) e lo
## grida: chi è lì intorno e sa chi è si rinchiude anche lui. Chi ha fegato lo affronta.
func _check_culprit(mind: NpcMind) -> void:
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	if aw == null or not aw.detected:
		return
	var now := GameClock.time.total_hours
	if not Terror.on_culprit_seen(mind, AgentState.PLAYER_ID, now):
		return
	armed_seen.emit(mind.npc_id, &"rivede_colpevole", {})
	var here: Vector3 = npc_positions.get(mind.npc_id, Vector3.INF)
	for other: NpcMind in minds.values():
		if other != mind and here.distance_to(npc_positions.get(other.npc_id, Vector3.INF)) <= Terror.SHOUT_RADIUS:
			Terror.on_culprit_shouted(other, AgentState.PLAYER_ID, now)


## Un abitante che vede il giocatore ubriaco o fatto (SubstanceSight.notice): la prima
## volta del giorno resta il ricordo "l'ho visto conciato", e lo dice ad alta voce
## (stesso segnale delle armi: NpcVoice cerca la battuta della situazione).
func _check_high(mind: NpcMind) -> void:
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	var player: AgentState = agents.get(AgentState.PLAYER_ID)
	if aw == null or not aw.detected or player == null or player.condition.effects.is_empty():
		return
	if not SubstanceSight.is_due(mind, GameClock.time.total_hours):
		return
	var seen := SubstanceSight.notice(mind, _context())
	if seen.is_empty():
		return
	if seen["first"] and float(seen["weight"]) != 0.0:
		var fact := RumorBus.make_fact(AgentState.PLAYER_ID, SubstanceSight.VERB, mind.npc_id, npc_places.get(mind.npc_id, &""), seen["weight"])
		RumorBus.report(fact, [mind.npc_id] as Array[StringName])
	armed_seen.emit(mind.npc_id, seen["situation"], {})


## Un abitante ubriaco o strafatto combina qualcosa (SubstanceHabits.act_up): la scenata
## a chi gli sta antipatico, o canta e sproloquia; chi c'era se lo ricorda e lo racconta.
func _check_act_up(mind: NpcMind) -> void:
	if mind.agent.condition.effects.is_empty():
		return
	var ctx := _context()
	var done := SubstanceHabits.act_up(mind, ctx)
	if done.is_empty():
		return
	var witnesses: Array[StringName] = done["witnesses"]
	if done["kind"] == &"scenata":
		var other: NpcMind = minds.get(done["with"])
		if other != null:
			SocialIntentions.outburst(mind, other, ctx.total_hours())
	else:
		armed_seen.emit(mind.npc_id, done["situation"], {})
	if not witnesses.is_empty():
		var fact := RumorBus.make_fact(mind.npc_id, SubstanceSight.VERB, &"", npc_places.get(mind.npc_id, &""), SubstanceHabits.WITNESS_WEIGHT)
		RumorBus.report(fact, witnesses)


## Un NPC a casa si accorge se una sua chiave non è più né addosso né nei suoi cassetti.
func _check_missing_keys(mind: NpcMind) -> void:
	var missing := LockRules.missing_keys(mind.npc_id, locks, items, container_owners())
	var at_home: bool = mind.home_place != &"" and npc_places.get(mind.npc_id, &"") == mind.home_place
	for key in LockRules.newly_noticed(missing, at_home, mind.noticed_missing_keys):
		var fact := RumorBus.make_fact(mind.npc_id, &"missing_key", key.item_id, mind.home_place, -30.0)
		RumorBus.report(fact, [mind.npc_id] as Array[StringName])


## Un NPC si accorge, ore dopo, che gli manca qualcosa: dalle tasche (TheftRules)
## o da casa quando ci torna (HomeTheft). Se sospetta di qualcuno, il ricordo ha il
## suo nome (e gira come voce); altrimenti "qualcuno".
func _check_stolen_items(mind: NpcMind) -> void:
	if mind.stolen_items.is_empty():
		return
	var now := GameClock.time.total_hours
	var at_home := is_at_home(mind.npc_id)
	var noticed := TheftRules.newly_noticed(mind, now)
	noticed.append_array(HomeTheft.newly_noticed(mind, now, at_home, _uids_owned_by(mind.npc_id)))
	for rec in noticed:
		var suspect: StringName = rec["suspect"]
		var fact := RumorBus.make_fact(suspect if suspect != &"" else &"qualcuno", &"missing_item", rec["item"], npc_places.get(mind.npc_id, &""), HomeTheft.rumor_weight(suspect))
		if rec.get("seen", false):
			# l'aveva visto portarsela via: non è un sospetto, è un furto
			fact = RumorBus.make_fact(suspect, &"stole_from", mind.npc_id, npc_places.get(mind.npc_id, &""), -60.0)
		RumorBus.report(fact, [mind.npc_id] as Array[StringName])
		thing_missed.emit(mind.npc_id, rec["item"], suspect)


## uid degli oggetti che `owner_id` ha addosso o nei suoi contenitori.
func _uids_owned_by(owner_id: StringName) -> Dictionary:
	var out := {}
	var agent: AgentState = agents.get(owner_id)
	if agent != null:
		for item: ItemInstance in agent.inventory.items:
			out[item.uid] = true
	for id: StringName in containers:
		if containers[id]["owner"] == owner_id:
			for item: ItemInstance in (containers[id]["inventory"] as Inventory).items:
				out[item.uid] = true
	return out


## Qualcuno bussa alla porta di casa di `owner_id` (VisitRules): il padrone, se è in
## casa e sveglio, va ad aprire (il suo corpo ascolta door_knocked).
func knock_on_door(owner_id: StringName, visitor: Character, door: Node3D) -> void:
	var host: NpcMind = minds.get(door_host(owner_id))
	if host == null or visitor == null:
		return
	VisitRules.knock(host, visitor.character_id, GameClock.time.total_hours)
	door_knocked.emit(host.npc_id, visitor.character_id, door, visitor)


## L'ospite di uno di casa è ospite di tutti: chi l'ha fatto entrare l'ha detto agli altri.
func _share_guest(host: NpcMind, visitor_id: StringName) -> void:
	var h := household_of(host.npc_id)
	if h == null:
		return
	for id in h.members:
		var m: NpcMind = minds.get(id)
		if m != null and m != host and m.guests.has(visitor_id):
			host.guests[visitor_id] = maxf(float(host.guests.get(visitor_id, 0.0)), float(m.guests[visitor_id]))


## Chi viene ad aprire alla casa di `owner_id`: il primo di casa che è dentro e
## sveglio (in ordine: padrone, poi gli altri), altrimenti il padrone stesso.
func door_host(owner_id: StringName) -> StringName:
	var h := household_of(owner_id)
	if h == null:
		return owner_id
	var order: Array[StringName] = [owner_id]
	order.append_array(h.members)
	for id: StringName in order:
		var m: NpcMind = minds.get(id)
		if m != null and not m.is_asleep() and is_at_home(id):
			return id
	return owner_id


## Il padrone di casa vede `intruder_id` in casa sua (una volta per visita, dalla
## percezione). Se non è ospite né di casa si allarma, e il fatto diventa un ricordo.
func report_intrusion(intruder_id: StringName, owner_id: StringName) -> void:
	var host: NpcMind = minds.get(owner_id)
	if host == null:
		return
	_share_guest(host, intruder_id)
	var reaction := VisitRules.on_intruder(host, intruder_id, GameClock.time.total_hours)
	if reaction == VisitRules.Intrusion.ALARMED:
		var fact := RumorBus.make_fact(intruder_id, &"entered_home", owner_id, host.home_place, -20.0)
		RumorBus.report(fact, [owner_id] as Array[StringName])
	intruder_found.emit(owner_id, intruder_id, reaction)


## Porta unica dei furti di roba con padrone (R6): la chiama il corpo dopo aver
## preso un oggetto (da terra o da un contenitore) con Inventory.transfer().
## Chi in quel momento vede `taker_id` è testimone: il padrone reagisce secondo il
## carattere, gli altri ricordano e si fidano meno. Se il padrone non ha visto,
## se ne accorgerà tornando a casa (HomeTheft).
func report_item_taken(taker_id: StringName, item: ItemInstance, place_id: StringName, seen_by: Array[StringName] = []) -> void:
	var victim_id := HomeTheft.victim_of(item, taker_id, minds)
	if victim_id == &"":
		return
	var victim: NpcMind = minds.get(victim_id)
	if victim == null:
		return
	var witnesses: Array[StringName] = []
	# chi dorme o è a terra non ha visto niente (WorldProperty.seeing)
	for mind in seeing(taker_id):
		witnesses.append(mind.npc_id)
	# tra abitanti non c'è ancora la vista: chi chiama dice chi era lì (NpcTheft)
	for id in seen_by:
		if id != taker_id and not witnesses.has(id):
			witnesses.append(id)
	if not witnesses.has(victim_id):
		HomeTheft.record(victim, item, GameClock.time.total_hours)
	else:
		# l'ha visto adesso: se l'aveva già segnata come "portata via" non la conta due volte
		victim.stolen_items.erase(item.uid)
	if witnesses.is_empty():
		return
	for w in witnesses:
		if w == victim_id:
			HomeTheft.seen_by_owner(victim, taker_id)
		else:
			var bystander: NpcMind = minds.get(w)
			if bystander != null:
				HomeTheft.seen_by_bystander(bystander, taker_id, victim_id)
	var fact := RumorBus.make_fact(taker_id, &"stole_from", victim_id, place_id, -60.0)
	RumorBus.report(fact, witnesses)
	theft_witnessed.emit(taker_id, victim_id, witnesses)


## Chi in questo momento vede `id` (Awareness), sveglio e in piedi.
func seeing(id: StringName) -> Array[NpcMind]:
	return property.seeing(id)


## Roba d'altri presa in mano, portata via, rimessa a posto (R6): le regole sono in
## WorldProperty e Offense. Non è un furto finché non resta via.
func report_item_moved(taker_id: StringName, item: ItemInstance, place_id: StringName) -> bool:
	return property.report_item_moved(taker_id, item, place_id)


func report_item_carried_off(taker_id: StringName, item: ItemInstance, place_id: StringName) -> void:
	property.report_item_carried_off(taker_id, item, place_id)


func report_item_returned(item: ItemInstance, by_id: StringName = &"") -> void:
	property.report_item_returned(item, by_id)


## Porta unica dei colpi tra persone (R6): la chiama il corpo colpito
## (Character.take_hit) dopo aver tolto la salute; `outcome` è CombatRules.Outcome.
## Le regole (reazioni, testimoni, ricordi, morte) sono in WorldCombat.
func report_hit(attacker_id: StringName, victim_id: StringName, outcome: CombatRules.Outcome, gun: bool, place_id: StringName) -> void:
	combat.report_hit(attacker_id, victim_id, outcome, gun, place_id)


## Uno sparo o un'esplosione (R6, scheda 2): vedi WorldCombat.report_shot().
func report_shot(shooter_id: StringName, pos: Vector3, radius: float, explosion: bool) -> void:
	combat.report_shot(shooter_id, pos, radius, explosion)


## Un animale colpito (actors/animal/animal.gd): vedi WorldCombat.report_animal_hit().
func report_animal_hit(attacker_id: StringName, animal_id: StringName, owner_npc: StringName, killed: bool, pos: Vector3) -> void:
	combat.report_animal_hit(attacker_id, animal_id, owner_npc, killed, pos)


## Il giocatore è stato `hours` ore di gioco nel bosco di notte (`haunting`) o fuori:
## porta unica dell'inquietudine del Lungo (StalkerRules.tick).
func stalker_tick(hours: float, haunting: bool) -> void:
	StalkerRules.tick(stalker, hours, haunting, GameClock.time.total_hours)


## Accende o spegne il Lungo e lo ricorda per le prossime partite.
func set_stalker_enabled(on: bool) -> void:
	stalker_enabled = on
	var cfg := ConfigFile.new()
	cfg.load(GAME_SETTINGS_PATH)
	cfg.set_value("gioco", "lungo", on)
	cfg.save(GAME_SETTINGS_PATH)


## Il giocatore ha visto il Lungo (l'ha guardato abbastanza): StalkerRules.on_seen.
## In paese chi lo incontra il giorno dopo glielo legge in faccia (WorldTalk).
func report_stalker_seen() -> void:
	StalkerRules.on_seen(stalker, GameClock.time.total_hours)


## `ringer_id` suona la campana dalla cella del campanile (world/campana_chiesa.gd):
## la sente tutta la valle (noise_made), tutti si allarmano e chi può va in piazza a
## vedere (BellAlarm). Chi vedeva il campanaro ricorda lui, gli altri "qualcuno".
func report_bell_rung(ringer_id: StringName, pos: Vector3) -> void:
	noise_made.emit(pos, BellAlarm.RADIUS, &"campana")
	var now: float = GameClock.time.total_hours
	if not bell.should_alarm(now):
		return
	var who := Gunfire.split(minds, ringer_id, Gunfire.hearers(npc_positions, pos, BellAlarm.RADIUS))
	var saw: Array[StringName] = []
	saw.assign(who["saw"])
	var heard: Array[StringName] = []
	heard.assign(who["heard"])
	for id: StringName in saw + heard:
		if BellAlarm.alarm(minds[id], ringer_id, saw.has(id), now) and not minds[id].is_asleep() \
				and pos.distance_to(npc_positions[id]) < 45.0:
			Director.line_said.emit(id, BellAlarm.SHOUT_SITUATION, BellAlarm.SHOUT_LINE, ringer_id)
	if not saw.is_empty():
		RumorBus.report(RumorBus.make_fact(ringer_id, BellAlarm.VERB, &"", &"chiesa", BellAlarm.WEIGHT), saw)
	if not heard.is_empty():
		RumorBus.report(RumorBus.make_fact(LockRules.SOMEONE, BellAlarm.VERB, &"", &"chiesa", BellAlarm.WEIGHT * 0.5), heard)


## Un abitante ha visto uno zombie in `pos`: vedi WorldCombat.report_zombie_seen().
## True se lo grida (spavento nuovo).
func report_zombie_seen(npc_id: StringName, pos: Vector3) -> bool:
	return combat.report_zombie_seen(npc_id, pos)


## Un abitante è arrivato da chi doveva avvertire di un morto: vedi WorldCombat.
func report_death_to(informer_id: StringName, listener_id: StringName) -> void:
	combat.report_death_to(informer_id, listener_id)


## Porta unica della morte di un abitante (scheda 2, C4): per sempre.
func kill(npc_id: StringName, cause: StringName, killer_id: StringName = &"") -> void:
	combat.kill(npc_id, cause, killer_id)
	lending.on_death(npc_id)


## `rescuer_id` (abitante o giocatore) ha soccorso il moribondo `victim_id`.
func rescue(victim_id: StringName, rescuer_id: StringName) -> bool:
	return combat.rescue(victim_id, rescuer_id)


## La casa in cui abita `owner_id` (null se non ne ha o se &"").
func household_of(owner_id: StringName) -> Household:
	return Household.of(owner_id, households)


## L'NPC che si è accorto di più di `target_id` e quanto: {mind, awareness}
## (vuoto se nessuno). Serve all'indicatore "visto/nascosto".
func strongest_awareness_of(target_id: StringName) -> Dictionary:
	var best := {}
	for mind: NpcMind in minds.values():
		var aw: Awareness = mind.awareness.get(target_id)
		if aw == null:
			continue
		var score := aw.level + (1.0 if aw.detected else 0.0)
		if best.is_empty() or score > best["score"]:
			best = {"mind": mind, "awareness": aw, "score": score}
	return best


# --- Indicatori del paese (vedi GDD, "Stati del paese") ---

## Quanto il giocatore sa di un segreto (una prova conta finché ce l'ha addosso).
func secret_level(s: Secret) -> SecretRules.Level:
	return SecretRules.level(player_knowledge, s, SecretRules.carried_ids(agents.get(AgentState.PLAYER_ID)))


## Quanto un segreto è uscito, 0–100: si calcola dalle menti, al massimo una volta all'ora.
func secret_exposure(s: Secret) -> float:
	return secrets.exposure_of(s, minds, secret_level(s), GameClock.time.total_hours)


## Il giocatore ha visto `npc_id` fare la sua cosa nascosta: è un indizio (CovertRules).
func player_witnessed(npc_id: StringName) -> void:
	var mind: NpcMind = minds.get(npc_id)
	if mind == null or mind.current == null:
		return
	var s := mind.secret(CovertRules.current_secret(mind, GameClock.time.total_hours))
	if s != null:
		CovertRules.witnessed(player_knowledge, s, mind.current.id, GameClock.time.total_hours)


## Un abitante che non c'entra si trova davanti `mind` mentre fa la sua cosa nascosta
## (è arrivato dopo: prima, lui avrebbe rinunciato): il fatto gira come ogni altro.
func _check_covert_seen(mind: NpcMind) -> void:
	var now: float = GameClock.time.total_hours
	if not CovertRules.is_doing(mind, now):
		return
	var s := mind.secret(CovertRules.current_secret(mind, now))
	if s == null or not s.has_fact():
		return
	var place: StringName = npc_places.get(mind.npc_id, &"")
	for id: StringName in minds:
		var other: NpcMind = minds[id]
		if place == &"" or id == mind.npc_id or npc_places.get(id, &"") != place or other.is_asleep():
			continue
		var m := CovertRules.fact_for_witness(other, s, now)
		if m != null:
			m.place = place
			RumorBus.report(m, [id] as Array[StringName])


## A ogni ora: i segreti che sono usciti (SecretAftermath). Il padrone che scopre la
## promessa rotta, e le conseguenze di quelli che ormai sanno tutti.
func _on_hour_secrets(day: int, _hour: int) -> void:
	var now: float = GameClock.time.total_hours
	for s in SecretCatalog.shared().all():
		if s.draft or not s.has_fact() or deaths.is_dead(s.owner_id):
			continue
		var exposure := secret_exposure(s)
		var broken := SecretAftermath.betrayal(secrets, s, minds.get(s.owner_id), exposure, now)
		if broken != null:
			RumorBus.report(broken, [s.owner_id] as Array[StringName])
		if SecretAftermath.check(secrets, s, minds, exposure, now, day).has(SecretAftermath.SCENE):
			# il paese ha di che parlare: il regista sta fermo per un po'
			Director.logic.notable(now, -maxf(s.stake, 30.0))
		var fretting := SecretAftermath.fret(secrets, s, minds, exposure, player_knowledge.has_clue(Clue.confessed_id(s.id)), day)
		SecretAftermath.hide_evidence(secrets, s, player_knowledge, fretting)


## Somma dell'esposizione di tutti i segreti.
func truth_emerged() -> float:
	var total := 0.0
	for s in SecretCatalog.shared().all():
		total += secret_exposure(s)
	return total
