class_name WorldCombat
extends RefCounted
## Aiutante di WorldState (come CharacterLocks per Character): le porte uniche dei
## colpi, degli spari, delle bestie colpite, della morte e del soccorso (R6). Qui si
## collegano le regole pure di sim/combat/ (Assault, Gunfire, AnimalHarm, Mortality)
## alle menti, ai ricordi (RumorBus) e ai segnali di WorldState.

## Ogni quanti secondi reali si cerca chi soccorre i moribondi.
const RESCUE_CHECK_SECONDS := 1.0

var _w: Node  # WorldState
var _check_in := 0.0


func _init(world: Node) -> void:
	_w = world


## Porta unica dei colpi tra persone. Se la vittima è un abitante, lei e chi vede
## `attacker_id` in quel momento reagiscono secondo il carattere (Assault) e il fatto
## diventa un ricordo che gira in paese: `hit`, `knocked_out`, `nearly_killed` o
## `killed` (Mortality.fact_verb). Chi finisce a terra fa smettere chi lo menava.
## `gun`: il colpo era d'arma da fuoco (fa più paura, ed è tentato omicidio).
func report_hit(attacker_id: StringName, victim_id: StringName, outcome: CombatRules.Outcome, gun: bool, place_id: StringName) -> void:
	if _w.policing.is_lawful(attacker_id, victim_id):
		_lawful_hit(attacker_id, victim_id, outcome, place_id)
		return
	if gun and _w.home_guns.is_defending(attacker_id, victim_id):
		_lawful_hit(attacker_id, victim_id, outcome, place_id, HomeGuns.VERB_FIRED)
		return
	var reactions := {}
	var down := outcome >= CombatRules.Outcome.KNOCKED_OUT
	if down:
		for mind: NpcMind in _w.minds.values():
			Assault.on_down(mind, victim_id)
	var victim: NpcMind = _w.minds.get(victim_id)
	if victim != null and attacker_id != &"" and attacker_id != victim_id:
		# un bambino (Childhood): scappa sempre, e chi vede la prende peggio
		var child := Childhood.is_child(victim)
		if outcome != CombatRules.Outcome.DEAD:
			reactions[victim_id] = Childhood.on_hit(victim, attacker_id) if child else Assault.on_hit(victim, attacker_id, gun)
			Assault.mood_after_hit(victim, reactions[victim_id], GameClock.time.total_hours, attacker_id)
		for mind: NpcMind in _w.seeing(attacker_id):
			if mind != victim:
				reactions[mind.npc_id] = Childhood.on_witness(mind, attacker_id, victim_id, gun) if child or Childhood.is_child(mind) else Assault.on_witness(mind, attacker_id, victim_id, gun)
				Assault.witness_mood(mind, reactions[mind.npc_id], GameClock.time.total_hours)
		var witnesses: Array[StringName] = []
		witnesses.assign(reactions.keys())
		var weight := minf(Mortality.fact_weight(outcome, gun), Childhood.HIT_WEIGHT) if child else Mortality.fact_weight(outcome, gun)
		var fact := RumorBus.make_fact(attacker_id, Mortality.fact_verb(outcome, gun), victim_id, place_id, weight)
		RumorBus.report(fact, witnesses)
		_w.alarm_watch.on_hit(attacker_id, victim_id, outcome, gun, place_id, witnesses)
	_w.hit_reported.emit(attacker_id, victim_id, down, reactions)
	if outcome == CombatRules.Outcome.DEAD and victim != null:
		kill(victim_id, CombatRules.CAUSE_KILLED, attacker_id)


