class_name SphereTools
extends RefCounted
## Gli strumenti di sola lettura della sfera onnisciente: cosa può guardare Claude
## per rispondere alle domande sul gioco. Ogni strumento legge lo stato vivo
## (WorldState, GameClock, il registro GameLog se c'è, i corpi nella scena) e lo
## restituisce come testo in italiano. **Non cambia mai niente nel gioco.**
## Un nuovo strumento = una voce in SphereToolList.DEFINITIONS + un ramo in run().

## Le descrizioni degli strumenti per l'API: in SphereToolList (senza autoload, si prova nei test).
const DEFINITIONS := SphereToolList.DEFINITIONS

const DEFAULT_LOG_COUNT := 60
const MAX_MEMORIES := 60

var _tree: SceneTree


func _init(tree: SceneTree = null) -> void:
	_tree = tree


## Esegue uno strumento. Ritorna {text, error}.
func run(tool_name: String, input: Variant) -> Dictionary:
	var args: Dictionary = input if input is Dictionary else {}
	match tool_name:
		"panoramica":
			return _ok(overview())
		"scheda_abitante":
			var animal := animal_named(str(args.get("chi", "")))
			if animal != "":
				return {"text": "'%s' è un animale (%s), non un abitante: usa lo strumento animali." % [args.get("chi", ""), animal], "error": true}
			var mind := find_mind(str(args.get("chi", "")))
			return _missing(args) if mind == null else _ok(npc_sheet(mind))
		"ricordi_abitante":
			var mind := find_mind(str(args.get("chi", "")))
			return _missing(args) if mind == null else _ok(memories(mind, str(args.get("cerca", ""))))
		"registro":
			return _ok(game_log(str(args.get("chi", "")), str(args.get("tipo", "")), str(args.get("cerca", "")), int(args.get("quante", DEFAULT_LOG_COUNT))))
		"giocatore":
			return _ok(player_sheet())
		"animali":
			return _ok(animals(str(args.get("cerca", ""))))
	return {"text": "Strumento sconosciuto: %s" % tool_name, "error": true}


## L'abitante con questo id o nome (anche solo un pezzo, maiuscole ignorate).
static func find_mind(who: String) -> NpcMind:
	var key := who.strip_edges().to_lower()
	if key == "":
		return null
	var all: Array = WorldState.minds.values() + WorldState.dead_minds.values()
	for mind: NpcMind in all:
		if String(mind.npc_id) == key or mind.first_name().to_lower() == key or mind.display_name.to_lower() == key:
			return mind
	for mind: NpcMind in all:
		if mind.display_name.to_lower().contains(key) or String(mind.npc_id).contains(key):
			return mind
	return null


func overview() -> String:
	var lines: PackedStringArray = []
	var t := GameClock.time
	lines.append("Giorno %d (%s), %s, %s · meteo: %s · velocità x%.0f" % [t.day(), t.weekday_name(), t.formatted(), t.season(),
		String(Weather.Kind.keys()[Weather.for_day(t.day())]).to_lower(), GameClock.speed * GameClock.game_speed])
	lines.append_array(Director.describe(true))
	for id: StringName in WorldState.deaths.dead:
		var d: Dictionary = WorldState.deaths.dead[id]
		lines.append("MORTO: %s (%s%s)" % [id, d["cause"], (", da " + String(d["killer"])) if String(d["killer"]) != "" else ""])
	var now := t.total_hours
	lines.append("Legge: %s" % WorldState.law.describe(now))
	lines.append("Debiti: %s" % WorldState.debts.describe(now))
	lines.append("Verità emersa sui segreti: %.0f" % WorldState.truth_emerged())
	if not WorldState.stuck_log.is_empty():
		lines.append("Abitanti bloccati sul cammino finora: %d. Ultimi:" % WorldState.stuck_log.size())
		for e: Dictionary in WorldState.stuck_log.slice(-5):
			lines.append("  %s" % _plain(e))
	var player := _player()
	lines.append("Giocatore: %s%s" % [_place_name(WorldState.player_place), _pos(player)])
	lines.append("")
	lines.append("Abitanti (id · dove · cosa fa · umore · distanza):")
	var bodies := _bodies()
	for mind: NpcMind in WorldState.minds.values():
		var body: Node3D = bodies.get(mind.npc_id)
		lines.append("- %s (%s) · %s · %s · umore %.0f%s%s" % [mind.npc_id, mind.display_name,
			_place_name(WorldState.npc_places.get(mind.npc_id, &"")), NpcCard.doing(mind), mind.satisfaction,
			_mood_extra(mind), _distance(player, body)])
	return "\n".join(lines)


