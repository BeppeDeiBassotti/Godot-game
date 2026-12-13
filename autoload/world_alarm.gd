class_name WorldAlarm
extends RefCounted
## Aiutante di WorldState (come WorldCombat): collega l'allarme di paese (scheda 26,
## regole in sim/alarm/) al mondo. Apre un'emergenza per uno sparo in paese o per uno
## colpito dal giocatore, dice a ognuno cosa ha percepito (visto o solo sentito), fa
## girare AlarmBook, e porta fuori quello che succede: una riga per il registro di gioco
## (segnale WorldState.npc_event e stampa), e le grida ai corpi (NpcVoice).

## Entro questi metri chi arriva a vedere si accorge di chi c'è e di chi è a terra.
const SEE_METERS := 16.0
## Entro questi metri, nello stesso edificio o all'aperto, lo vede di sicuro.
const CLOSE_METERS := 8.0
## Se stampare ogni evento nella console di Godot (la prova lo legge da lì).
var print_events := true

var _w: Node  # WorldState


func _init(world: Node) -> void:
	_w = world


## Uno sparo in paese: `who` = {"saw": [...], "heard": [...]} (Gunfire.split).
func on_shot(shooter_id: StringName, pos: Vector3, place: StringName, who: Dictionary) -> void:
	var now: float = GameClock.time.total_hours
	var alarm: Alarm = _w.alarms.open(Alarm.KIND_SHOT, shooter_id, &"", ArmedRules.Threat.GUN, pos, place, now)
	for id: StringName in who["saw"]:
		_w.alarms.sense(alarm, _w.minds.get(id), true, _distance(id, pos), now, _w.rng)
	for id: StringName in who["heard"]:
		# chi dorme vicino si sveglia di soprassalto (non ha visto niente, ma adesso decide)
		var sleeper: NpcMind = _w.minds.get(id)
		if sleeper != null and _distance(id, pos) <= AlarmRules.WAKE_METERS and sleeper.wake(_w.make_context(), AlarmRules.WAKE_HOURS):
			_w.npc_event.emit(id, &"si_sveglia", {"distanza": _distance(id, pos), "luogo": place})
		_w.alarms.sense(alarm, sleeper, false, _distance(id, pos), now, _w.rng)
	_flush()


## Il giocatore ha colpito un abitante: `witnesses` chi l'ha visto (la vittima compresa,
## se è ancora in piedi). Con una lama o a pugni non c'è un colpo da sentire: lo sa chi ha
## visto, e chi sente gridare.
func on_hit(attacker_id: StringName, victim_id: StringName, outcome: CombatRules.Outcome, gun: bool, place: StringName, witnesses: Array[StringName]) -> void:
	if attacker_id != AgentState.PLAYER_ID:
		return  # TODO(milestone 4): le risse tra abitanti (oggi le giudica solo Assault)
	var now: float = GameClock.time.total_hours
	var pos: Vector3 = _w.npc_positions.get(victim_id, _w.player_position)
	var threat: int = ArmedRules.Threat.GUN
	if not gun:
		var held := ArmedRules.carried(_w.agent_for(attacker_id))
		threat = ArmedRules.threat_of(held.definition) if held != null else ArmedRules.Threat.NONE
	var kind := Alarm.KIND_DEATH if outcome == CombatRules.Outcome.DEAD else Alarm.KIND_WOUND
	var alarm: Alarm = _w.alarms.open(kind, attacker_id, victim_id, threat, pos, place, now)
	for id: StringName in witnesses:
		_w.alarms.sense(alarm, _w.minds.get(id), true, _distance(id, pos), now, _w.rng)
	_flush()


## Un abitante ha soccorso `victim_id` (WorldCombat.rescue): la vittima gli dice chi è
## stato, e lui decide cosa fare (AlarmBook.told_by_victim).
func on_rescued(victim_id: StringName, rescuer_id: StringName) -> void:
	if _w.alarms.told_by_victim(victim_id, _w.minds.get(rescuer_id), GameClock.time.total_hours, _w.rng):
		_flush()