## Un colpo dell'appuntato in servizio (LawForce), o di chi difende casa sua (HomeGuns,
## `verb` = `fired_defending`): non è un'aggressione. Chi è a terra fa
## smettere chi lo menava, chi vede si spaventa e ricorda `officer_fired` (peso 0: non
## toglie la stima), nessuno si rivolta contro di lui.
func _lawful_hit(attacker_id: StringName, victim_id: StringName, outcome: CombatRules.Outcome, place_id: StringName, verb: StringName = LawForce.VERB_FIRED) -> void:
	var down := outcome >= CombatRules.Outcome.KNOCKED_OUT
	if down:
		for mind: NpcMind in _w.minds.values():
			Assault.on_down(mind, victim_id)
	var now := GameClock.time.total_hours
	var witnesses: Array[StringName] = []
	var watchers: Array[NpcMind] = _w.seeing(attacker_id)
	var hit_mind: NpcMind = _w.minds.get(victim_id)
	if hit_mind != null and not watchers.has(hit_mind) and not hit_mind.is_asleep() and not hit_mind.is_knocked_out():
		watchers.append(hit_mind)  # chi lo prende lo sa anche di spalle
	for mind: NpcMind in watchers:
		witnesses.append(mind.npc_id)
		ReactionRules.fright(mind, attacker_id, now)
	if not witnesses.is_empty():
		RumorBus.report(RumorBus.make_fact(attacker_id, verb, victim_id, place_id, 0.0), witnesses)
	_w.hit_reported.emit(attacker_id, victim_id, down, {})
	if outcome == CombatRules.Outcome.DEAD and _w.minds.has(victim_id):
		kill(victim_id, CombatRules.CAUSE_KILLED, attacker_id)


## Uno sparo o un'esplosione: lo sentono tutti entro `radius` metri (segnale
## noise_made, come gli scassi). Chi vedeva il tiratore ricorda lui, gli altri
## "qualcuno"; una raffica diventa un fatto solo una volta ogni Gunfire.REPORT_EVERY_HOURS.
## Gli spari dell'appuntato in servizio (LawForce) chi li vede li ricorda come
## `officer_fired`, senza colpa.
func report_shot(shooter_id: StringName, pos: Vector3, radius: float, explosion: bool) -> void:
	if radius <= 0.0:
		return
	var now := GameClock.time.total_hours
	_w.noise_made.emit(pos, radius, &"esplosione" if explosion else &"sparo")
	var defending: bool = not explosion and _w.home_guns.is_defending(shooter_id)
	var lawful: bool = defending or (not explosion and _w.policing.is_lawful(shooter_id))
	var who := Gunfire.split(_w.minds, shooter_id, Gunfire.hearers(_w.npc_positions, pos, radius), now)
	# ogni colpo conta per il terrore (Terror.on_shot), anche dentro una raffica
	# da vicino conta intero, da lontano metà, nel bosco quasi niente (Terror.shot_share)
	var shares := {}
	var village: bool = Ordinances.in_village(pos)
	for mind_id: StringName in who["saw"] + who["heard"]:
		var d: float = pos.distance_to(_w.npc_positions[mind_id])
		shares[mind_id] = Terror.shot_share(d, radius, village, who["saw"].has(mind_id))
	# in paese decide l'allarme (scheda 26): ognuno sceglie la sua parte da quello che sa,
	# e il terrore è di chi sceglie di scappare. Fuori paese resta la conta dei colpi.
	var village_alarm: bool = not lawful and not explosion and village
	if village_alarm:
		_w.alarm_watch.on_shot(shooter_id, pos, _w.place_at(pos, 8.0), who)
	elif not lawful:
		for mind_id: StringName in who["saw"] + who["heard"]:
			Terror.on_shot(_w.minds[mind_id], who["saw"].has(mind_id), now, shares[mind_id])
	if not _w.gunfire.should_report(shooter_id, now):
		return
	var place: StringName = _w.place_at(pos, 8.0)
	for mind_id: StringName in who["saw"] + who["heard"]:
		if float(shares[mind_id]) > 0.0:  # uno sparo lontano nel bosco: niente faccia spaventata
			ReactionRules.fright(_w.minds[mind_id], shooter_id if who["saw"].has(mind_id) else &"", now)
	var saw: Array[StringName] = []
	saw.assign(who["saw"])
	var heard: Array[StringName] = []
	heard.assign(who["heard"])
	if not saw.is_empty() and defending:
		RumorBus.report(RumorBus.make_fact(shooter_id, HomeGuns.VERB_FIRED, &"", place, 0.0), saw)
	elif not saw.is_empty() and lawful:
		RumorBus.report(RumorBus.make_fact(shooter_id, LawForce.VERB_FIRED, _w.policing.force_target, place, 0.0), saw)
	elif not saw.is_empty():
		var in_village: bool = not explosion and Ordinances.in_village(pos)
		var verb: StringName = Gunfire.VERB_VILLAGE if in_village else Gunfire.verb(explosion)
		var weight: float = Gunfire.WEIGHT_VILLAGE if in_village else Gunfire.weight(explosion)
		RumorBus.report(RumorBus.make_fact(shooter_id, verb, &"", place, weight), saw)
	if not heard.is_empty():
		RumorBus.report(RumorBus.make_fact(Gunfire.SOMEONE, Gunfire.verb(explosion), &"", place, Gunfire.weight(explosion)), heard)