func npc_sheet(mind: NpcMind) -> String:
	var lines: PackedStringArray = []
	if mind.is_dead():
		lines.append("ATTENZIONE: %s È MORTO. Quello che segue è lo stato che aveva morendo (ferite, umore, ore che gli restavano): non è più vero adesso." % mind.display_name)
	NpcCard.detailed(lines, mind, WorldState.npc_places.get(mind.npc_id, &""), _names(), WorldState.make_context())
	var body: Node3D = _bodies().get(mind.npc_id)
	lines.append("  posizione: %s%s" % [_pos(body), _distance(_player(), body)])
	if mind.is_dead():
		lines.append("  È MORTO.")
	# punteggi delle azioni all'ultima scelta (Utility AI), dal più alto
	if not mind.last_scores.is_empty():
		var ids: Array = mind.last_scores.keys()
		ids.sort_custom(func(a: Variant, b: Variant) -> bool: return float(mind.last_scores[a]) > float(mind.last_scores[b]))
		var top: PackedStringArray = []
		for id: Variant in ids.slice(0, 8):
			top.append("%s %.2f" % [id, float(mind.last_scores[id])])
		lines.append("  punteggi ultima scelta: " + ", ".join(top))
	# chi percepisce (non solo il giocatore)
	var aware: PackedStringArray = []
	for id: StringName in mind.awareness:
		var aw: Awareness = mind.awareness[id]
		if aw != null and aw.level > 0.01:
			aware.append("%s %.2f%s%s" % [id, aw.level, " (lo vede adesso)" if aw.seeing else "", " (scoperto)" if aw.detected else ""])
	if not aware.is_empty():
		lines.append("  percepisce: " + ", ".join(aware))
	for s: Secret in mind.secrets:
		lines.append("  segreto: %s · il giocatore ne sa: %s · uscito %.0f" % [s.shown_title(true), SecretRules.LEVEL_NAMES[WorldState.secret_level(s)], WorldState.secret_exposure(s)])
	var rels: PackedStringArray = []
	for id: StringName in mind.relationships:
		var r: Relationship = mind.relationships[id]
		rels.append("%s: affetto %.0f, fiducia %.0f, sospetto %.0f%s" % [id, r.affection, r.trust, r.suspicion,
			(" [" + ", ".join(r.tags) + "]") if not r.tags.is_empty() else ""])
	if not rels.is_empty():
		lines.append("  rapporti: " + " | ".join(rels))
	return "\n".join(lines)


## "10:15", e per una cosa sentita dopo: "successo alle 10:15, saputo alle 16:40".
func _when(m: Memory) -> String:
	if m.game_time <= 0.0:
		return "?"
	if m.learned_time >= 0.0 and absf(m.learned_time - m.game_time) > 0.05:
		return "successo alle %s, saputo alle %s" % [Agenda.clock(m.game_time), Agenda.clock(m.learned_time)]
	return Agenda.clock(m.game_time)


func memories(mind: NpcMind, search: String) -> String:
	var names := _names()
	var key := search.strip_edges().to_lower()
	var all := mind.memory.most_interesting(mind.memory.memories.size())
	var lines: PackedStringArray = ["Ricordi di %s (%d in tutto%s):" % [mind.display_name, all.size(), (", filtro '%s'" % search) if key != "" else ""]]
	var shown := 0
	for m: Memory in all:
		var text := MemoryText.describe(m, names)
		var row := "- %s · %s%s · %s · peso %.0f · vivo %.2f%s%s" % [text, Memory.Source.keys()[m.source].to_lower(),
			(" da " + String(m.heard_from)) if m.heard_from != &"" else "", _when(m),
			m.emotional_weight, m.salience, "" if m.is_true else " · FALSO", (" · " + _place_name(m.place)) if m.place != &"" else ""]
		if key != "" and not (row.to_lower().contains(key) or String(m.subject).contains(key) or String(m.object).contains(key) or String(m.verb).contains(key)):
			continue
		lines.append(row)
		shown += 1
		if shown >= MAX_MEMORIES:
			lines.append("(altri ricordi non mostrati: usa 'cerca' per filtrare)")
			break
	if shown == 0:
		lines.append("(nessun ricordo%s)" % (" con '%s'" % search if key != "" else ""))
	return "\n".join(lines)


