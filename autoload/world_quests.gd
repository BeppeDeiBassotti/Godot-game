class_name WorldQuests
extends RefCounted
## Aiutante di WorldState (come WorldScenes): le missioni con i finali nel paese vivo
## (docs/sistemi/missioni.md). Le regole sono in sim/quests/; qui c'è solo la colla:
## - quando una missione si chiude con un finale (QuestLog.ended) esegue le sue
##   conseguenze dalle stesse porte delle scene scritte a mano (WorldScenes.carry_out, R6);
## - a ogni ora, e alla fine di ogni scena, guarda se una missione in corso si è chiusa
##   da sola (un finale senza abitante le cui condizioni ora valgono), o se è persa
##   perché non c'è più nessuno con cui chiuderla.

var _w: Node  # WorldState


func _init(world: Node) -> void:
	_w = world
	(_w.quests as QuestLog).ended.connect(_on_ended)
	(_w.quests as QuestLog).changed.connect(_log)


## I valori che le condizioni delle missioni leggono adesso: con `mind` quelli di un
## dialogo con lui, senza solo quelli del giocatore (per i passi del menu).
func values(mind: NpcMind = null, here: StringName = &"") -> Dictionary:
	return QuestFacts.collect(mind, _w.make_context(), _w.player_knowledge, _w.agents.get(AgentState.PLAYER_ID), here)


func on_hour(_day: int, _hour: int) -> void:
	check()


## Chiude le missioni in corso che si sono chiuse da sole, o che non si possono più chiudere.
func check() -> void:
	var book: QuestLog = _w.quests
	var now: float = GameClock.time.total_hours
	var facts := {}
	for id: StringName in _w.quest_defs:
		var def: QuestDefinition = _w.quest_defs[id]
		if not book.is_active(id) or def.endings.is_empty():
			continue
		if facts.is_empty():
			facts = values()
		var ending := QuestRules.auto_ending(def, facts)
		if ending != null:
			book.finish(id, now, ending.id)
		elif not QuestRules.closers(def).any(func(who: StringName) -> bool: return _w.minds.has(who)):
			book.finish(id, now, QuestLog.LOST)


## Le conseguenze del finale: le prende chi ascoltava, o chi ha dato la missione, o il
## primo ancora in paese tra quelli che potevano chiuderla.
func _on_ended(quest_id: StringName, ending_id: StringName, npc_id: StringName) -> void:
	var def: QuestDefinition = _w.quest_defs.get(quest_id)
	var ending := def.ending(ending_id) if def != null else null
	if ending == null or ending.effects.is_empty():
		return
	var who: Array[StringName] = [npc_id, def.giver]
	who.append_array(QuestRules.closers(def))
	for id in who:
		var mind: NpcMind = _w.minds.get(id)
		if mind != null:
			_w.scene_works.carry_out(ending.requests(), mind, _w.npc_places.get(id, &""), quest_id)
			return


## Nel registro della partita (F4): presa, finita, e come.
func _log(quest_id: StringName, state: int) -> void:
	var def: QuestDefinition = _w.quest_defs.get(quest_id)
	if def == null:
		return
	var text := "missione presa: %s" % def.title
	if state == QuestLog.State.DONE:
		var how := (_w.quests as QuestLog).ending_of(quest_id)
		text = "missione finita: %s%s" % [def.title, " (%s)" % how if how != &"" else ""]
	GameLog.add(EventLog.Kind.EVENTO, text, [def.giver] as Array[StringName])


## Una riga per F3.
func describe() -> String:
	return (_w.quests as QuestLog).describe()