## Un animale colpito. Se ha un padrone (AnimalRegistry) è un fatto contro il padrone;
## se muore, resta morto per sempre. `animal_id` è il nome (vuoto per le bestie senza
## nome), `owner_npc` il padrone (vuoto = selvatica).
func report_animal_hit(attacker_id: StringName, animal_id: StringName, owner_npc: StringName, killed: bool, pos: Vector3, label := "") -> void:
	# una bestia colpita si fa sentire: chi è lì intorno si gira, qualcuno va a vedere
	# (il padrone che sente la sua ci va sempre: yelp_owner)
	_yelp = {"owner": owner_npc, "pos": pos}
	_w.noise_made.emit(pos, AnimalHarm.YELP_RADIUS, AnimalHarm.YELP_KIND)
	if killed and animal_id != &"":
		_w.animals.kill(animal_id, attacker_id, pos)
	var witnesses: Array[StringName] = []
	if attacker_id == &"" or owner_npc == attacker_id:
		_w.animal_hit_reported.emit(attacker_id, animal_id, label, killed, witnesses)
		return
	if owner_npc == &"":
		# una bestia con un nome ma di nessuno (il gatto della piazza): chi vede se lo ricorda
		if animal_id != &"" and killed:
			for mind: NpcMind in _w.seeing(attacker_id):
				witnesses.append(mind.npc_id)
			if not witnesses.is_empty():
				var stray := RumorBus.make_fact(attacker_id, AnimalHarm.VERB_KILLED, &"", _w.place_at(pos, 8.0), AnimalHarm.WEIGHT_STRAY)
				stray.about = animal_id
				RumorBus.report(stray, witnesses)
		_w.animal_hit_reported.emit(attacker_id, animal_id, label, killed, witnesses)
		return
	for mind: NpcMind in _w.seeing(attacker_id):
		witnesses.append(mind.npc_id)
		if mind.npc_id == owner_npc:
			AnimalHarm.on_owner(mind, attacker_id, killed, GameClock.time.total_hours)
			if killed and animal_id != &"":
				_w.animals.owner_learned(animal_id)
	# ferita senza che il padrone vedesse: la scoprirà lui quando torna dalla bestia
	if not killed and animal_id != &"" and not witnesses.has(owner_npc):
		_w.animals.wound_unseen(animal_id)
	if not witnesses.is_empty():
		var fact := RumorBus.make_fact(attacker_id, AnimalHarm.fact_verb(killed), owner_npc, _w.place_at(pos, 8.0), AnimalHarm.fact_weight(killed))
		fact.about = animal_id  # quale bestia: nei racconti ha il suo nome
		RumorBus.report(fact, witnesses)
		# chi l'ha visto non se lo tiene per ore: lo grida e qualcuno va dall'appuntato
		if animal_id != &"":
			_w.alarm_watch.on_animal_hit(attacker_id, animal_id, owner_npc, killed, pos, witnesses)
	_w.animal_hit_reported.emit(attacker_id, animal_id, label, killed, witnesses)


## L'ultimo guaito: di chi era la bestia e dove (per chi lo sente subito dopo, NpcInvestigate).
var _yelp := {}


## `npc_id` è il padrone della bestia che ha appena guaito vicino a `point`?
func yelp_owner(npc_id: StringName, point: Vector3) -> bool:
	return not _yelp.is_empty() and _yelp["owner"] == npc_id and npc_id != &"" and (_yelp["pos"] as Vector3).distance_to(point) < 1.0


## Il padrone che torna a casa e trova morta una sua bestia che nessuno gli ha visto
## ammazzare (AnimalHarm.notice_dead): ci sta male e lo ricorda, contro "qualcuno".
func check_dead_animals(mind: NpcMind) -> void:
	var place: StringName = _w.npc_places.get(mind.npc_id, &"")
	# il collare della sua bestia in mano al giocatore, sotto i suoi occhi: è stato lui
	var player: AgentState = _w.agents.get(AgentState.PLAYER_ID)
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	if player != null and aw != null and aw.watching(GameClock.time.total_hours):
		for slot: StringName in [AgentState.SLOT_MAIN, AgentState.SLOT_OFF]:
			for fact: Memory in AnimalHarm.notice_collar(mind, _w.animals, AgentState.PLAYER_ID, player.equipped_in(slot), place):
				RumorBus.report(fact, [mind.npc_id] as Array[StringName])
	for fact: Memory in AnimalHarm.notice_dead(mind, _w.animals, place, _w.npc_positions.get(mind.npc_id), GameClock.time.total_hours):
		RumorBus.report(fact, [mind.npc_id] as Array[StringName])
	mind.mourned_words = AnimalHarm.mourned_words(mind.npc_id, _w.animals)
	for fact: Memory in AnimalHarm.notice_hurt(mind, _w.animals, place):
		RumorBus.report(fact, [mind.npc_id] as Array[StringName])