func game_log(who: String, kind: String, search: String, count: int) -> String:
	count = clampi(count, 1, 300)
	var glog: Node = _tree.root.get_node_or_null(^"/root/GameLog") if _tree != null else null
	var lines: PackedStringArray = []
	if glog == null or not glog.has_method(&"entries_since"):
		lines.append("Il registro di gioco (GameLog) non c'è in questa versione: posso solo dire chi si è bloccato.")
		for e: Dictionary in WorldState.stuck_log.slice(-count):
			lines.append(_plain(e))
		return "\n".join(lines)
	var mind := find_mind(who) if who != "" else null
	var who_id := String(mind.npc_id) if mind != null else who.strip_edges().to_lower()
	var key := search.strip_edges().to_lower()
	var kind_key := kind.strip_edges().to_lower()
	var picked: Array = []
	var entries: Array = glog.call(&"entries_since", 0)
	for e: Variant in entries:
		if not e is Dictionary:
			continue
		var d: Dictionary = e
		if kind_key != "" and str(d.get("tipo", "")).to_lower() != kind_key:
			continue
		if who_id != "":
			var people: Array = d.get("chi", [])
			var hit := false
			for p: Variant in people:
				if String(p) == who_id:
					hit = true
			if not hit and not str(d.get("testo", "")).to_lower().contains(who_id):
				continue
		if key != "" and not str(d.get("testo", "")).to_lower().contains(key):
			continue
		picked.append(d)
	if picked.is_empty():
		return "Nessuna voce nel registro con questi filtri (%d voci in tutto)." % entries.size()
	lines.append("Registro: %d voci trovate su %d, le ultime %d:" % [picked.size(), entries.size(), mini(count, picked.size())])
	for d: Dictionary in picked.slice(-count):
		var times := int(d.get("volte", 1))
		lines.append("[%s] %s: %s%s" % [d.get("ora", "?"), d.get("tipo", ""), d.get("testo", ""), (" (×%d)" % times) if times > 1 else ""])
	return "\n".join(lines)


## Se `who` è il nome di un animale con nome ("Otto"), la sua descrizione; altrimenti "".
static func animal_named(who: String) -> String:
	var key := who.strip_edges().to_lower()
	if key == "":
		return ""
	for def: AnimalDefinition in animal_definitions():
		var pet := def.pet_name.to_lower().trim_prefix("la ").trim_prefix("il ")
		if def.owner_id != &"" and (pet == key or def.pet_name.to_lower() == key or String(def.id) == key):
			return def.display_name
	return ""


## I tipi di animale (data/animali/*.tres).
static func animal_definitions() -> Array[AnimalDefinition]:
	var out: Array[AnimalDefinition] = []
	for f: String in DirAccess.get_files_at("res://data/animali"):
		var path := "res://data/animali/" + f.trim_suffix(".remap")
		if path.ends_with(".tres"):
			var def := load(path) as AnimalDefinition
			if def != null:
				out.append(def)
	return out


func animals(search: String) -> String:
	var key := search.strip_edges().to_lower()
	var lines: PackedStringArray = []
	var now := GameClock.time.total_hours
	var player := _player()
	var seen_ids: Dictionary = {}
	lines.append("Animali in giro adesso (nome · padrone · cosa fa · salute · distanza):")
	var shown := 0
	if _tree != null:
		for node in _tree.get_nodes_in_group(&"animal"):
			var a := node as Animal
			if a == null or a.definition == null:
				continue
			var def := a.definition
			var owner := a.owner_id()
			var mode := String(AnimalBrain.Mode.keys()[a.brain.mode]).to_lower() if a.brain != null else "?"
			var row := "- %s [%s]%s · %s · salute %.0f%s%s" % [def.display_name, def.id, (" · di " + String(owner)) if owner != &"" else " · senza padrone",
				"MORTO (il corpo sparisce dopo 90 s)" if mode == "dead" else mode, a.brain.health if a.brain != null else 0.0,
				_distance(player, a), (" · registro: " + String(a.animal_id)) if a.animal_id != &"" else ""]
			if a.animal_id != &"":
				seen_ids[a.animal_id] = true
			if key != "" and not row.to_lower().contains(key):
				continue
			lines.append(row)
			shown += 1
	if shown == 0:
		lines.append("(nessuno%s)" % (" con '%s'" % search if key != "" else ""))
	# il registro: gli animali con nome che contano per la simulazione e il salvataggio
	var reg: Dictionary = WorldState.animals.animals
	if not reg.is_empty():
		lines.append("")
		lines.append("Registro degli animali con nome (resta anche quando il corpo non c'è più):")
		for id: StringName in reg:
			var d: Dictionary = reg[id]
			var row := "- %s · di %s · %s%s%s%s" % [id, d.get("owner", ""),
				"MORTO" if bool(d.get("dead", false)) else ("manca (sparito)" if WorldState.animals.is_missing(id, now) else "vivo"),
				(" · ucciso da " + str(d["killed_by"])) if str(d.get("killed_by", "")) != "" else "",
				(" · il padrone lo sa" if bool(d.get("owner_knows", false)) else " · il padrone NON lo sa ancora") if bool(d.get("dead", false)) else "",
				"" if seen_ids.has(id) else " · nessun corpo in scena"]
			if key == "" or row.to_lower().contains(key):
				lines.append(row)
	# i tipi con un padrone che non sono né in scena né nel registro: morti e spariti
	for def: AnimalDefinition in animal_definitions():
		if def.owner_id == &"":
			continue
		var present := false
		if _tree != null:
			for node in _tree.get_nodes_in_group(&"animal"):
				var a := node as Animal
				if a != null and a.definition != null and a.definition.id == def.id:
					present = true
		if not present and not reg.has(def.id) and (key == "" or def.display_name.to_lower().contains(key)):
			lines.append("- %s: nessun corpo in scena e non è nel registro: se è stato ucciso, il corpo è sparito e la simulazione non tiene altro (solo il ricordo 'una bestia' di chi l'ha saputo)." % def.display_name)
	return "\n".join(lines)


