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
## `gun`: il colpo era d'arma da fuoco (fa più paura).
func report_hit(attacker_id: StringName, victim_id: StringName, outcome: CombatRules.Outcome, gun: bool, place_id: StringName) -> void:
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
		for mind: NpcMind in _w.minds.values():
			if mind == victim or mind.npc_id == attacker_id or mind.is_asleep() or mind.is_knocked_out():
				continue
			var aw: Awareness = mind.awareness.get(attacker_id)
			if aw != null and aw.detected:
				reactions[mind.npc_id] = Childhood.on_witness(mind, attacker_id, victim_id, gun) if child or Childhood.is_child(mind) else Assault.on_witness(mind, attacker_id, victim_id, gun)
		var witnesses: Array[StringName] = []
		witnesses.assign(reactions.keys())
		var weight := minf(Mortality.fact_weight(outcome), Childhood.HIT_WEIGHT) if child else Mortality.fact_weight(outcome)
		var fact := RumorBus.make_fact(attacker_id, Mortality.fact_verb(outcome), victim_id, place_id, weight)
		RumorBus.report(fact, witnesses)
	_w.hit_reported.emit(attacker_id, victim_id, down, reactions)
	if outcome == CombatRules.Outcome.DEAD and victim != null:
		kill(victim_id, CombatRules.CAUSE_KILLED, attacker_id)


## Uno sparo o un'esplosione: lo sentono tutti entro `radius` metri (segnale
## noise_made, come gli scassi). Chi vedeva il tiratore ricorda lui, gli altri
## "qualcuno"; una raffica diventa un fatto solo una volta ogni Gunfire.REPORT_EVERY_HOURS.
func report_shot(shooter_id: StringName, pos: Vector3, radius: float, explosion: bool) -> void:
	if radius <= 0.0:
		return
	_w.noise_made.emit(pos, radius, &"esplosione" if explosion else &"sparo")
	var now := GameClock.time.total_hours
	if not _w.gunfire.should_report(shooter_id, now):
		return
	var who := Gunfire.split(_w.minds, shooter_id, Gunfire.hearers(_w.npc_positions, pos, radius))
	var place: StringName = _w.place_at(pos, 8.0)
	for mind_id: StringName in who["saw"] + who["heard"]:
		ReactionRules.react(_w.minds[mind_id], Reaction.Kind.ALARM, shooter_id if who["saw"].has(mind_id) else &"", now)
	var saw: Array[StringName] = []
	saw.assign(who["saw"])
	var heard: Array[StringName] = []
	heard.assign(who["heard"])
	if not saw.is_empty():
		RumorBus.report(RumorBus.make_fact(shooter_id, Gunfire.verb(explosion), &"", place, Gunfire.weight(explosion)), saw)
	if not heard.is_empty():
		RumorBus.report(RumorBus.make_fact(Gunfire.SOMEONE, Gunfire.verb(explosion), &"", place, Gunfire.weight(explosion)), heard)


## Un animale colpito. Se ha un padrone (AnimalRegistry) è un fatto contro il padrone;
## se muore, resta morto per sempre. `animal_id` è il nome (vuoto per le bestie senza
## nome), `owner_npc` il padrone (vuoto = selvatica).
func report_animal_hit(attacker_id: StringName, animal_id: StringName, owner_npc: StringName, killed: bool, pos: Vector3) -> void:
	if killed and animal_id != &"":
		_w.animals.kill(animal_id, attacker_id)
	if attacker_id == &"" or owner_npc == &"" or owner_npc == attacker_id:
		return
	var witnesses: Array[StringName] = []
	for mind: NpcMind in _w.minds.values():
		if mind.npc_id == attacker_id or mind.is_asleep() or mind.is_knocked_out():
			continue
		var aw: Awareness = mind.awareness.get(attacker_id)
		if aw != null and aw.detected:
			witnesses.append(mind.npc_id)
			if mind.npc_id == owner_npc:
				AnimalHarm.on_owner(mind, attacker_id, killed)
				if killed and animal_id != &"":
					_w.animals.owner_learned(animal_id)
	if not witnesses.is_empty():
		var fact := RumorBus.make_fact(attacker_id, AnimalHarm.fact_verb(killed), owner_npc, _w.place_at(pos, 8.0), AnimalHarm.fact_weight(killed))
		RumorBus.report(fact, witnesses)


## Il padrone che torna a casa e trova morta una sua bestia che nessuno gli ha visto
## ammazzare (AnimalHarm.notice_dead): ci sta male e lo ricorda, contro "qualcuno".
func check_dead_animals(mind: NpcMind) -> void:
	var place: StringName = _w.npc_places.get(mind.npc_id, &"")
	for fact: Memory in AnimalHarm.notice_dead(mind, _w.animals, place):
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
	Mortality.on_death(_w.minds, npc_id)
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
	if victim == null or not victim.agent.condition.rescue(GameClock.time.total_hours, CombatRules.RESCUED_REST_HOURS):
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
		elif cond.is_dying() and not _someone_rescuing(id) and _w.npc_positions.has(id):
			var attacker := cond.dying_by
			var attacker_pos: Variant = _w.npc_positions.get(attacker)
			if attacker == AgentState.PLAYER_ID:
				attacker_pos = _w.player_position
			var who := Mortality.rescuer_for(_w.minds, id, attacker, _w.npc_positions, _w.npc_positions[id], attacker_pos)
			if who != &"":
				(_w.minds[who] as NpcMind).rescuing = id
				_w.rescue_started.emit(who, id)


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
