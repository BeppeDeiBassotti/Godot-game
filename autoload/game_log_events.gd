class_name GameLogEvents
extends RefCounted
## Aiutante di GameLog: ascolta i segnali del paese (fatti, voci, furti, colpi, morti,
## regista, orologio...) e ne fa righe in italiano per il registro della partita.
## Solo ascolto: non cambia niente nel gioco.

var _log: Node  # GameLog


func _init(game_log: Node) -> void:
	_log = game_log


func connect_all() -> void:
	RumorBus.fact_created.connect(func(m: Memory) -> void:
		_ev(EventLog.Kind.EVENTO, "fatto: " + MemoryText.describe(m, RumorBus.names()), [m.subject, m.object]))
	RumorBus.fact_witnessed.connect(_on_fact_witnessed)
	RumorBus.rumor_spread.connect(func(from_id: StringName, to_id: StringName, m: Memory) -> void:
		_ev(EventLog.Kind.VOCI, "%s racconta a %s: %s%s" % [_n(from_id), _n(to_id), MemoryText.describe(m, RumorBus.names()),
			" (deformata: %s)" % ", ".join(m.distorted) if not m.distorted.is_empty() else ""], [from_id, to_id, m.subject]))
	RumorBus.lines_spoken.connect(func(lines: Array[Dictionary]) -> void:
		var names: PackedStringArray = []
		var ids: Array[StringName] = []
		for l: Dictionary in lines:
			var id := StringName(l.get("who", &""))
			if not ids.has(id):
				ids.append(id)
				names.append(_n(id))
		_ev(EventLog.Kind.VOCI, "si parlano: %s (%s)" % [", ".join(names), String(lines[0].get("situation", "")) if not lines.is_empty() else ""], ids))
	Director.storylet_fired.connect(func(s: Storylet) -> void:
		_ev(EventLog.Kind.EVENTO, "il regista fa partire: %s" % (s.display_name if s.display_name != "" else String(s.id))))
	Director.line_said.connect(func(npc: StringName, situation: StringName, fallback: String, _about: StringName) -> void:
		_ev(EventLog.Kind.EVENTO, "%s dice (%s): %s" % [_n(npc), situation, fallback], [npc]))
	Director.zombie_sent.connect(func(place: StringName, hours: float) -> void:
		_ev(EventLog.Kind.EVENTO, "uno zombie scende verso %s per %.0f ore" % [MemoryText.pretty(place), hours]))
	WorldState.theft_witnessed.connect(func(thief: StringName, victim: StringName, witnesses: Array[StringName]) -> void:
		_ev(EventLog.Kind.EVENTO, "furto di %s ai danni di %s (testimoni: %s)" % [_n(thief), _n(victim), _names(witnesses)], _join([thief, victim], witnesses)))
	WorldState.door_knocked.connect(func(owner: StringName, visitor: StringName, _door: Node3D, _body: Node3D) -> void:
		_ev(EventLog.Kind.EVENTO, "%s bussa da %s" % [_n(visitor), _n(owner)], [visitor, owner]))
	WorldState.intruder_found.connect(func(owner: StringName, intruder: StringName, reaction: int) -> void:
		_ev(EventLog.Kind.EVENTO, "%s trova %s in casa (reazione %s)" % [_n(owner), _n(intruder), _enum_name(VisitRules.Intrusion, reaction)], [owner, intruder]))
	WorldState.thing_missed.connect(func(owner: StringName, item: StringName, suspect: StringName) -> void:
		_ev(EventLog.Kind.EVENTO, "a %s manca %s%s" % [_n(owner), MemoryText.pretty(item), " (sospetta %s)" % _n(suspect) if suspect != &"" else ""], [owner, suspect]))
	WorldState.thing_meddled.connect(func(taker: StringName, owner: StringName, item: StringName, _lines: Dictionary) -> void:
		_ev(EventLog.Kind.EVENTO, "%s tocca roba di %s: %s" % [_n(taker), _n(owner), MemoryText.pretty(item)], [taker, owner]))
	WorldState.yard_event.connect(func(owner: StringName, who: StringName, situation: StringName) -> void:
		_ev(EventLog.Kind.EVENTO, "%s a %s nel cortile: %s" % [_n(owner), _n(who), situation], [owner, who]))
	WorldState.room_event.connect(func(owner: StringName, who: StringName, situation: StringName, room_name: String) -> void:
		_ev(EventLog.Kind.EVENTO, "%s a %s (%s): %s" % [_n(owner), _n(who), room_name, situation], [owner, who]))
	WorldState.corpse_found.connect(func(npc: StringName, dead: StringName) -> void:
		_ev(EventLog.Kind.EVENTO, "%s trova il corpo di %s" % [_n(npc), _n(dead)], [npc, dead]))
	WorldState.report_started.connect(func(npc: StringName, dead: StringName) -> void:
		_ev(EventLog.Kind.EVENTO, "%s corre ad avvertire della morte di %s" % [_n(npc), _n(dead)], [npc, dead]))
	WorldState.death_reported.connect(func(informer: StringName, listener: StringName, dead: StringName, culprit: StringName) -> void:
		_ev(EventLog.Kind.EVENTO, "%s annuncia a %s la morte di %s%s" % [_n(informer), _n(listener), _n(dead), " (colpevole: %s)" % _n(culprit) if culprit != &"" else ""], [informer, listener, dead, culprit]))
	WorldState.denounced.connect(func(accuser: StringName, listener: StringName, about: StringName, _verdict: int) -> void:
		_ev(EventLog.Kind.EVENTO, "%s mette in guardia %s su %s" % [_n(accuser), _n(listener), _n(about)], [accuser, listener, about]))
	WorldState.bond_changed.connect(func(a: StringName, b: StringName, what: StringName) -> void:
		_ev(EventLog.Kind.EVENTO, "legame tra %s e %s: %s" % [_n(a), _n(b), what], [a, b]))
	WorldState.overheard.connect(func(m: Memory, speaker: StringName, listener: StringName) -> void:
		_ev(EventLog.Kind.VOCI, "il giocatore origlia %s che dice a %s: %s" % [_n(speaker), _n(listener), MemoryText.describe(m, RumorBus.names())], [speaker, listener]))
	WorldState.shop_changed.connect(func(place: StringName, open: bool) -> void:
		_ev(EventLog.Kind.AZIONE, "%s %s" % [MemoryText.pretty(place), "apre" if open else "chiude"]))
	WorldState.armed_seen.connect(func(npc: StringName, situation: StringName, values: Dictionary) -> void:
		var item := String(values.get("arma", values.get("oggetto", "")))
		_ev(EventLog.Kind.EVENTO, "%s vede il giocatore%s e lo dice (%s)" % [_n(npc), " con " + item if item != "" else "", situation], [npc]))
	WorldState.animal_hit_reported.connect(func(attacker: StringName, animal_id: StringName, label: String, killed: bool, witnesses: Array) -> void:
		var seen: PackedStringArray = []
		var who: Array[StringName] = [attacker]
		for id: Variant in witnesses:
			seen.append(_n(StringName(id)))
			who.append(StringName(id))
		_ev(EventLog.Kind.EVENTO, "%s %s %s%s · %s" % [_n(attacker) if attacker != &"" else "qualcosa", "ammazza" if killed else "ferisce",
			label if label != "" else "una bestia", " (%s)" % animal_id if animal_id != &"" else " (senza nome: nessuno la ricorderà)",
			"visto da: " + ", ".join(seen) if not seen.is_empty() else "nessuno ha visto"], who))
	WorldState.hit_reported.connect(func(attacker: StringName, victim: StringName, knocked_out: bool, reactions: Dictionary) -> void:
		var how: PackedStringArray = []
		for id: Variant in reactions:
			how.append("%s %s" % [_n(StringName(id)), _enum_name(Hostility.Level, int(reactions[id]))])
		_ev(EventLog.Kind.EVENTO, "%s colpisce %s%s%s" % [_n(attacker), _n(victim), ", che va a terra" if knocked_out else "",
			" · reazioni: " + ", ".join(how) if not how.is_empty() else ""], _join([attacker, victim], _keys(reactions))))
	WorldState.agent_died.connect(func(npc: StringName, killer: StringName) -> void:
		_ev(EventLog.Kind.EVENTO, "muore %s%s" % [_n(npc), " (colpo mortale di %s)" % _n(killer) if killer != &"" else ""], [npc, killer]))
	WorldState.rescue_started.connect(func(rescuer: StringName, victim: StringName) -> void:
		_ev(EventLog.Kind.EVENTO, "%s va a soccorrere %s" % [_n(rescuer), _n(victim)], [rescuer, victim]))
	WorldState.rescued.connect(func(victim: StringName, rescuer: StringName) -> void:
		_ev(EventLog.Kind.EVENTO, "%s soccorre %s" % [_n(rescuer), _n(victim)], [victim, rescuer]))
	WorldState.house_job_done.connect(func(job: StringName) -> void:
		_ev(EventLog.Kind.EVENTO, "lavoro di casa finito: " + MemoryText.pretty(job)))
	WorldState.loaded.connect(func() -> void:
		_ev(EventLog.Kind.EVENTO, "partita caricata"))
	GameClock.time_skipped.connect(func(hours: float) -> void:
		_ev(EventLog.Kind.EVENTO, "passano %.1f ore (salto di tempo)" % hours))


