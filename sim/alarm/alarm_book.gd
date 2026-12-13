class_name AlarmBook
extends RefCounted
## Le emergenze in corso (scheda 26) e il giro che le fa andare avanti: chi percepisce
## cosa (sense), chi decide quando (step), chi grida a chi (il grido porta l'informazione
## e la parte presa), chi ci ripensa se nessuno è partito per la caserma, chi arriva a
## vedere (arrived) e chi lo dice all'autorità (tell). Sta in WorldState.alarms, si salva
## (sezione `allarmi`). Regole pure: il tempo è in ore di gioco, il caso arriva da fuori.
##
## Tutto quello che succede finisce in `events` (chi, cosa, dettagli): la colla
## (autoload/world_alarm.gd) li svuota, li manda al registro di gioco e fa parlare i corpi.

## Due fatti dello stesso colpevole entro queste ore e questi metri sono la stessa emergenza.
const MERGE_HOURS := 0.5
const MERGE_METERS := 60.0
## Un'emergenza si chiude dopo queste ore di gioco.
const EXPIRE_HOURS := 6.0

## Il fatto nudo che arriva all'autorità per ogni tipo di emergenza (_bare_fact).
const BARE_VERBS := {Alarm.KIND_WOUND: &"hit", Alarm.KIND_DEATH: &"killed", Alarm.KIND_SHOT: &"shot_in_village"}

var alarms: Array[Alarm] = []
var next_id := 1
## Il dopo: npc_id -> ora di gioco fino a cui resta in guardia (AlarmRules.GUARD_HOURS).
## Dura più dell'emergenza, che dopo EXPIRE_HOURS si chiude.
var guard: Dictionary = {}
## Di cosa: npc_id -> {kind, place, hour} dell'emergenza più grave di cui ha saputo
## (AlarmAftermath: ne parla finché resta in guardia).
var after: Dictionary = {}
## [{npc, kind, detail}] da svuotare con drain().
var events: Array[Dictionary] = []


## L'emergenza per questo fatto: quella già aperta dello stesso colpevole lì vicino (che
## peggiora, se serve), o una nuova.
func open(kind: StringName, culprit: StringName, victim: StringName, threat: int, pos: Vector3, place: StringName, now: float) -> Alarm:
	for a: Alarm in alarms:
		if a.culprit == culprit and now - a.hour <= MERGE_HOURS and a.pos.distance_to(pos) <= MERGE_METERS:
			a.worsen(kind, victim, threat)
			return a
	var alarm := Alarm.new()
	alarm.id = next_id
	next_id += 1
	alarm.kind = kind
	alarm.culprit = culprit
	alarm.victim = victim
	alarm.threat = threat
	alarm.pos = pos
	alarm.place = place
	alarm.hour = now
	alarm.last_change = now
	alarms.append(alarm)
	return alarm


## `mind` ha percepito l'emergenza: l'ha vista (sa chi, a chi, con cosa) o ha solo sentito
## il colpo. Nasce o si aggiorna la sua nota, e tra un attimo deciderà cosa fare.
func sense(alarm: Alarm, mind: NpcMind, saw: bool, distance: float, now: float, rng: RandomNumberGenerator) -> void:
	if mind == null or mind.is_dead() or mind.is_knocked_out() or mind.npc_id == alarm.culprit:
		return
	var note := alarm.note_of(mind.npc_id)
	var fresh := note == null
	if fresh:
		note = AlarmNote.new()
		note.source = AlarmNote.Source.HEARD
		alarm.notes[mind.npc_id] = note
	var learned := fresh
	note.shots += 1
	if saw:
		learned = learned or note.source != AlarmNote.Source.SAW or note.victim != alarm.victim
		note.source = AlarmNote.Source.SAW
		note.culprit = alarm.culprit
		note.victim = alarm.victim
		note.threat = alarm.threat
	var kind := &"sparo_sentito"
	if saw:
		kind = &"sparo_visto" if alarm.kind == Alarm.KIND_SHOT else &"aggressione_vista"
		if alarm.animal != &"" and alarm.kind in [Alarm.KIND_ANIMAL, Alarm.KIND_SHOT]:
			kind = &"bestia_ferita_vista" if alarm.animal_hurt_only and alarm.kind == Alarm.KIND_ANIMAL else &"bestia_uccisa_vista"
	_event(mind.npc_id, kind, {"chi": alarm.culprit if saw else &"", "vittima": note.victim, "bestia": alarm.animal if saw else &"", "distanza": distance, "luogo": alarm.place, "colpi": note.shots, "dorme": mind.is_asleep()})
	if mind.npc_id == LawRules.authority({mind.npc_id: mind}) and note.knows_who():
		_authority_knows(alarm, mind.npc_id, now)
	# decide chi ha saputo qualcosa di nuovo; un colpo in più fa ripensare chi non è già
	# in fuga o in corsa verso la caserma
	if learned or not note.role in [AlarmRules.Role.FLEE, AlarmRules.Role.WARN]:
		_schedule(note, now, rng)