## Una bestia con un nome e un padrone ferita o ammazzata (WorldCombat.report_animal_hit):
## `witnesses` chi l'ha visto fare. Chi ha visto lo grida e qualcuno corre subito
## dall'autorità (il ricordo `hurt_animal` / `killed_animal` passa con la denuncia: Justice
## fa il resto). Una bestia solo ferita è sempre una cosa da denuncia, non da fuga.
func on_animal_hit(attacker_id: StringName, animal_id: StringName, owner_npc: StringName, killed: bool, pos: Vector3, witnesses: Array[StringName]) -> void:
	if attacker_id != AgentState.PLAYER_ID or witnesses.is_empty():
		return
	var now: float = GameClock.time.total_hours
	var held := ArmedRules.carried(_w.agent_for(attacker_id))
	var threat: int = ArmedRules.threat_of(held.definition) if held != null else ArmedRules.Threat.NONE
	var alarm: Alarm = _w.alarms.open(Alarm.KIND_ANIMAL, attacker_id, owner_npc, threat, pos, _w.place_at(pos, 8.0), now)
	alarm.animal_hurt_only = not killed and (alarm.animal == &"" or alarm.animal_hurt_only)
	alarm.animal = animal_id
	for id: StringName in witnesses:
		_w.alarms.sense(alarm, _w.minds.get(id), true, _distance(id, pos), now, _w.rng)
	_flush()


## Come `npc_id` affronta adesso il giocatore che ha davanti (AlarmRules.confront_mode):
## dipende da cosa ha in mano in questo momento.
func confront_mode(npc_id: StringName) -> StringName:
	var alarm: Alarm = _w.alarms.errand_of(npc_id)
	if alarm == null:
		return &""
	var held := ArmedRules.carried(_w.agent_for(AgentState.PLAYER_ID))
	var gun := held != null and ArmedRules.threat_of(held.definition) == ArmedRules.Threat.GUN
	return AlarmRules.confront_mode(alarm.is_minor(), gun)


## `npc_id` mena `target_id` a mani nude perché è andato ad affrontarlo per una cosa fatta
## a un altro (AlarmRules.bare_handed): NpcFight non tira fuori armi e mette via quella in mano.
func bare_handed(npc_id: StringName, target_id: StringName) -> bool:
	return _w.alarms.bare_handed(npc_id, target_id)


## `npc_id` è arrivato davanti al giocatore e lo affronta così (o non l'ha trovato, &""):
## il grado di ostilità lo porta al corpo (NpcFight mena, chi è ostile lo caccia); a
## distanza da un'arma da fuoco non cambia niente, lo tiene d'occhio e basta.
func confront(npc_id: StringName, mode: StringName) -> void:
	var mind: NpcMind = _w.minds.get(npc_id)
	var alarm: Alarm = _w.alarms.errand_of(npc_id)
	if mind == null or alarm == null:
		return
	if mode == AlarmRules.MODE_ATTACK or mode == AlarmRules.MODE_CHASE:
		var rel := mind.relationship_with(AgentState.PLAYER_ID)
		Assault.set_level(rel, Hostility.Level.ATTACKING if mode == AlarmRules.MODE_ATTACK else Hostility.Level.HOSTILE)
		rel.hostility_hours_left = maxf(rel.hostility_hours_left, float(Hostility.DURATION_HOURS.get(rel.hostility, 0.0)))
	_w.alarms.confronted(alarm, npc_id, mode, GameClock.time.total_hours)
	_flush()


## A ogni fotogramma (da WorldState._process).
func update() -> void:
	if _w.alarms.alarms.is_empty():
		return
	_w.alarms.step(GameClock.time.total_hours, _w.minds, _w.npc_positions, _w.rng)
	_flush()


## Il corpo di `npc_id` è arrivato sul posto a vedere (NpcAlarm): cosa trova? Guarda se
## c'è il giocatore, cosa ha in mano e se la vittima è a terra lì vicino; se lo coglie sul
## fatto nasce il ricordo (dedotto, non visto). Restituisce il verdetto (AlarmRules.verdict).
func arrive(npc_id: StringName) -> StringName:
	var mind: NpcMind = _w.minds.get(npc_id)
	var alarm: Alarm = _w.alarms.errand_of(npc_id)
	if mind == null or alarm == null:
		return &"niente"
	var here: Vector3 = _w.npc_positions.get(npc_id, alarm.pos)
	var found := {"who": &"", "gun": false, "blade": false, "victim_down": _victim_down(alarm, here)}
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	var gap := here.distance_to(_w.player_position)
	# da vicino e senza un muro in mezzo non si può non vederlo, anche se non si è ancora girato
	var close: bool = gap <= CLOSE_METERS and _w.buildings.building_at(here + Vector3.UP) == _w.buildings.building_at(_w.player_position + Vector3.UP)
	if gap <= SEE_METERS and (close or (aw != null and aw.detected)):
		found["who"] = AgentState.PLAYER_ID
		var held := ArmedRules.carried(_w.agent_for(AgentState.PLAYER_ID))
		var threat := ArmedRules.threat_of(held.definition) if held != null else ArmedRules.Threat.NONE
		found["gun"] = threat == ArmedRules.Threat.GUN
		found["blade"] = threat == ArmedRules.Threat.BLADE
	var now: float = GameClock.time.total_hours
	var verdict: StringName = _w.alarms.arrived(alarm, mind, found, now, _w.rng)
	if verdict == &"colto":
		_deduce(npc_id, alarm)
	# chi chiede conto lo chiama e gli va incontro (NpcAlarm apre il dialogo: la domanda
	# la fa lì, AlarmTalk); chi gli crede già o lascia chiedere a un altro sta a guardare
	var line := &""
	match verdict:
		&"colto", &"niente":
			line = StringName("allarme_" + String(verdict))
		&"teso", &"calmo":
			line = &"allarme_chiama"
	if line != &"":
		_say(npc_id, line, alarm.note_of(npc_id))
	_flush()
	return verdict