## Porta unica della morte di un abitante. Per sempre: la mente smette di pensare
## (esce da WorldState.minds e va in dead_minds), gli altri ci stanno male e lasciano
## perdere i piani che avevano con lui (Mortality.on_death), chi lo vede da vicino
## lo ricorda (`died`), e il corpo resta a terra (Npc). Va nel salvataggio (deaths).
func kill(npc_id: StringName, cause: StringName, killer_id: StringName = &"") -> void:
	var mind: NpcMind = _w.minds.get(npc_id)
	if mind == null or _w.deaths.is_dead(npc_id):
		return
	var now := GameClock.time.total_hours
	var place: StringName = _w.npc_places.get(npc_id, &"")
	var pos: Variant = _w.npc_positions.get(npc_id)
	var cond := mind.agent.condition
	if not cond.is_dead():
		cond.cause_of_death = cause
		cond.killed_by = killer_id
		cond.health = 0.0
	_w.deaths.record(npc_id, cause, killer_id, now, place)
	_w.minds.erase(npc_id)
	_w.dead_minds[npc_id] = mind
	_w.npc_positions.erase(npc_id)
	_w.npc_places.erase(npc_id)
	Mortality.on_death(_w.minds, npc_id, now)
	# la notizia: chi è lì vicino lo vede subito, gli altri lo sapranno dalle voci
	var near: Array[StringName] = []
	if pos is Vector3:
		for id: StringName in _w.npc_positions:
			if id in _w.minds and not (_w.minds[id] as NpcMind).is_asleep() and (_w.npc_positions[id] as Vector3).distance_to(pos) <= Mortality.SEE_DISTANCE:
				near.append(id)
	RumorBus.report(RumorBus.make_fact(npc_id, Mortality.VERB_DIED, &"", place, Mortality.WEIGHT[Mortality.VERB_DIED]), near)
	_w.agent_died.emit(npc_id, killer_id)


## `rescuer_id` (un abitante o il giocatore) ha soccorso il moribondo `victim_id`:
## smette di morire, resta a terra ancora un po' e poi si rialza. Gli è grato, e il
## fatto (`saved`) gira in paese. False se non c'era niente da fare (già morto, o in piedi).
func rescue(victim_id: StringName, rescuer_id: StringName) -> bool:
	var victim: NpcMind = _w.minds.get(victim_id)
	var cond: AgentCondition = victim.agent.condition if victim != null else _player_condition(victim_id)
	if cond == null or not cond.rescue(GameClock.time.total_hours, CombatRules.RESCUED_REST_HOURS):
		return false
	Mortality.on_rescued(victim, _w.minds.get(rescuer_id), rescuer_id)
	for mind: NpcMind in _w.minds.values():
		if mind.rescuing == victim_id:
			mind.rescuing = &""
	var witnesses: Array[StringName] = [victim_id]
	if rescuer_id in _w.minds:
		witnesses.append(rescuer_id)
	var place: StringName = _w.npc_places.get(victim_id, &"")
	RumorBus.report(RumorBus.make_fact(rescuer_id, Mortality.VERB_SAVED, victim_id, place, Mortality.WEIGHT[Mortality.VERB_SAVED]), witnesses)
	_w.alarm_watch.on_rescued(victim_id, rescuer_id)
	_w.rescued.emit(victim_id, rescuer_id)
	return true