## Il giro: fa decidere chi doveva decidere, gridare chi doveva gridare, e fa ripensare
## qualcuno se nessuno è partito per la caserma. `minds`: npc_id -> NpcMind (i vivi),
## `positions`: npc_id -> Vector3.
func step(now: float, minds: Dictionary, positions: Dictionary, rng: RandomNumberGenerator) -> void:
	for i in range(alarms.size() - 1, -1, -1):
		if now - alarms[i].hour > EXPIRE_HOURS:
			alarms.remove_at(i)
	for npc_id: StringName in guard.keys():
		if now >= float(guard[npc_id]):
			guard.erase(npc_id)
			after.erase(npc_id)
	if alarms.is_empty():
		return
	var authority := LawRules.authority(minds)
	for alarm: Alarm in alarms:
		for npc_id: StringName in alarm.notes.keys():
			var note: AlarmNote = alarm.notes[npc_id]
			var mind: NpcMind = minds.get(npc_id)
			# chi è finito a terra non sta più scappando né correndo da nessuno
			if mind != null and note.role != AlarmRules.Role.NONE and (mind.is_knocked_out() or mind.is_dying()):
				# se non aveva ancora fatto in tempo a gridare, grida cadendo: chi è a portata
				# d'orecchio lo viene a sapere (prima un ferito steso subito restava un segreto)
				if note.shout_at >= 0.0 and note.shouts == 0 and not mind.is_dead():
					_shout(alarm, mind, note, minds, positions, authority, now, rng)
				note.shout_at = -1.0
				note.role = AlarmRules.Role.NONE
			if note.decide_at >= 0.0 and now >= note.decide_at:
				note.decide_at = -1.0
				if AlarmRules.is_able(mind):
					_decide(alarm, mind, note, authority, positions, now, rng)
			if note.shout_at >= 0.0 and now >= note.shout_at:
				note.shout_at = -1.0
				if AlarmRules.is_able(mind):
					_shout(alarm, mind, note, minds, positions, authority, now, rng)
		_collect(alarm, minds, positions, authority, now, rng)
		_second_thought(alarm, minds, authority, now, rng)


## È ancora in guardia per un'emergenza di cui ha saputo (anche chiusa da un pezzo)?
func on_guard(npc_id: StringName, now: float) -> bool:
	return now < float(guard.get(npc_id, -1.0))


## Ore di gioco di guardia che gli restano (0 = tranquillo).
func guard_left(npc_id: StringName, now: float) -> float:
	return maxf(float(guard.get(npc_id, now)) - now, 0.0)


## La parte che `npc_id` ha adesso in una delle emergenze aperte (la più recente).
func role_of(npc_id: StringName) -> AlarmRules.Role:
	var alarm := alarm_for(npc_id)
	return (alarm.note_of(npc_id).role as AlarmRules.Role) if alarm != null else AlarmRules.Role.NONE


## L'emergenza più recente in cui `npc_id` ha una parte da fare con le gambe (andare a
## vedere, correre dall'autorità, andare ad affrontarlo), o null.
func errand_of(npc_id: StringName) -> Alarm:
	var alarm := alarm_for(npc_id)
	if alarm == null:
		return null
	return alarm if alarm.note_of(npc_id).role in [AlarmRules.Role.CHECK, AlarmRules.Role.WARN, AlarmRules.Role.CONFRONT] else null


## `mind` ha appena soccorso `victim_id`: la vittima gli dice chi è stato. Se c'è
## un'emergenza aperta per lei e la vittima sa il colpevole, il soccorritore lo sa come chi
## l'ha visto e decide la sua parte (spesso corre dall'autorità). Senza, chi arrivava per
## primo, prima di ogni grido, lo rimetteva in piedi e non lo diceva a nessuno. True se
## gliel'ha detto.
func told_by_victim(victim_id: StringName, mind: NpcMind, now: float, rng: RandomNumberGenerator) -> bool:
	if mind == null:
		return false
	for i in range(alarms.size() - 1, -1, -1):
		var alarm := alarms[i]
		var said := alarm.note_of(victim_id)
		if alarm.victim != victim_id or said == null or not said.knows_who():
			continue
		sense(alarm, mind, true, 0.0, now, rng)
		return true
	return false


