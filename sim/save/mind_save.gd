class_name MindSave
extends RefCounted
## Salva e rimette a posto lo stato vivo di una NpcMind (aiutante del salvataggio,
## così npc_mind.gd resta corto). Le parti che vengono dalla scheda (azioni, impegni,
## frasario, voce, passatempi) non si salvano: le rifà NpcMind.from_definition().
## L'azione in corso non si salva: dopo il caricamento la mente ne sceglie una nuova
## (gli impegni di oggi e il tempo già dato a ognuno restano nell'agenda).


static func to_dict(mind: NpcMind) -> Dictionary:
	var rels := {}
	for id: StringName in mind.relationships:
		rels[String(id)] = (mind.relationships[id] as Relationship).to_dict()
	var aware := {}
	for id: StringName in mind.awareness:
		aware[String(id)] = (mind.awareness[id] as Awareness).to_dict()
	return {
		"agent": mind.agent.to_dict(),
		"personality": mind.personality.to_dict(),
		"drift": mind.drift.to_dict(),
		"reaction": mind.reaction.to_dict() if mind.reaction != null else {},
		"reaction_watch": mind.reaction_watch.duplicate(true),
		"memory": mind.memory.to_dict(),
		"relationships": rels,
		"awareness": aware,
		"household": mind.household.to_dict() if mind.household != null else {},
		"agenda": mind.agenda.to_dict(),
		"day_plan": mind.day_plan.duplicate(true),
		"goals": mind.goals.to_dict(),
		"intentions": mind.intentions.to_dict(),
		"now": mind._now,
		"bonds_day": mind.bonds_day,
		"covert": mind.covert.duplicate(true),
		"rescuing": mind.rescuing,
		"first_goals": mind.first_goals.duplicate(),
		"noticed_missing_keys": mind.noticed_missing_keys.duplicate(),
		"stolen_items": mind.stolen_items.duplicate(true),
		"knocks": mind.knocks.duplicate(),
		"guests": mind.guests.duplicate(),
		"last_talk_with": mind.last_talk_with.duplicate(),
		"spoke_with": mind.spoke_with.duplicate(),
		"shut_out_at": mind.shut_out_at.duplicate(),
		"blocked_until": mind.blocked_until.duplicate(),
		"done_at": mind.done_at.duplicate(),
		"awake_until": mind.awake_until,
		"blocked_paths": mind.blocked_paths,
		"last_player_talk": mind.last_player_talk,
		"last_player_affection_gain": mind.last_player_affection_gain,
		"warmth": SaveCodec.plain(mind.warmth),
		"hurry": mind.hurry.duplicate(),
		"recent_lines": mind.recent_lines.duplicate(),
		"recent_tics": mind.recent_tics.duplicate(),
		"topic_progress": mind.topic_progress.duplicate(true),
		"told_player": mind.told_player.duplicate(),
		"seen_clues": mind.seen_clues.duplicate(),
		"challenged": mind.challenged.duplicate(),
		"rebukes": mind.rebukes.duplicate(),
		"reporting": mind.reporting,
		"attachments": SaveCodec.plain(mind.attachments),
		"player_alias": mind.player_alias.to_dict(),
		"story": mind.story.to_dict(),
		"vice": mind.vice.duplicate(true),
	}