## Una cosa fatta dal giocatore e vista da qualcuno: chi sono i testimoni, a che
## distanza, se lo stavano guardando proprio allora, e com'era messo lui (in piedi o
## accovacciato, cosa diceva l'indicatore). Se l'indicatore diceva NASCOSTO, o un
## testimone non lo stava guardando, è un difetto: riga di AVVISO.
func _on_fact_witnessed(m: Memory, witnesses: Array[StringName]) -> void:
	if m.subject != AgentState.PLAYER_ID or witnesses.is_empty():
		return
	var now: float = GameClock.time.total_hours
	var parts: PackedStringArray = []
	var blind: PackedStringArray = []
	for id in witnesses:
		var mind: NpcMind = WorldState.minds.get(id)
		if mind == null:
			continue
		var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
		var looking := aw != null and aw.watching(now)
		var how := "ti guardava" if looking else ("è quello a cui l'hai fatto" if id == m.object else "non ti guardava")
		parts.append("%s (%s, %s)" % [_n(id), _log.call(&"_distance_text", id, AgentState.PLAYER_ID), how])
		if not looking and id != m.object:
			blind.append(_n(id))
	var indicator := String(_log.call(&"indicator_text"))
	_ev(EventLog.Kind.VEDE, "testimoni di «%s»: %s · %s, indicatore %s" % [MemoryText.describe(m, RumorBus.names()),
		", ".join(parts), _log.call(&"player_state"), indicator], witnesses)
	if indicator == "NASCOSTO" or not blind.is_empty():
		_ev(EventLog.Kind.AVVISO, "testimoni sospetti per «%s»: %s" % [MemoryText.describe(m, RumorBus.names()),
			"l'indicatore diceva NASCOSTO" if blind.is_empty() else "non ti stavano guardando: " + ", ".join(blind)], witnesses)


func _ev(kind: EventLog.Kind, text: String, who: Array[StringName] = []) -> void:
	_log.call(&"add", kind, text, who)


func _n(id: StringName) -> String:
	if id == &"":
		return "qualcuno"
	if id == AgentState.PLAYER_ID:
		return "il giocatore"
	return GameLog.name_of(id)


func _join(a: Array[StringName], b: Array[StringName]) -> Array[StringName]:
	var out := a.duplicate()
	out.append_array(b)
	return out


func _keys(d: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for k: Variant in d:
		out.append(StringName(k))
	return out


func _names(ids: Array[StringName]) -> String:
	var out: PackedStringArray = []
	for id in ids:
		out.append(_n(id))
	return ", ".join(out) if not out.is_empty() else "nessuno"


static func _enum_name(e: Dictionary, value: int) -> String:
	var key: Variant = e.find_key(value)
	return String(key).to_lower() if key != null else str(value)
