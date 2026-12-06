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
## AGGANCIO per la voce libera (LLM locale, scheda 22, non ancora fatto): un oggetto con
## `func reply(npc_id: StringName, topic: StringName, player_text: String) -> String`.
## Quando una scena in Ink arriva a una battuta col tag "#libero argomento"
## (InkSceneRun.free_topic), la finestra di dialogo potrà far scrivere il giocatore e far
## rispondere l'abitante con questa voce; poi la scena riprende dalle righe scritte.
## null (oggi) = nessuna voce libera: valgono solo le battute scritte nella scena.
var free_voice: Object = null
var _ink_loaded := false


func _init(world: Node) -> void:
	_w = world
	library = load_dir(DIR)


## Le scene in Ink entrano nella libreria la prima volta che servono (il motore di Ink
## vuole il suo nodo __InkRuntime, che all'avvio del gioco non è ancora pronto).
func _load_ink() -> void:
	if _ink_loaded:
		return
	_ink_loaded = true
	library.append_array(InkSceneRun.load_dir(InkSceneRun.DIR))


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
	_load_ink()
	if mind == null or library.is_empty():
		return null
	return (_w.scenes as SceneBook).pick(library, mind.npc_id, starts, values(mind, here))


## La scena che parte. Per una scena in Ink servono i valori di adesso (le variabili
## della scena) e se l'abitante dà del Lei al giocatore.
func begin(scene: TalkScene, mind: NpcMind = null, here: StringName = &"") -> SceneRun:
	if not scene.is_ink():
		return SceneRun.begin(scene)
	var formal := mind != null and not LineGrammar.uses_tu(mind, LineGrammar.PLAYER)
	var player_name := "forestiero"
	if mind != null and mind.player_alias.name != "":
		player_name = mind.player_alias.name
	return InkSceneRun.begin_ink(scene, values(mind, here) if mind != null else {}, formal, player_name)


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
	_load_ink()
	var text := "%d scritte · %s" % [library.size(), (_w.scenes as SceneBook).describe()]
	if not left_over.is_empty():
		var kinds: PackedStringArray = []
		for q in left_over:
			kinds.append("%s %s%s" % [q.get("kind", ""), q.get("key", ""), " (non riuscita)" if q.get("failed", false) else ""])
		text += " · in sospeso: " + ", ".join(kinds)
	return text
