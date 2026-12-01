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
## `attacker_id` ha colpito `victim_id`: `reactions` = id dell'NPC (vittima o testimone)
## -> Hostility.Level scelto. I corpi dicono la loro battuta (NpcVoice).
## Un abitante ha visto il giocatore armato e lo dice ad alta voce (NpcVoice):
## situazione di frasario `mondo_arma_*` e segnaposto (WorldTalk.LINES fa da ripiego).
## Un legame tra due abitanti è cambiato: `what` = Bonds.TOGETHER, Bonds.LET_DOWN o &"broke_up".
signal bond_changed(a_id: StringName, b_id: StringName, what: StringName)
## Il giocatore ha origliato una voce da `speaker_id`.
signal overheard(memory: Memory, speaker_id: StringName)
signal armed_seen(npc_id: StringName, situation: StringName, values: Dictionary)
signal hit_reported(attacker_id: StringName, victim_id: StringName, knocked_out: bool, reactions: Dictionary)

var minds: Dictionary = {}        # npc_id -> NpcMind
var places: Dictionary = {}       # place_id -> PlaceInfo
var npc_places: Dictionary = {}   # npc_id -> place_id (&"" se in cammino)
var npc_positions: Dictionary = {}
var households: Dictionary = {}     # place_id della casa -> Household  # npc_id -> Vector3
var rng := RandomNumberGenerator.new()
## Giocatore e NPC: id -> AgentState (inventario e, in futuro, bisogni).
var agents: Dictionary = {}
## Registro degli oggetti: assegna id unici e salvabili.
var items := ItemRegistry.new()
## Gli animali con un nome e un padrone: se mancano, da quando (sim/nature/animal_registry.gd).
var animals := AnimalRegistry.new()
## Spari ed esplosioni già raccontati, per non fare di una raffica trenta ricordi.
var gunfire := Gunfire.new()
## Serrature di porte e contenitori (data/locks/*.tres + stato vivo).
var locks := LockRegistry.new()
## Quello che sa il giocatore: argomenti sbloccati, voci sentite (vedi PlayerKnowledge).
var player_knowledge := PlayerKnowledge.new()
## Contenitori (comodini, bauli, frighi): id -> {inventory, place, owner}.
var containers: Dictionary = {}

var _next_tick_in: Dictionary = {}     # npc_id -> secondi reali
var _last_tick_hours: Dictionary = {}  # npc_id -> ore di gioco totali


func _ready() -> void:
	for file in DirAccess.get_files_at(LOCKS_DIR):
		var path := LOCKS_DIR + file.trim_suffix(".remap")
		if path.ends_with(".tres"):
			locks.register(load(path) as LockDefinition)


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
	agents[agent.id] = agent


## L'AgentState di `id`, creato e registrato se non c'è ancora (es. il giocatore).
func agent_for(id: StringName) -> AgentState:
	if not agents.has(id):
		register_agent(AgentState.create(id))
	return agents[id]


func register_npc(mind: NpcMind) -> void:
	minds[mind.npc_id] = mind
	if mind.household != null:
		households[mind.household.house_id] = mind.household
	if mind.agent != null:
		register_agent(mind.agent)
	npc_places[mind.npc_id] = &""
	_next_tick_in[mind.npc_id] = rng.randf_range(0.0, TICK_MAX_SECONDS)
	_last_tick_hours[mind.npc_id] = GameClock.time.total_hours
	mind.talked_with.connect(RumorBus.conversation.bind(mind.npc_id))
	mind.goal_changed.connect(_on_goal_changed.bind(mind))
	mind.commitment_resolved.connect(_on_commitment_resolved.bind(mind))
	mind.broke_up.connect(_on_broke_up.bind(mind))


## Un contenitore si registra qui all'avvio. L'Inventory deve avere owner_id = `id`,
## così la storia di un oggetto dice in quale contenitore sta.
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


## Aggiorna luci e serratura della casa di un NPC (chiamata dopo ogni suo tick).
var _doors_synced: Dictionary = {}  # npc_id -> true dopo il primo allineamento della porta