## Chi sa che `victim_id` è stato colpito (l'ha visto, o gliel'hanno gridato): tra loro si
## cerca chi lo soccorre anche se da dove sono non lo vedono (Mortality.rescuer_for).
func informed_of(victim_id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for alarm: Alarm in alarms:
		for npc_id: StringName in alarm.notes:
			if (alarm.notes[npc_id] as AlarmNote).victim == victim_id and npc_id != victim_id and not out.has(npc_id):
				out.append(npc_id)
	return out


## `mind` voleva arrivare a `victim_id` (soccorrerlo) e non ci riesce, c'è una porta chiusa
## a chiave di mezzo: se l'autorità non sa ancora niente ci corre lui. True se parte.
func run_for_help(victim_id: StringName, mind: NpcMind, now: float, rng: RandomNumberGenerator) -> bool:
	if not AlarmRules.is_able(mind) or Childhood.is_child(mind):
		return false
	for i in range(alarms.size() - 1, -1, -1):
		var alarm := alarms[i]
		if alarm.victim != victim_id or alarm.is_warned():
			continue
		var note := alarm.note_of(mind.npc_id)
		if note == null:
			note = AlarmNote.new()
			note.source = AlarmNote.Source.HEARD
			alarm.notes[mind.npc_id] = note
		note.victim = victim_id
		note.decide_at = -1.0
		if note.role == AlarmRules.Role.WARN:
			return true
		_put_on_guard(alarm, mind, now)
		_event(mind.npc_id, &"ci_ripensa", {"perche": "la porta è chiusa, serve l'autorità"})
		_set_role(alarm, mind.npc_id, note, AlarmRules.Role.WARN, now, true)
		note.shout_at = now + AlarmRules.hours(rng.randf_range(AlarmRules.SHOUT_SECONDS.x, AlarmRules.SHOUT_SECONDS.y))
		return true
	return false


## L'emergenza più recente di cui `npc_id` sa qualcosa, o null.
func alarm_for(npc_id: StringName) -> Alarm:
	for i in range(alarms.size() - 1, -1, -1):
		if alarms[i].notes.has(npc_id):
			return alarms[i]
	return null


## `mind` è arrivato a vedere e trova questo (AlarmRules.verdict). Restituisce il verdetto;
## se l'ha colto sul fatto adesso sa chi è stato (il ricordo lo fa nascere la colla) e
## decide di nuovo.
func arrived(alarm: Alarm, mind: NpcMind, found: Dictionary, now: float, rng: RandomNumberGenerator) -> StringName:
	var note := alarm.note_of(mind.npc_id)
	if note == null:
		return &"niente"
	var verdict := AlarmRules.verdict(alarm.kind, found)
	var who: StringName = found.get("who", &"")
	note.checked = true
	if bool(found.get("victim_down", false)):
		note.victim = alarm.victim
	match verdict:
		&"colto":
			note.culprit = who
			note.threat = ArmedRules.Threat.GUN if bool(found.get("gun", false)) else ArmedRules.Threat.BLADE
		&"teso", &"calmo":
			# uno alla volta: chiede il primo che arriva (e l'autorità, sempre, per conto suo);
			# chi crede che non c'entri non glielo richiede
			var is_chief := mind.npc_id == LawRules.authority({mind.npc_id: mind})
			if note.cleared == who and not is_chief:
				verdict = &"scagionato"
			elif _asker_done(alarm) or alarm.asker == mind.npc_id or is_chief:
				note.asked = who
				if not is_chief:
					alarm.asker = mind.npc_id
			else:
				verdict = &"guarda"
	_event(mind.npc_id, &"arriva_e_vede", {"chi": who, "esito": verdict, "vittima": note.victim, "luogo": alarm.place})
	if verdict == &"teso" or verdict == &"calmo":
		_event(mind.npc_id, &"chiede_spiegazioni", {"chi": who, "tono": verdict})
	_set_role(alarm, mind.npc_id, note, AlarmRules.Role.WATCH, now, false)
	if verdict == &"colto":
		_schedule(note, now, rng)
	return verdict


## `informer` l'ha detto all'autorità `chief` faccia a faccia: lei sa tutto quello che sa
## lui (i ricordi passano come in una denuncia), e chi l'ha detto lo sa che è stato detto.
## Restituisce i ricordi nati nell'autorità.
func tell(alarm: Alarm, informer: NpcMind, chief: NpcMind, now: float, rng: RandomNumberGenerator) -> Array[Memory]:
	var mine := alarm.note_of(informer.npc_id)
	if mine == null:
		return []
	var theirs := alarm.note_of(chief.npc_id)
	if theirs == null:
		theirs = AlarmNote.new()
		theirs.source = AlarmNote.Source.TOLD
		theirs.told_by = informer.npc_id
		alarm.notes[chief.npc_id] = theirs
	_merge(theirs, mine)
	var facts := _pass_memories(alarm, informer, chief, rng)
	if facts.is_empty() and mine.knows_who():
		var bare := _bare_fact(alarm, mine, informer, chief, now)
		if bare != null:
			facts.append(bare)
	mine.knows_warned = true
	theirs.knows_warned = true
	alarm.warned_by = informer.npc_id
	alarm.warned_hour = now
	_event(informer.npc_id, &"avverte_autorita", {"chi": chief.npc_id, "colpevole": mine.culprit, "vittima": mine.victim, "luogo": alarm.place})
	_set_role(alarm, informer.npc_id, mine, AlarmRules.Role.WATCH, now, false)
	_schedule(mine, now, rng)
	_schedule(theirs, now, rng)
	return facts


## Il giocatore ha risposto a `npc_id` (AlarmTalk ha già cambiato la nota), oppure se n'è
## andato senza rispondere (`fled`): lui decide di nuovo la sua parte, e lo dirà agli altri.
func answered(alarm: Alarm, npc_id: StringName, said: String, outcome: String, now: float, rng: RandomNumberGenerator) -> void:
	var note := alarm.note_of(npc_id)
	if note == null:
		return
	note.answered = true
	if alarm.asker == npc_id:
		alarm.asker = &""
	_event(npc_id, &"spiegazione", {"risposta": said, "esito": outcome, "colpevole": note.culprit})
	note.decide_at = -1.0
	_schedule(note, now, rng)
	if note.cleared != &"" and not note.silenced:
		note.shout_at = now + AlarmRules.hours(rng.randf_range(AlarmRules.SHOUT_SECONDS.x, AlarmRules.SHOUT_SECONDS.y))


## `npc_id` aveva colto sul fatto il giocatore e l'ha interrogato (AlarmTalk): adesso
## decide dal carattere (AlarmRules.judge) e lo grida. Restituisce la parte che si prende
## (CONFRONT = gli va addosso: il corpo lo fa subito, NpcAlarm).
func questioned(alarm: Alarm, npc_id: StringName, mind: NpcMind, said: String, outcome: String, believed: bool, now: float, rng: RandomNumberGenerator) -> AlarmRules.Role:
	var note := alarm.note_of(npc_id)
	if note == null:
		return AlarmRules.Role.NONE
	note.questioned = true
	note.answered = true
	note.decide_at = -1.0
	if alarm.asker == npc_id:
		alarm.asker = &""
	var role := AlarmRules.Role.WATCH if note.silenced else AlarmRules.judge(mind, believed)
	if role == AlarmRules.Role.WARN and (alarm.is_warned() or LawRules.authority({npc_id: mind}) == npc_id):
		role = AlarmRules.Role.WATCH
	_event(npc_id, &"interroga", {"risposta": said, "esito": outcome, "decide": String(AlarmRules.ROLE_NAMES[role]), "colpevole": note.culprit})
	_set_role(alarm, npc_id, note, role, now, false)
	if role == AlarmRules.Role.FLEE:
		Terror.terrify(mind, Terror.CORPSE_HOURS, Terror.CAUSE_SHOTS, now)
	if role in [AlarmRules.Role.WARN, AlarmRules.Role.FLEE]:
		note.shout_at = now + AlarmRules.hours(rng.randf_range(AlarmRules.SHOUT_SECONDS.x, AlarmRules.SHOUT_SECONDS.y))
	return role


## Chi doveva rispondere a `npc_id` è scappato via: con un'arma in mano è una confessione,
## senza resta il sospetto.
func ran_off(alarm: Alarm, npc_id: StringName, who: StringName, armed: bool, now: float, rng: RandomNumberGenerator) -> bool:
	var note := alarm.note_of(npc_id)
	if note == null or note.answered:
		return false
	if armed:
		note.culprit = who
		if note.threat == AlarmNote.UNKNOWN_THREAT:
			note.threat = alarm.threat
	answered(alarm, npc_id, "(se ne va senza rispondere)", "scappa: è stato lui" if armed else "se ne va: sospetto", now, rng)
	return armed


## `npc_id` è arrivato davanti a chi è stato e lo affronta in questo modo
## (AlarmRules.confront_mode), oppure non l'ha trovato (`mode` = &""): la sua parte con le
## gambe è finita, il resto lo fa il corpo (rissa, cacciarlo) o niente.
func confronted(alarm: Alarm, npc_id: StringName, mode: StringName, now: float) -> void:
	var note := alarm.note_of(npc_id)
	if note == null:
		return
	if mode == &"":
		_event(npc_id, &"non_lo_trova", {"colpevole": note.culprit, "luogo": alarm.place})
	else:
		_event(npc_id, &"affronta", {"modo": String(mode).replace("_", " "), "colpevole": note.culprit, "luogo": alarm.place})
		note.confronted = mode == AlarmRules.MODE_ATTACK or mode == AlarmRules.MODE_CHASE
	_set_role(alarm, npc_id, note, AlarmRules.Role.WATCH, now, false)


## `npc_id` sta menando `culprit` perché è andato ad affrontarlo per un'emergenza (non
## perché le ha prese lui): allora a mani nude (AlarmRules.bare_handed).
func bare_handed(npc_id: StringName, culprit: StringName) -> bool:
	for alarm: Alarm in alarms:
		if alarm.culprit == culprit and AlarmRules.bare_handed(alarm.note_of(npc_id), npc_id):
			return true
	return false


## Il giocatore ha fermato `npc_id` che correva dall'autorità (AlarmTalk): una volta sola.
func stopped(alarm: Alarm, npc_id: StringName) -> void:
	var note := alarm.note_of(npc_id)
	if note == null:
		return
	note.stopped = true
	_event(npc_id, &"messaggero_fermato", {"colpevole": note.culprit, "luogo": alarm.place})


## L'autorità, quando sa dell'emergenza ed è in piedi, raccoglie le versioni di chi ha
## vicino: ognuno le dice quello che sa e lei non sa ancora (chi è stato, a chi, con
## cosa), con i suoi ricordi. Chi è stato zittito non dice niente; i bambini nemmeno.
func _collect(alarm: Alarm, minds: Dictionary, positions: Dictionary, authority: StringName, now: float, rng: RandomNumberGenerator) -> void:
	var chief: NpcMind = minds.get(authority)
	var mine := alarm.note_of(authority) if authority != &"" else null
	if mine == null or not AlarmRules.is_able(chief) or not positions.has(authority):
		return
	var here: Vector3 = positions[authority]
	for npc_id: StringName in alarm.notes:
		var note: AlarmNote = alarm.notes[npc_id]
		var mind: NpcMind = minds.get(npc_id)
		if npc_id == authority or note.silenced or not AlarmRules.is_able(mind) or Childhood.is_child(mind) or not positions.has(npc_id):
			continue
		if here.distance_to(positions[npc_id]) > AlarmRules.COLLECT_METERS:
			continue
		var news := _merge(mine, note)
		if news.is_empty() and note.knows_warned:
			continue  # la sua l'ha già detta (o sa che l'autorità sa già tutto)
		var facts := _pass_memories(alarm, mind, chief, rng) if note.knows_who() else ([] as Array[Memory])
		if news.is_empty() and facts.is_empty():
			continue
		note.knows_warned = true
		_event(npc_id, &"versione", {"a": authority, "dice": ", ".join(news) if not news.is_empty() else "quello che ha visto", "colpevole": note.culprit, "battuta": &"allarme_denuncia" if note.knows_who() else &"allarme_denuncia_boh"})
		if mine.knows_who():
			_authority_knows(alarm, authority, now)
		_schedule(mine, now, rng)


## Nessuno sta più chiedendo: chi chiedeva ha avuto risposta, o ha saputo chi è stato.
func _asker_done(alarm: Alarm) -> bool:
	var note := alarm.note_of(alarm.asker) if alarm.asker != &"" else null
	return note == null or note.answered or note.knows_who()


func drain() -> Array[Dictionary]:
	var out := events
	events = []
	return out


func to_dict() -> Dictionary:
	var list: Array = []
	for a: Alarm in alarms:
		list.append(a.to_dict())
	var g := {}
	for npc_id: StringName in guard:
		g[String(npc_id)] = guard[npc_id]
	return {"next_id": next_id, "alarms": list, "guard": g, "after": SaveCodec.plain(after)}


static func from_dict(d: Dictionary) -> AlarmBook:
	var book := AlarmBook.new()
	book.next_id = int(d.get("next_id", 1))
	for a: Dictionary in d.get("alarms", []):
		book.alarms.append(Alarm.from_dict(a))
	var g: Dictionary = d.get("guard", {})
	for npc_id: String in g:
		book.guard[StringName(npc_id)] = float(g[npc_id])
	var after_saved: Dictionary = d.get("after", {})
	for npc_id: String in after_saved:
		var rec: Dictionary = after_saved[npc_id]
		book.after[StringName(npc_id)] = {"kind": StringName(String(rec.get("kind", ""))), "place": StringName(String(rec.get("place", ""))), "hour": float(rec.get("hour", 0.0))}
	return book


# --- dentro -------------------------------------------------------------------

func _schedule(note: AlarmNote, now: float, rng: RandomNumberGenerator) -> void:
	if note.decide_at < 0.0:
		note.decide_at = now + AlarmRules.hours(rng.randf_range(AlarmRules.DECIDE_SECONDS.x, AlarmRules.DECIDE_SECONDS.y))


func _decide(alarm: Alarm, mind: NpcMind, note: AlarmNote, authority: StringName, positions: Dictionary, now: float, rng: RandomNumberGenerator) -> void:
	var here: Vector3 = positions.get(mind.npc_id, alarm.pos)
	var sit := {
		"authority": authority, "distance": here.distance_to(alarm.pos), "armed": Assault.is_armed(mind), "minor": alarm.is_minor(),
		"regard_victim": mind.affection_for(note.victim) if note.victim != &"" else 0.0, "now": now,
	}
	# chi le ha prese e ha risposto con le mani: i conti li sta regolando lui
	if mind.npc_id == alarm.victim and alarm.is_minor() and mind.hostility_toward(alarm.culprit) == Hostility.Level.ATTACKING:
		note.fought = true
	sit["hold_warn"] = AlarmRules.holds_warn(mind, note, alarm.culprit, alarm.is_minor())
	_put_on_guard(alarm, mind, now)
	var role := AlarmRules.choose(mind, note, alarm.kind, sit, rng)
	if role == note.role:
		return
	_set_role(alarm, mind.npc_id, note, role, now, true)
	note.shout_at = now + AlarmRules.hours(rng.randf_range(AlarmRules.SHOUT_SECONDS.x, AlarmRules.SHOUT_SECONDS.y))
	if role == AlarmRules.Role.FLEE:
		Terror.terrify(mind, Terror.SHOTS_HOURS if alarm.kind == Alarm.KIND_SHOT else Terror.CORPSE_HOURS, Terror.CAUSE_SHOTS, now)


## Il dopo: chi ha saputo resta in guardia, e la porta di casa sua resta chiusa a chiave.
func _put_on_guard(alarm: Alarm, mind: NpcMind, now: float) -> void:
	var hours := AlarmRules.guard_hours(alarm.kind, alarm.is_minor())
	if hours <= 0.0:
		return
	var known: Dictionary = after.get(mind.npc_id, {})
	if known.is_empty() or int(Alarm.RANK.get(alarm.kind, 0)) >= int(Alarm.RANK.get(known.get("kind", &""), 0)):
		after[mind.npc_id] = {"kind": alarm.kind, "place": alarm.place, "hour": alarm.hour}
	if now + hours <= float(guard.get(mind.npc_id, -1.0)):
		return
	if not guard.has(mind.npc_id):
		_event(mind.npc_id, &"resta_in_guardia", {"ore": hours, "luogo": alarm.place})
	guard[mind.npc_id] = now + hours
	if mind.household != null:
		mind.household.become_cautious(hours)


func _set_role(alarm: Alarm, npc_id: StringName, note: AlarmNote, role: AlarmRules.Role, now: float, announce: bool) -> void:
	note.role = role
	note.role_hour = now
	alarm.last_change = now
	if role == AlarmRules.Role.WARN:
		note.warner = npc_id
		note.warner_hour = now
	if announce:
		var kind := &"decide"
		if role == AlarmRules.Role.FLEE:
			kind = &"fugge"
		elif role == AlarmRules.Role.CHECK:
			kind = &"va_a_vedere"
		_event(npc_id, kind, {"parte": String(AlarmRules.ROLE_NAMES[role]), "sa": String(AlarmNote.SOURCE_NAMES[note.source]), "colpevole": note.culprit, "luogo": alarm.place})


## Il grido: chi è a portata d'orecchio e può sentire viene a sapere quello che sa chi
## grida, e cosa sta andando a fare.
func _shout(alarm: Alarm, mind: NpcMind, note: AlarmNote, minds: Dictionary, positions: Dictionary, authority: StringName, now: float, rng: RandomNumberGenerator) -> void:
	if note.shouts >= AlarmRules.MAX_SHOUTS or not positions.has(mind.npc_id) or note.silenced:
		return
	# una scazzottata non mette in piedi il paese: la grida chi c'era, non chi l'ha saputo
	if alarm.is_minor() and note.source == AlarmNote.Source.TOLD:
		return
	note.shouts += 1
	var here: Vector3 = positions[mind.npc_id]
	var situation: StringName = AlarmRules.ROLE_LINES.get(note.role, &"allarme_guardo")
	if note.role == AlarmRules.Role.FLEE and not note.knows_who():
		situation = &"allarme_fuga_boh"
	if note.role == AlarmRules.Role.WARN and not note.knows_who():
		situation = &"allarme_denuncia_boh"
	if note.cleared != &"" and not note.knows_who():
		situation = &"allarme_scagiona"
	# prima chi sente, poi il grido: se nessuno ne impara niente (lo sanno già tutti) non
	# si grida in coro; chi scappa dopo aver visto con i suoi occhi grida comunque
	var heard_by: Array[Dictionary] = []
	for other_id: StringName in positions:
		var other: NpcMind = minds.get(other_id)
		if other_id == mind.npc_id or other_id == alarm.culprit or not AlarmRules.is_able(other):
			continue
		var dist := here.distance_to(positions[other_id])
		if dist <= AlarmRules.SHOUT_RADIUS:
			var e := _hear(alarm, mind, note, other, dist, authority, now, rng)
			if not e.is_empty():
				heard_by.append(e)
	if heard_by.is_empty() and not (note.role == AlarmRules.Role.FLEE and note.source == AlarmNote.Source.SAW):
		note.shouts -= 1
		return
	_event(mind.npc_id, &"grida", {"battuta": situation, "colpevole": note.culprit, "vittima": note.victim, "autorita": authority, "parte": String(AlarmRules.ROLE_NAMES[note.role]), "lo_sentono": heard_by.size()})
	events.append_array(heard_by)


## `listener` sente il grido di `speaker`. Restituisce l'evento da registrare, o {} se
## non ha imparato niente di nuovo.
func _hear(alarm: Alarm, speaker: NpcMind, said: AlarmNote, listener: NpcMind, dist: float, authority: StringName, now: float, rng: RandomNumberGenerator) -> Dictionary:
	var note := alarm.note_of(listener.npc_id)
	var news: Array[String] = []
	if note == null:
		note = AlarmNote.new()
		note.source = AlarmNote.Source.TOLD
		note.told_by = speaker.npc_id
		alarm.notes[listener.npc_id] = note
		news.append("c'è un'emergenza")
	news.append_array(_merge(note, said))
	if said.role == AlarmRules.Role.WARN and note.warner != speaker.npc_id:
		# due che partono insieme: resta chi l'ha deciso prima, l'altro fa altro
		if note.role != AlarmRules.Role.WARN or said.role_hour < note.role_hour:
			note.warner = speaker.npc_id
			note.warner_hour = now
			news.append("%s corre dall'autorità" % speaker.npc_id)
	if said.knows_who():
		var passed := _pass_memories(alarm, speaker, listener, rng)
		if passed.is_empty() and listener.npc_id == authority:
			_bare_fact(alarm, said, speaker, listener, now)
	if news.is_empty():
		return {}
	if listener.npc_id == authority and note.knows_who():
		_authority_knows(alarm, listener.npc_id, now)
	_schedule(note, now, rng)
	return {"npc": listener.npc_id, "kind": &"grido_sentito", "detail": {"da": speaker.npc_id, "distanza": dist, "viene_a_sapere": ", ".join(news), "colpevole": note.culprit}}


## `mine` impara da `theirs` quello che non sapeva. Restituisce le novità, a parole.
func _merge(mine: AlarmNote, theirs: AlarmNote) -> Array[String]:
	var news: Array[String] = []
	if theirs.knows_who() and not mine.knows_who():
		mine.culprit = theirs.culprit
		news.append("è stato %s" % theirs.culprit)
	if theirs.threat != AlarmNote.UNKNOWN_THREAT and mine.threat == AlarmNote.UNKNOWN_THREAT:
		mine.threat = theirs.threat
		news.append("con %s" % ["le mani", "un attrezzo", "una lama", "un'arma da fuoco"][clampi(theirs.threat, 0, 3)])
	if theirs.victim != &"" and mine.victim == &"":
		mine.victim = theirs.victim
		news.append("a %s" % theirs.victim)
	if theirs.cleared != &"" and mine.cleared == &"" and not mine.knows_who() and not theirs.knows_who():
		mine.cleared = theirs.cleared
		news.append("%s non c'entra" % theirs.cleared)
	if theirs.knows_warned and not mine.knows_warned:
		mine.knows_warned = true
		news.append("l'autorità lo sa già")
	return news


## Con il grido (o la denuncia) passano i ricordi pesanti che chi parla ha del colpevole
## da quando è cominciata l'emergenza: così chi ascolta lo sa come lo sa per una voce
## (Offense, Justice, il terrore quando lo rivede funzionano da soli).
func _pass_memories(alarm: Alarm, speaker: NpcMind, listener: NpcMind, rng: RandomNumberGenerator) -> Array[Memory]:
	var out: Array[Memory] = []
	var who := alarm.note_of(speaker.npc_id).culprit if alarm.note_of(speaker.npc_id) != null else &""
	if who == &"" or who == listener.npc_id:
		return out
	for m: Memory in speaker.memory.memories:
		if m.subject != who or m.emotional_weight > AlarmRules.FACT_WEIGHT or m.game_time < alarm.hour - 0.05 or listener.memory.knows(m.key()):
			continue
		var heard := m.retold(speaker.npc_id, 0.0, rng, listener._now)
		heard.reliability = maxf(heard.reliability, 0.8)  # gridato sul momento, col fiato corto: ci si crede
		listener.memory.add(heard)
		out.append(heard)
	return out


## Chi grida ha visto chi è stato ma non ne ha ancora il ricordo (il grido parte prima
## che il colpo arrivi alla memoria): all'autorità arriva comunque il fatto nudo, chi ha
## fatto cosa a chi, altrimenti sa il nome ma non ha un caso e non lo cerca. Dalla prova
## "porta sfondata" (13/12/2026). Null se non c'è niente da dire o lo sa già.
func _bare_fact(alarm: Alarm, said: AlarmNote, speaker: NpcMind, listener: NpcMind, now: float) -> Memory:
	var verb: StringName = BARE_VERBS.get(alarm.kind, &"")
	if verb == &"" or said.culprit == &"" or said.culprit == listener.npc_id:
		return null
	var m := Memory.new()
	m.id = StringName("allarme_%d_%s" % [alarm.id, listener.npc_id])
	m.subject = said.culprit
	m.verb = verb
	m.object = said.victim if said.victim != &"" else alarm.victim
	m.place = alarm.place
	m.game_time = alarm.hour
	m.learned_time = now
	m.source = Memory.Source.HEARD
	m.heard_from = speaker.npc_id
	m.reliability = 0.8
	m.emotional_weight = -60.0
	if listener.memory.knows(m.key()):
		return null
	listener.memory.add(m)
	return m


func _authority_knows(alarm: Alarm, authority: StringName, now: float) -> void:
	if alarm.is_warned():
		return
	alarm.warned_by = authority
	alarm.warned_hour = now
	(alarm.notes[authority] as AlarmNote).knows_warned = true
	_event(authority, &"autorita_sa", {"colpevole": alarm.note_of(authority).culprit, "luogo": alarm.place})


## Nessuno è partito per la caserma (o chi era partito è a terra): chi sa chi è stato, o
## che c'è una vittima, ci ripensa, e il più adatto ci va lui.
func _second_thought(alarm: Alarm, minds: Dictionary, authority: StringName, now: float, rng: RandomNumberGenerator) -> void:
	if alarm.is_warned() or authority == &"" or now - alarm.last_change < AlarmRules.SECOND_THOUGHT_HOURS:
		return
	var best: StringName = &""
	var best_fit := -INF
	for npc_id: StringName in alarm.notes:
		var note: AlarmNote = alarm.notes[npc_id]
		var mind: NpcMind = minds.get(npc_id)
		if not AlarmRules.is_able(mind):
			continue
		if note.role == AlarmRules.Role.WARN or note.decide_at >= 0.0:
			return  # c'è già chi corre, o qualcuno sta ancora decidendo
		if npc_id == authority or Childhood.is_child(mind) or not (note.knows_who() or note.victim != &""):
			continue
		if AlarmRules.holds_warn(mind, note, alarm.culprit, alarm.is_minor()):
			continue  # sta menando, o sta ancora scappando: ci penserà dopo
		var fit := AlarmRules.errand_fitness(mind, note) + rng.randf_range(0.0, 0.05)
		if fit > best_fit:
			best_fit = fit
			best = npc_id
	if best == &"":
		return
	var chosen: AlarmNote = alarm.notes[best]
	chosen.warner = &""
	_event(best, &"ci_ripensa", {"perche": "nessuno è andato dall'autorità"})
	_set_role(alarm, best, chosen, AlarmRules.Role.WARN, now, true)
	chosen.shout_at = now + AlarmRules.hours(rng.randf_range(AlarmRules.SHOUT_SECONDS.x, AlarmRules.SHOUT_SECONDS.y))


func _event(npc_id: StringName, kind: StringName, detail: Dictionary) -> void:
	events.append({"npc": npc_id, "kind": kind, "detail": detail})
