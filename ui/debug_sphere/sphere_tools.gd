class_name SphereTools
extends RefCounted
## Gli strumenti di sola lettura della sfera onnisciente: cosa può guardare Claude
## per rispondere alle domande sul gioco. Ogni strumento legge lo stato vivo
## (WorldState, GameClock, il registro GameLog se c'è, i corpi nella scena) e lo
## restituisce come testo in italiano. **Non cambia mai niente nel gioco.**
## Un nuovo strumento = una voce in DEFINITIONS + un ramo in run().

## Le descrizioni degli strumenti per l'API (formato "tools" dei Messages).
const DEFINITIONS := [
	{
		"name": "panoramica",
		"description": "Lo stato del paese adesso: giorno, ora, stagione, meteo, polso del paese (regista), morti, legge, debiti, abitanti bloccati sul cammino, e una riga per ogni abitante (dove è, cosa fa, umore, distanza dal giocatore). Usalo per primo se non sai da dove partire.",
		"input_schema": {"type": "object", "properties": {}, "additionalProperties": false},
	},
	{
		"name": "scheda_abitante",
		"description": "La scheda completa di un abitante: cosa fa e perché (punteggi delle azioni), agenda, obiettivi, intenzioni, legami, carattere, umore e umore forte (es. terrorizzato), bisogni, cosa pensa del giocatore e degli altri, quanto percepisce il giocatore, segreti, posizione. Accetta l'id (es. ernesto) o il nome.",
		"input_schema": {"type": "object", "properties": {"chi": {"type": "string", "description": "id o nome dell'abitante"}}, "required": ["chi"], "additionalProperties": false},
	},
	{
		"name": "ricordi_abitante",
		"description": "I ricordi di un abitante, dai più importanti: cosa ha visto o sentito, da chi l'ha saputo, quando, dove, quanto pesa (emotional_weight -100..100), se è vero. Filtra con 'cerca' (una parola, es. il nome di una persona, un luogo, 'furto').",
		"input_schema": {"type": "object", "properties": {"chi": {"type": "string"}, "cerca": {"type": "string", "description": "parola da cercare nei ricordi (facoltativa)"}}, "required": ["chi"], "additionalProperties": false},
	},
	{
		"name": "registro",
		"description": "Il registro di gioco: le ultime voci (errori, avvisi, abitanti bloccati, decisioni dell'IA, cosa vede e sente ognuno, voci che passano di bocca in bocca, eventi). Filtra per abitante ('chi'), per tipo (errore, avviso, blocco, ia, lento, nota, evento, azione, ora, vede, sente, voci) e per parola ('cerca').",
		"input_schema": {"type": "object", "properties": {
			"chi": {"type": "string", "description": "id o nome dell'abitante (facoltativo)"},
			"tipo": {"type": "string", "description": "tipo di voce (facoltativo)"},
			"cerca": {"type": "string", "description": "parola da cercare (facoltativa)"},
			"quante": {"type": "integer", "description": "quante voci al massimo, dalle più recenti (predefinito 60)"},
		}, "additionalProperties": false},
	},
	{
		"name": "giocatore",
		"description": "Il giocatore: dove è, salute, bisogni, soldi, inventario, cosa ha in mano, e per ogni abitante quanto lo sta percependo, se lo vede adesso, se è ostile.",
		"input_schema": {"type": "object", "properties": {}, "additionalProperties": false},
	},
]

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
			var mind := find_mind(str(args.get("chi", "")))
			return _missing(args) if mind == null else _ok(npc_sheet(mind))
		"ricordi_abitante":
			var mind := find_mind(str(args.get("chi", "")))
			return _missing(args) if mind == null else _ok(memories(mind, str(args.get("cerca", ""))))
		"registro":
			return _ok(game_log(str(args.get("chi", "")), str(args.get("tipo", "")), str(args.get("cerca", "")), int(args.get("quante", DEFAULT_LOG_COUNT))))
		"giocatore":
			return _ok(player_sheet())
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


func memories(mind: NpcMind, search: String) -> String:
	var names := _names()
	var key := search.strip_edges().to_lower()
	var all := mind.memory.most_interesting(mind.memory.memories.size())
	var lines: PackedStringArray = ["Ricordi di %s (%d in tutto%s):" % [mind.display_name, all.size(), (", filtro '%s'" % search) if key != "" else ""]]
	var shown := 0
	for m: Memory in all:
		var text := MemoryText.describe(m, names)
		var row := "- %s · %s%s · %s · peso %.0f · vivo %.2f%s%s" % [text, Memory.Source.keys()[m.source].to_lower(),
			(" da " + String(m.heard_from)) if m.heard_from != &"" else "", Agenda.clock(m.game_time) if m.game_time > 0.0 else "?",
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
	return "in cammino" if id == &"" else "a %s [%s]" % [MemoryText.pretty(id), id]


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