## Deve ancora chiedere conto al giocatore? (lo ha trovato sul posto e non ha risposto)
func asking(npc_id: StringName) -> bool:
	var alarm: Alarm = _w.alarms.alarm_for(npc_id)
	if alarm == null:
		return false
	var note := alarm.note_of(npc_id)
	return note.asked == AgentState.PLAYER_ID and not note.answered


## Oltre tanti metri l'autorità "non c'è": ci si arrangia da soli.
const AUTHORITY_FAR := 60.0

## `npc_id` è arrivato davanti al giocatore che ha colto sul fatto: prima di decidere lo
## interroga lui? Sì se l'autorità non è a portata (non c'è, dorme, è a terra, è lontana)
## e non l'ha già fatto (regola dell'utente del 13/12/2026). Da qui la domanda è aperta.
func wants_question(npc_id: StringName) -> bool:
	var alarm: Alarm = _w.alarms.errand_of(npc_id)
	if alarm == null or alarm.culprit != AgentState.PLAYER_ID:
		return false
	var note := alarm.note_of(npc_id)
	if note.questioned or not note.knows_who() or LawRules.authority(_w.minds) == npc_id:
		return false
	var chief := warn_target(npc_id)
	if chief != &"" and _distance(chief, _w.npc_positions.get(npc_id, alarm.pos)) <= AUTHORITY_FAR:
		return false
	note.asked = AgentState.PLAYER_ID
	note.answered = false
	_say(npc_id, &"allarme_chiama", note)
	_flush()
	return true


## Il giocatore se n'è andato (o non si lascia avvicinare) senza rispondere a `npc_id`:
## con un'arma in mano e la fuga, per lui è stato lui.
func ran_off(npc_id: StringName, fled: bool) -> void:
	var alarm: Alarm = _w.alarms.alarm_for(npc_id)
	if alarm == null:
		return
	var asker := alarm.note_of(npc_id)
	if asker != null and asker.knows_who() and not asker.answered:
		# l'aveva colto sul fatto e voleva sentirlo: se ne va senza rispondere, decide da sé
		_w.alarms.questioned(alarm, npc_id, _w.minds.get(npc_id), "(se ne va senza rispondere)", "non risponde", false, GameClock.time.total_hours, _w.rng)
		_flush()
		return
	var held := ArmedRules.carried(_w.agent_for(AgentState.PLAYER_ID))
	var armed := fled and held != null and ArmedRules.threat_of(held.definition) >= ArmedRules.Threat.BLADE
	if _w.alarms.ran_off(alarm, npc_id, AgentState.PLAYER_ID, armed, GameClock.time.total_hours, _w.rng):
		_deduce(npc_id, alarm)
		_say(npc_id, &"allarme_colto", alarm.note_of(npc_id))
	_flush()


## `npc_id` ha capito (senza vederlo sparare) che è stato il giocatore: nasce il ricordo.
func _deduce(npc_id: StringName, alarm: Alarm) -> void:
	var gun := alarm.kind == Alarm.KIND_SHOT or alarm.threat == ArmedRules.Threat.GUN
	var fact := RumorBus.make_fact(AgentState.PLAYER_ID, Gunfire.VERB_VILLAGE if gun else &"hit", alarm.victim, alarm.place, Gunfire.WEIGHT_VILLAGE)
	fact.source = Memory.Source.DEDUCED
	fact.reliability = 0.85
	RumorBus.report(fact, [npc_id] as Array[StringName])
	ReactionRules.fright(_w.minds[npc_id], AgentState.PLAYER_ID, GameClock.time.total_hours)