## Ogni tanto: chi è morto di ferite (o di funghi) passa dalla porta della morte, e per
## ogni moribondo senza nessuno che corre si cerca chi lo vede e lo vuole aiutare.
func watch_the_fallen(delta: float) -> void:
	_check_in -= delta
	if _check_in > 0.0:
		return
	_check_in = RESCUE_CHECK_SECONDS
	for id: StringName in _w.minds.keys():
		var mind: NpcMind = _w.minds[id]
		var cond := mind.agent.condition
		if cond.is_dead():
			kill(id, cond.cause_of_death, cond.killed_by)
		elif cond.needs_rescue() and not _someone_rescuing(id) and _w.npc_positions.has(id):
			var attacker := cond.hurt_by()
			var attacker_pos: Variant = _w.npc_positions.get(attacker)
			if attacker == AgentState.PLAYER_ID:
				attacker_pos = _w.player_position
			var who := Mortality.rescuer_for(_w.minds, id, attacker, _w.npc_positions, _w.npc_positions[id], attacker_pos, _w.alarms.informed_of(id))
			if who != &"":
				(_w.minds[who] as NpcMind).rescuing = id
				_w.rescue_started.emit(who, id)
	_watch_the_player()


## Il giocatore che non si regge sulle gambe (Wounds): anche per lui si cerca chi lo vede
## e lo vuole aiutare, con le stesse regole (Mortality.rescuer_for). Lui non resta mai
## moribondo (muore e si risveglia), quindi qui conta solo chi è a terra ferito.
func _watch_the_player() -> void:
	var cond := _player_condition(AgentState.PLAYER_ID)
	if cond == null or not cond.needs_rescue() or _someone_rescuing(AgentState.PLAYER_ID):
		return
	var attacker := cond.hurt_by()
	var who := Mortality.rescuer_for(_w.minds, AgentState.PLAYER_ID, attacker, _w.npc_positions, _w.player_position,
		_w.npc_positions.get(attacker), _w.alarms.informed_of(AgentState.PLAYER_ID))
	if who != &"":
		(_w.minds[who] as NpcMind).rescuing = AgentState.PLAYER_ID
		_w.rescue_started.emit(who, AgentState.PLAYER_ID)


func _player_condition(id: StringName) -> AgentCondition:
	if id != AgentState.PLAYER_ID:
		return null
	var agent: AgentState = _w.agents.get(id)
	return agent.condition if agent != null else null


func _someone_rescuing(victim_id: StringName) -> bool:
	for mind: NpcMind in _w.minds.values():
		if mind.rescuing == victim_id:
			return true
	return false


## Un abitante ha visto uno zombie in `pos` (actors/npc/npc_zombie_flight.gd): paura,
## ricordo e porta chiusa (ZombieScare) per lui e, se è uno spavento nuovo, per chi
## sente il suo grido. Il fatto arriva anche al regista. True se lo grida.
func report_zombie_seen(npc_id: StringName, pos: Vector3) -> bool:
	var now: float = GameClock.time.total_hours
	var place: StringName = _w.place_at(pos, 12.0)
	var shouts := ZombieScare.on_alarm(_w.minds.get(npc_id), true, place, now)
	if not shouts:
		return false
	var heard := ZombieScare.hearers(_w.minds, _w.npc_positions, pos, npc_id)
	for id in heard:
		ZombieScare.on_alarm(_w.minds.get(id), false, place, now)
	_w.notable(RumorBus.make_fact(ZombieScare.ZOMBIE, ZombieScare.VERB, &"", place, ZombieScare.WEIGHT), [npc_id] as Array[StringName])
	return true


# --- Un morto in paese (LawRules) ----------------------------------------------

## Un abitante sveglio che arriva vicino a un corpo e non sapeva: lo trova (ricordo
## `died`, spavento, lo grida), e chi sa di un morto di cui l'autorità non è stata
## avvertita si mette in testa di andarlo a dire (mind.reporting). Da chiamare a ogni tick.
func check_corpses(mind: NpcMind) -> void:
	if _w.deaths.dead.is_empty() or mind.is_asleep() or mind.is_knocked_out():
		return
	var here: Variant = _w.npc_positions.get(mind.npc_id)
	if here is Vector3:
		for dead_id: StringName in _w.corpses:
			if not _w.deaths.dead.has(dead_id) or LawRules.saw_death(mind, dead_id):
				continue
			var at: Vector3 = _w.corpses[dead_id]
			if at.distance_to(here) > LawRules.FIND_DISTANCE or absf(at.y - (here as Vector3).y) > PerceptionRules.FLOOR_GAP:
				continue
			# un muro in mezzo: chi è fuori non vede un morto in casa
			if _w.buildings.building_at(at + Vector3.UP) != _w.buildings.building_at((here as Vector3) + Vector3.UP):
				continue
			_find_corpse(mind, dead_id)
	if mind.reporting == &"" and mind.rescuing == &"":
		var killers := {}
		for dead_id: StringName in _w.deaths.dead:
			killers[dead_id] = _w.deaths.killer_of(dead_id)
		mind.reporting = LawRules.next_report(mind, killers, LawRules.authority(_w.minds))
		if mind.reporting != &"":
			_w.report_started.emit(mind.npc_id, mind.reporting)