func _update_household(mind: NpcMind) -> void:
	if mind.household == null:
		return
	var here: PlaceInfo = places.get(npc_places.get(mind.npc_id, &""))
	var at_home := here != null and here.owner_id == mind.npc_id
	var was_locked := mind.household.door_locked
	mind.household.update(GameClock.time.hour(), at_home, mind.is_asleep())
	# La porta vera (LockRegistry) segue l'abitudine solo quando il padrone decide di
	# chiudere o aprire: se nel frattempo qualcuno l'ha aperta o forzata, resta così.
	if mind.household.door_locked != was_locked or not _doors_synced.has(mind.npc_id):
		_doors_synced[mind.npc_id] = true
		locks.set_locked(mind.household.house_id, mind.household.door_locked)


## Un obiettivo riuscito che riguardava un altro abitante lascia il segno anche a lui:
## un'intenzione realizzata (SocialIntentions.carry_out) o una visita che fa bene
## (GoalTriggers.comfort).
func _on_goal_changed(event: GoalBook.Event, goal: Goal, mind: NpcMind) -> void:
	if event != GoalBook.Event.ACHIEVED or not minds.has(goal.about):
		return
	var def: GoalDefinition = mind.goals.definitions.get(goal.goal_id)
	if def != null and def.intention == Intention.SPITE:
		_spite(mind, minds[goal.about])
	elif def != null and def.intention != &"":
		SocialIntentions.carry_out(mind, minds[goal.about], def.intention, GameClock.time.total_hours, items)
	else:
		GoalTriggers.comfort(mind.goals.definitions.get(goal.goal_id), goal, mind.npc_id, minds[goal.about], GameClock.time.total_hours)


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
	var stock: Array[Inventory] = []
	for id: StringName in containers:
		if containers[id]["owner"] == victim.npc_id:
			stock.append(containers[id]["inventory"])
	var got := NpcTheft.carry_out(thief, victim, stock, present, GameClock.time.total_hours, rng)
	if not got.is_empty():
		report_item_taken(thief.npc_id, got["item"], home, got["seen_by"])


## Un impegno preso in due (invito) si è chiuso: resta il ricordo della serata o della buca.
func _on_commitment_resolved(entry: Dictionary, mind: NpcMind) -> void:
	var other: NpcMind = minds.get(StringName(entry.get("with", "")))
	if entry.get("with", "") == String(AgentState.PLAYER_ID):
		SocialIntentions.after_date_with_player(mind, entry, GameClock.time.total_hours)
	elif other != null:
		SocialIntentions.after_date(mind, entry, other, GameClock.time.total_hours, rng)
		_settle_bond(mind, other)
		_settle_bond(other, mind)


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
## altro abitante: ora la sa anche lui (una volta sola per voce).
func overhear(memory: Memory, speaker_id: StringName) -> void:
	if player_knowledge == null or player_knowledge.rumors.knows(memory.key()):
		return
	player_knowledge.hear(memory.retold(speaker_id, 0.0, rng))
	overheard.emit(memory, speaker_id)


## id dell'abitante -> età (per Bonds).
func ages() -> Dictionary:
	var out := {}
	for id: StringName in minds:
		out[id] = (minds[id] as NpcMind).age
	return out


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
	ctx.ages = ages()
	for id: StringName in minds:
		ctx.moods[id] = (minds[id] as NpcMind).satisfaction
	for id in locks.locked_ids():
		if places.has(id):
			ctx.locked_places[id] = locks.definition(id).owner_id
	ctx.rng = rng
	return ctx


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
		minds[npc_id].tick(delta_hours, make_context())
		_update_household(minds[npc_id])
		_check_missing_keys(minds[npc_id])
		_check_armed(minds[npc_id])
		_check_stolen_items(minds[npc_id])