## Versa `d` su una mente appena creata dalla sua scheda.
static func load_dict(mind: NpcMind, d: Dictionary) -> void:
	if d.is_empty():
		return
	mind.agent.load_dict(d.get("agent", {}))
	if d.has("personality"):
		mind.personality.load_dict(d["personality"])
	if d.has("drift"):
		mind.drift = CharacterDrift.from_dict(d["drift"])
	var r: Dictionary = d.get("reaction", {})
	mind.reaction = Reaction.from_dict(r) if not r.is_empty() else null
	mind.reaction_watch = (d.get("reaction_watch", {}) as Dictionary).duplicate(true)
	mind.memory.load_dict(d.get("memory", {}))
	mind.fresh_cache.clear()
	mind.fresh_cache_version = -1
	# Le relazioni della scheda che il salvataggio non conosce restano (con il legame
	# di coppia di Bonds.start_family): in un salvataggio di una versione prima certi
	# abitanti non c'erano ancora (Ines, Gigi, la Pina, Nino). Le altre sono quelle salvate.
	var from_definition := mind.relationships
	mind.relationships = {}
	var rels: Dictionary = d.get("relationships", {})
	for id: Variant in rels:
		mind.relationships[StringName(id)] = Relationship.from_dict(rels[id])
	for id: StringName in from_definition:
		if not mind.relationships.has(id):
			mind.relationships[id] = from_definition[id]
	mind.awareness.clear()
	var aware: Dictionary = d.get("awareness", {})
	for id: Variant in aware:
		mind.awareness[StringName(id)] = Awareness.from_dict(aware[id])
	if mind.household != null:
		mind.household.load_dict(d.get("household", {}))
	mind.agenda = Agenda.from_dict(d.get("agenda", {}))
	mind.day_plan = (d.get("day_plan", {}) as Dictionary).duplicate(true)
	_load_goals(mind, d.get("goals", {}))
	mind.intentions.load_dict(d.get("intentions", {}))
	mind._now = float(d.get("now", 0.0))
	mind.bonds_day = int(d.get("bonds_day", 0))
	mind.covert.clear()
	var covert: Dictionary = d.get("covert", {})
	for k: Variant in covert:
		mind.covert[String(k)] = {"scares": int((covert[k] as Dictionary).get("scares", 0)), "wary_until": int((covert[k] as Dictionary).get("wary_until", 0))}
	mind.rescuing = StringName(d.get("rescuing", ""))
	mind.first_goals = SaveCodec.names(d.get("first_goals", []))
	mind.noticed_missing_keys = SaveCodec.by_uid(d.get("noticed_missing_keys", {}))
	mind.stolen_items.clear()
	var stolen := SaveCodec.by_uid(d.get("stolen_items", {}))
	for uid: int in stolen:
		var rec: Dictionary = (stolen[uid] as Dictionary).duplicate()
		for k: String in ["item", "suspect", "from", "seen"]:
			if rec.has(k):
				rec[k] = StringName(rec[k])
		mind.stolen_items[uid] = rec
	mind.knocks = SaveCodec.floats_by_id(d.get("knocks", {}))
	mind.guests = SaveCodec.floats_by_id(d.get("guests", {}))
	mind.last_talk_with = SaveCodec.floats_by_id(d.get("last_talk_with", {}))
	mind.spoke_with = SaveCodec.floats_by_id(d.get("spoke_with", {}))
	mind.shut_out_at = SaveCodec.floats_by_id(d.get("shut_out_at", {}))
	mind.blocked_until = SaveCodec.floats_by_id(d.get("blocked_until", {}))
	mind.done_at = SaveCodec.floats_by_id(d.get("done_at", {}))
	mind.awake_until = float(d.get("awake_until", -1.0))
	mind.blocked_paths = int(d.get("blocked_paths", 0))
	mind.last_player_talk = float(d.get("last_player_talk", -1.0))
	mind.last_player_affection_gain = float(d.get("last_player_affection_gain", -1.0))
	mind.warmth = SaveCodec.floats_by_id(d.get("warmth", {}))
	mind.hurry.clear()
	var hurry: Dictionary = d.get("hurry", {})
	for k: Variant in hurry:
		mind.hurry[String(k)] = float(hurry[k])
	mind.recent_lines = SaveCodec.names(d.get("recent_lines", []))
	mind.recent_tics.clear()
	for t: Variant in d.get("recent_tics", []):
		mind.recent_tics.append(String(t))
	mind.topic_progress.clear()
	var topics: Dictionary = d.get("topic_progress", {})
	for id: Variant in topics:
		var t: Dictionary = (topics[id] as Dictionary).duplicate(true)
		t["level"] = int(t.get("level", 0))
		t["asks"] = int(t.get("asks", 0))
		t["lied"] = bool(t.get("lied", false))
		mind.topic_progress[StringName(id)] = t
	mind.told_player = SaveCodec.ints_by_id(d.get("told_player", {}))
	mind.seen_clues = SaveCodec.names(d.get("seen_clues", []))
	mind.rebukes.clear()
	var rb := SaveCodec.by_uid(d.get("rebukes", {}))
	for uid: int in rb:
		mind.rebukes[uid] = float(rb[uid])
	mind.reporting = StringName(d.get("reporting", ""))
	mind.challenged.clear()
	var ch := SaveCodec.by_uid(d.get("challenged", {}))
	for uid: int in ch:
		mind.challenged[uid] = int(ch[uid])
	mind.player_alias = PlayerAlias.from_dict(d.get("player_alias", {}))
	mind.story = StoryHeard.from_dict(d.get("story", {}))
	mind.vice = (d.get("vice", {}) as Dictionary).duplicate(true)
	if d.has("attachments"):
		mind.attachments.clear()
		var att: Dictionary = d["attachments"]
		for item_id: Variant in att:
			mind.attachments[StringName(item_id)] = float(att[item_id])
	# Si riparte senza azione: al prossimo tick sceglie da capo.
	mind.current = null
	mind.current_target = &""
	mind.current_elapsed = 0.0
	mind.current_total = 0.0
	mind._started = false


## Gli obiettivi dati da fuori (eventi) hanno la definizione dentro l'evento: se la
## mente non la conosce più, l'obiettivo si lascia cadere invece di restare a metà.
static func _load_goals(mind: NpcMind, d: Dictionary) -> void:
	mind.goals.load_dict(d)
	for g: Goal in mind.goals.goals.duplicate():
		if not mind.goals.definitions.has(g.goal_id):
			mind.goals.goals.erase(g)