func _find_corpse(mind: NpcMind, dead_id: StringName) -> void:
	var now: float = GameClock.time.total_hours
	var place: StringName = _w.place_at(_w.corpses[dead_id], 8.0)
	RumorBus.report(RumorBus.make_fact(dead_id, Mortality.VERB_DIED, &"", place, Mortality.WEIGHT[Mortality.VERB_DIED]), [mind.npc_id] as Array[StringName])
	ReactionRules.fright(mind, &"", now)
	var known := 0
	for id: StringName in _w.deaths.dead:
		if LawRules.saw_death(mind, id):
			known += 1
	Terror.on_corpse(mind, maxi(known, 1), now)
	_w.corpse_found.emit(mind.npc_id, dead_id)


## A chi `informer_id` va a dirlo: l'autorità (LawRules.authority) se c'è e si sa
## dov'è. Se dorme o è a terra si aspetta (&""): ci andrà quando è in piedi. Se non c'è
## nessuna autorità, o è lei che ha ammazzato, l'adulto sveglio più vicino. Mai chi ha
## ammazzato. &"" = per adesso nessuno.
func report_target(informer_id: StringName) -> StringName:
	var informer: NpcMind = _w.minds.get(informer_id)
	var killer: StringName = _w.deaths.killer_of(informer.reporting) if informer != null and informer.reporting != &"" else &""
	var who := LawRules.authority(_w.minds)
	if who != &"" and who != informer_id and who != killer and _w.npc_positions.has(who):
		var chief: NpcMind = _w.minds[who]
		return &"" if chief.is_asleep() or chief.is_knocked_out() else who
	var here: Variant = _w.npc_positions.get(informer_id)
	if not here is Vector3:
		return &""
	var best := &""
	var best_d := INF
	for id: StringName in _w.npc_positions:
		var m: NpcMind = _w.minds.get(id)
		if m == null or id == informer_id or id == killer or m.is_asleep() or m.is_knocked_out() or Childhood.is_child(m):
			continue
		var d: float = (_w.npc_positions[id] as Vector3).distance_to(here)
		if d < best_d:
			best_d = d
			best = id
	return best


## `informer_id` ha raggiunto `listener_id` e gli dice del morto che aveva in testa
## (LawRules.on_reported). Le battute passano da RumorBus.lines_spoken.
func report_death_to(informer_id: StringName, listener_id: StringName) -> void:
	var informer: NpcMind = _w.minds.get(informer_id)
	var listener: NpcMind = _w.minds.get(listener_id)
	if informer == null:
		return
	var dead_id := informer.reporting
	informer.reporting = &""
	if listener == null or dead_id == &"":
		return
	var res := LawRules.on_reported(informer, listener, dead_id, _w.rng)
	var culprit: StringName = res["culprit"]
	var names: Dictionary = RumorBus.names()
	var dead_mind: NpcMind = _w.dead_minds.get(dead_id)
	var dead_name: String = dead_mind.first_name() if dead_mind != null else MemoryText.name_of(dead_id, names)
	var values := {"chi": listener.first_name(), "morto": dead_name, "colpevole": MemoryText.name_of(culprit, names), Challenge.LISTENER: listener.npc_id}
	var says := &"morto_denuncia_colpevole" if culprit != &"" else &"morto_denuncia"
	var lines: Array[Dictionary] = [
		{"who": informer_id, "situation": says, "fallback": String(LawRules.LINES[says]), "values": values},
		{"who": listener_id, "situation": &"morto_saputo", "fallback": String(LawRules.LINES[&"morto_saputo"]), "values": {"morto": dead_name, Challenge.LISTENER: informer_id}},
	]
	RumorBus.lines_spoken.emit(lines)
	for m: Memory in res["facts"]:
		RumorBus.rumor_spread.emit(informer_id, listener_id, m)
	_w.death_reported.emit(informer_id, listener_id, dead_id, culprit)