## A chi `npc_id` deve andare a dirlo: l'autorità, se è sveglia e in piedi (&"" = adesso no).
func warn_target(npc_id: StringName) -> StringName:
	var who := LawRules.authority(_w.minds)
	if who == &"" or who == npc_id or not _w.npc_positions.has(who):
		return &""
	return who if AlarmRules.is_able(_w.minds[who]) else &""


## `npc_id` ha raggiunto l'autorità e glielo dice (AlarmBook.tell).
func tell(npc_id: StringName, chief_id: StringName) -> void:
	var informer: NpcMind = _w.minds.get(npc_id)
	var chief: NpcMind = _w.minds.get(chief_id)
	var alarm: Alarm = _w.alarms.errand_of(npc_id)
	if informer == null or chief == null or alarm == null:
		return
	var note := alarm.note_of(npc_id)
	var values := _values(note, alarm)
	var says := &"allarme_denuncia" if note.knows_who() else &"allarme_denuncia_boh"
	var lines: Array[Dictionary] = [
		{"who": npc_id, "situation": says, "fallback": String(AlarmRules.LINES[says]), "values": values.merged({Challenge.LISTENER: chief_id})},
		{"who": chief_id, "situation": &"allarme_saputo", "fallback": String(AlarmRules.LINES[&"allarme_saputo"]), "values": values.merged({Challenge.LISTENER: npc_id})},
	]
	var facts: Array[Memory] = _w.alarms.tell(alarm, informer, chief, GameClock.time.total_hours, _w.rng)
	RumorBus.lines_spoken.emit(lines)
	for m: Memory in facts:
		RumorBus.rumor_spread.emit(npc_id, chief_id, m)
	_flush()


func _victim_down(alarm: Alarm, here: Vector3) -> bool:
	if alarm.victim == &"":
		return false
	if _w.corpses.has(alarm.victim):
		return (_w.corpses[alarm.victim] as Vector3).distance_to(here) <= SEE_METERS
	var victim: NpcMind = _w.minds.get(alarm.victim)
	if victim == null or not _w.npc_positions.has(alarm.victim):
		return false
	var down := victim.is_knocked_out() or victim.agent.condition.is_dying()
	return down and (_w.npc_positions[alarm.victim] as Vector3).distance_to(here) <= SEE_METERS


func _distance(id: StringName, pos: Vector3) -> float:
	var at: Variant = _w.npc_positions.get(id)
	return (at as Vector3).distance_to(pos) if at is Vector3 else 0.0


func _values(note: AlarmNote, alarm: Alarm = null) -> Dictionary:
	var names: Dictionary = RumorBus.names()
	var chief: NpcMind = _w.minds.get(LawRules.authority(_w.minds))
	return {
		"colpevole": MemoryText.name_of(note.culprit, names) if note != null and note.culprit != &"" else "qualcuno",
		"vittima": MemoryText.name_of(alarm.animal, names) if alarm != null and alarm.animal != &"" and alarm.kind == Alarm.KIND_ANIMAL else (MemoryText.name_of(note.victim, names) if note != null and note.victim != &"" else "qualcuno"),
		"autorita": chief.first_name() if chief != null else "qualcuno",
	}


## Fa dire a `npc_id` la battuta di `situation` (NpcVoice ascolta armed_seen).
func _say(npc_id: StringName, situation: StringName, note: AlarmNote) -> void:
	_w.armed_seen.emit(npc_id, situation, _values(note, _w.alarms.alarm_for(npc_id)))


## Porta fuori gli eventi del libro: registro di gioco, console, grida.
func _flush() -> void:
	for e: Dictionary in _w.alarms.drain():
		var npc_id: StringName = e["npc"]
		var kind: StringName = e["kind"]
		var detail: Dictionary = e["detail"]
		if kind == &"grida" or kind == &"versione":
			var alarm: Alarm = _w.alarms.alarm_for(npc_id)
			_say(npc_id, detail["battuta"], alarm.note_of(npc_id) if alarm != null else null)
		_w.npc_event.emit(npc_id, kind, detail)
		if print_events:
			print("[allarme] %s %s: %s %s" % ["%02d:%02d" % [GameClock.time.hour_int(), GameClock.time.minute()], npc_id, kind, _plain(detail)])


static func _plain(detail: Dictionary) -> String:
	var parts: Array[String] = []
	for key: String in detail:
		var v: Variant = detail[key]
		if v is float:
			parts.append("%s=%.0f" % [key, v])
		elif (v is StringName or v is String) and String(v) == "":
			continue
		elif v is bool and not v:
			continue
		else:
			parts.append("%s=%s" % [key, v])
	return ", ".join(parts)