## Un abitante che vede il giocatore armato (ArmedRules.notice): la prima volta del
## giorno resta il ricordo "girava armato", e lo dice ad alta voce.
func _check_armed(mind: NpcMind) -> void:
	# il contesto costa: prima i controlli che non ne hanno bisogno
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	if aw == null or not aw.detected or not ArmedRules.is_due(mind, GameClock.time.total_hours):
		return
	var seen := ArmedRules.notice(mind, make_context())
	if seen.is_empty():
		return
	if seen["first"]:
		var fact := RumorBus.make_fact(AgentState.PLAYER_ID, ArmedRules.VERB, mind.npc_id, npc_places.get(mind.npc_id, &""), seen["weight"])
		RumorBus.report(fact, [mind.npc_id] as Array[StringName])
	armed_seen.emit(mind.npc_id, seen["situation"], {"arma": MemoryText.that(seen["item"].display_name)})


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
	var here: PlaceInfo = places.get(npc_places.get(mind.npc_id, &""))
	var at_home := here != null and here.owner_id == mind.npc_id
	var noticed := TheftRules.newly_noticed(mind, now)
	noticed.append_array(HomeTheft.newly_noticed(mind, now, at_home, _uids_owned_by(mind.npc_id)))
	for rec in noticed:
		var suspect: StringName = rec["suspect"]
		var fact := RumorBus.make_fact(suspect if suspect != &"" else &"qualcuno", &"missing_item", rec["item"], npc_places.get(mind.npc_id, &""), HomeTheft.rumor_weight(suspect))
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
	var host: NpcMind = minds.get(owner_id)
	if host == null or visitor == null:
		return
	VisitRules.knock(host, visitor.character_id, GameClock.time.total_hours)
	door_knocked.emit(owner_id, visitor.character_id, door, visitor)


## Il padrone di casa vede `intruder_id` in casa sua (una volta per visita, dalla
## percezione). Se non è ospite né di casa si allarma, e il fatto diventa un ricordo.
func report_intrusion(intruder_id: StringName, owner_id: StringName) -> void:
	var host: NpcMind = minds.get(owner_id)
	if host == null:
		return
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
	var victim: NpcMind = minds[victim_id]
	var witnesses: Array[StringName] = []
	for mind: NpcMind in minds.values():
		var aw: Awareness = mind.awareness.get(taker_id)
		if mind.npc_id != taker_id and aw != null and aw.detected:
			witnesses.append(mind.npc_id)
	# tra abitanti non c'è ancora la vista: chi chiama dice chi era lì (NpcTheft)
	for id in seen_by:
		if id != taker_id and not witnesses.has(id):
			witnesses.append(id)
	if not witnesses.has(victim_id):
		HomeTheft.record(victim, item, GameClock.time.total_hours)
	if witnesses.is_empty():
		return
	for w in witnesses:
		if w == victim_id:
			HomeTheft.seen_by_owner(victim, taker_id)
		else:
			HomeTheft.seen_by_bystander(minds[w], taker_id, victim_id)
	var fact := RumorBus.make_fact(taker_id, &"stole_from", victim_id, place_id, -60.0)
	RumorBus.report(fact, witnesses)
	theft_witnessed.emit(taker_id, victim_id, witnesses)


## Porta unica dei colpi tra persone (R6): la chiama il corpo colpito
## (Character.take_hit) dopo aver tolto la salute. Se la vittima è un abitante,
## lei e chi vede `attacker_id` in quel momento reagiscono secondo il carattere
## (Assault) e il fatto diventa un ricordo che gira in paese (RumorBus.report).
## Se a finire a terra è chi aveva cominciato, chi lo stava menando smette.
## `gun`: il colpo era d'arma da fuoco (fa più paura).
func report_hit(attacker_id: StringName, victim_id: StringName, knocked_out: bool, gun: bool, place_id: StringName) -> void:
	var reactions := {}
	if knocked_out:
		for mind: NpcMind in minds.values():
			Assault.on_down(mind, victim_id)
	var victim: NpcMind = minds.get(victim_id)
	if victim != null and attacker_id != &"" and attacker_id != victim_id:
		reactions[victim_id] = Assault.on_hit(victim, attacker_id, gun)
		for mind: NpcMind in minds.values():
			if mind == victim or mind.npc_id == attacker_id or mind.is_asleep() or mind.is_knocked_out():
				continue
			var aw: Awareness = mind.awareness.get(attacker_id)
			if aw != null and aw.detected:
				reactions[mind.npc_id] = Assault.on_witness(mind, attacker_id, victim_id, gun)
		var witnesses: Array[StringName] = []
		witnesses.assign(reactions.keys())
		var fact := RumorBus.make_fact(attacker_id, Assault.fact_verb(knocked_out), victim_id, place_id, Assault.fact_weight(knocked_out))
		RumorBus.report(fact, witnesses)
	hit_reported.emit(attacker_id, victim_id, knocked_out, reactions)