func player_sheet() -> String:
	var lines: PackedStringArray = []
	var player := _player() as Character
	lines.append("Il giocatore è %s%s." % [_place_name(WorldState.player_place), _pos(player)])
	var agent: AgentState = WorldState.agent_for(AgentState.PLAYER_ID)
	if agent != null:
		lines.append("Salute %.0f · soldi %s" % [agent.condition.health, Money.text(agent.money)])
		var needs: PackedStringArray = []
		for n: Need in agent.needs.values():
			needs.append("%s %.0f" % [n.id, n.value])
		if not needs.is_empty():
			lines.append("Bisogni: " + ", ".join(needs))
	if player != null and player.inventory != null:
		lines.append("Inventario: " + player.inventory.summary())
	if WorldState.player_doing != null:
		lines.append("Sta facendo: " + WorldState.player_doing.display_name)
	lines.append("Come lo percepisce ognuno:")
	for mind: NpcMind in WorldState.minds.values():
		var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
		var hostility := mind.hostility_toward(AgentState.PLAYER_ID)
		lines.append("- %s: percezione %.2f%s%s · %s · stima %.0f" % [mind.first_name(), aw.level if aw != null else 0.0,
			" · lo vede adesso" if aw != null and aw.seeing else "", " · lo ha scoperto" if aw != null and aw.detected else "",
			Hostility.NAMES[hostility], mind.regard_for(AgentState.PLAYER_ID)])
	return "\n".join(lines)


func _player() -> Node3D:
	return _tree.get_first_node_in_group(&"player") as Node3D if _tree != null else null


func _bodies() -> Dictionary:
	var bodies: Dictionary = {}
	if _tree == null:
		return bodies
	for node in _tree.get_nodes_in_group(&"npc"):
		var c := node as Character
		if c != null:
			bodies[c.character_id] = c
	return bodies


static func _names() -> Dictionary:
	var names: Dictionary = {}
	for mind: NpcMind in WorldState.minds.values():
		names[mind.npc_id] = mind.first_name()
	return names


static func _mood_extra(mind: NpcMind) -> String:
	var status := MoodRules.describe(mind, GameClock.time.total_hours, Terror.CAUSE_NAMES)
	return "" if status == "" else " (%s)" % status


static func _place_name(id: StringName) -> String:
	return "per strada (fuori da ogni luogo, fermo o in cammino)" if id == &"" else "a %s [%s]" % [MemoryText.pretty(id), id]


static func _pos(n: Node3D) -> String:
	if n == null:
		return ""
	var p := n.global_position
	return " (x %.0f, y %.0f, z %.0f)" % [p.x, p.y, p.z]


static func _distance(a: Node3D, b: Node3D) -> String:
	if a == null or b == null:
		return ""
	return " · a %.0f m dal giocatore" % a.global_position.distance_to(b.global_position)


static func _plain(d: Dictionary) -> String:
	var parts: PackedStringArray = []
	for k: Variant in d:
		parts.append("%s=%s" % [k, d[k]])
	return ", ".join(parts)


static func _ok(text: String) -> Dictionary:
	return {"text": text, "error": false}


static func _missing(args: Dictionary) -> Dictionary:
	var ids: PackedStringArray = []
	for id: StringName in WorldState.minds:
		ids.append(String(id))
	return {"text": "Non trovo l'abitante '%s'. Abitanti: %s" % [args.get("chi", ""), ", ".join(ids)], "error": true}
