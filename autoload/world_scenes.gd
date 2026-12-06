class_name WorldScenes
extends RefCounted
## Aiutante di WorldState (come WorldHouse): le scene scritte a mano nel paese vivo
## (scheda 19, P4). Collega i dati (TalkScene in data/dialogue/scene/), le regole pure
## (SceneFacts, SceneRun, SceneApply) e il registro (SceneBook, in WorldState.scenes)
## alle menti e al giocatore. La finestra di dialogo chiederà qui se c'è una scena
## pronta e qui la chiuderà: non scrive nel registro per conto suo.
##
## - values(): i valori che le condizioni leggono, adesso, per un abitante.
## - ready(): la scena che può cominciare con lui in questo modo, o null.
## - begin(): la scena che parte (SceneRun).
## - finish(): scena finita: conseguenze eseguite dalle porte giuste, registro aggiornato.

const DIR := "res://data/dialogue/scene"

var _w: Node  # WorldState
## Tutte le scene scritte (modelli condivisi, senza stato).
var library: Array[TalkScene] = []
## Le richieste dell'ultima scena che nessuna porta ha eseguito (si vedono in F3).
var left_over: Array[Dictionary] = []


func _init(world: Node) -> void:
	_w = world
	library = load_dir(DIR)


## Le scene di una cartella, in ordine di nome (una cartella che non c'è = nessuna scena).
static func load_dir(dir: String) -> Array[TalkScene]:
	var out: Array[TalkScene] = []
	if not DirAccess.dir_exists_absolute(dir):
		return out
	var files := Array(DirAccess.get_files_at(dir))
	files.sort()
	for file: String in files:
		var name := file.trim_suffix(".remap")
		if not name.ends_with(".tres"):
			continue
		var scene := load("%s/%s" % [dir, name]) as TalkScene
		if scene != null:
			out.append(scene)
	return out


func values(mind: NpcMind, here: StringName = &"") -> Dictionary:
	var player: AgentState = _w.agents.get(AgentState.PLAYER_ID)
	return SceneFacts.collect(mind, _w.make_context(), _w.player_knowledge, player, here, _w.scenes)


## La scena pronta con `mind` nel modo `starts` (TalkScene.ON_GREETING…), o null.
func ready(mind: NpcMind, starts: StringName, here: StringName = &"") -> TalkScene:
	if mind == null or library.is_empty():
		return null
	return (_w.scenes as SceneBook).pick(library, mind.npc_id, starts, values(mind, here))


func begin(scene: TalkScene) -> SceneRun:
	return SceneRun.begin(scene)


## La scena è finita (o è stata lasciata a un finale): esegue le conseguenze e la segna.
## Una scena interrotta prima di un finale non lascia niente e si può rivivere.
func finish(run: SceneRun, mind: NpcMind, here: StringName = &"") -> void:
	if run == null or mind == null or run.ending == &"":
		return
	var now: float = GameClock.time.total_hours
	var player: AgentState = _w.agents.get(AgentState.PLAYER_ID)
	left_over = SceneApply.apply(run.requests, mind, _w.player_knowledge, player, _w.items, now, GameClock.time.day())
	var still: Array[Dictionary] = []
	for q in left_over:
		if StringName(q.get("kind", &"")) == SceneEffect.REMEMBER and not q.get("failed", false):
			_remember(q, mind, here)
		else:
			still.append(q)
	left_over = still
	(_w.scenes as SceneBook).record(run, GameClock.time.day())


## Un ricordo nato in una scena è un fatto come gli altri: passa da RumorBus.report(),
## con l'abitante come testimone, così pesa sulla stima e può girare come voce.
func _remember(q: Dictionary, mind: NpcMind, here: StringName) -> void:
	var subject := StringName(q.get("subject", &""))
	var object := StringName(q.get("object", &""))
	var fact := RumorBus.make_fact(
		subject if subject != &"" else AgentState.PLAYER_ID,
		StringName(q.get("key", &"")),
		object if object != &"" else mind.npc_id,
		here, float(q.get("amount", 0.0)))
	RumorBus.report(fact, [mind.npc_id] as Array[StringName])


func describe() -> String:
	var text := "%d scritte · %s" % [library.size(), (_w.scenes as SceneBook).describe()]
	if not left_over.is_empty():
		var kinds: PackedStringArray = []
		for q in left_over:
			kinds.append("%s %s%s" % [q.get("kind", ""), q.get("key", ""), " (non riuscita)" if q.get("failed", false) else ""])
		text += " · in sospeso: " + ", ".join(kinds)
	return text