## Uno sparo o un'esplosione (R6, scheda 2): lo sentono tutti entro `radius` metri
## (segnale noise_made, come gli scassi). Chi vedeva il tiratore ricorda lui, gli altri
## "qualcuno"; una raffica diventa un fatto solo una volta ogni Gunfire.REPORT_EVERY_HOURS.
func report_shot(shooter_id: StringName, pos: Vector3, radius: float, explosion: bool) -> void:
	if radius <= 0.0:
		return
	noise_made.emit(pos, radius, &"esplosione" if explosion else &"sparo")
	var now := GameClock.time.total_hours
	if not gunfire.should_report(shooter_id, now):
		return
	var who := Gunfire.split(minds, shooter_id, Gunfire.hearers(npc_positions, pos, radius))
	var place := place_at(pos, 8.0)
	for mind_id: StringName in who["saw"] + who["heard"]:
		ReactionRules.react(minds[mind_id], Reaction.Kind.ALARM, shooter_id if who["saw"].has(mind_id) else &"", now)
	var saw: Array[StringName] = []
	saw.assign(who["saw"])
	var heard: Array[StringName] = []
	heard.assign(who["heard"])
	if not saw.is_empty():
		RumorBus.report(RumorBus.make_fact(shooter_id, Gunfire.verb(explosion), &"", place, Gunfire.weight(explosion)), saw)
	if not heard.is_empty():
		RumorBus.report(RumorBus.make_fact(Gunfire.SOMEONE, Gunfire.verb(explosion), &"", place, Gunfire.weight(explosion)), heard)


## Un animale colpito (dal corpo actors/animal/animal.gd). Se ha un padrone
## (AnimalRegistry) è un fatto contro il padrone; se muore, resta morto per sempre.
## `animal_id` è il nome (vuoto per le bestie senza nome), `owner_npc` il padrone (vuoto = selvatica).
func report_animal_hit(attacker_id: StringName, animal_id: StringName, owner_npc: StringName, killed: bool, pos: Vector3) -> void:
	if killed and animal_id != &"":
		animals.kill(animal_id, attacker_id)
	if attacker_id == &"" or owner_npc == &"" or owner_npc == attacker_id:
		return
	var witnesses: Array[StringName] = []
	for mind: NpcMind in minds.values():
		if mind.npc_id == attacker_id or mind.is_asleep() or mind.is_knocked_out():
			continue
		var aw: Awareness = mind.awareness.get(attacker_id)
		if aw != null and aw.detected:
			witnesses.append(mind.npc_id)
			if mind.npc_id == owner_npc:
				AnimalHarm.on_owner(mind, attacker_id, killed)
	if not witnesses.is_empty():
		var fact := RumorBus.make_fact(attacker_id, AnimalHarm.fact_verb(killed), owner_npc, place_at(pos, 8.0), AnimalHarm.fact_weight(killed))
		RumorBus.report(fact, witnesses)


## La casa di `owner_id` (null se non ne ha o se &"").
func household_of(owner_id: StringName) -> Household:
	if owner_id == &"":
		return null
	for h: Household in households.values():
		if h.owner_id == owner_id:
			return h
	return null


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

## Somma dell'esposizione di tutti i segreti.
func truth_emerged() -> float:
	var total := 0.0
	for mind: NpcMind in minds.values():
		for s in mind.secrets:
			total += s.exposure
	return total
