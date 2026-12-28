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
## - on_hour(): le conseguenze rimandate; depart(): chi lascia il paese per sempre.

const DIR := "res://data/dialogue/scene"
## Stima persa da chi viene piantato a metà di una scena.
const LEFT_REGARD := -3.0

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
	return SceneFacts.collect(mind, _w.make_context(), _w.player_knowledge, player, here, _w.scenes, null, _w.debts)


## La scena pronta con `mind` nel modo `starts` (TalkScene.ON_GREETING…), o null.
## Non comincia con chi non si è ancora presentato, dorme, o ha altro per la testa
## (ostilità, un torto di cui chiedere conto): prima viene quello che dice la simulazione.
func ready(mind: NpcMind, starts: StringName, here: StringName = &"") -> TalkScene:
	_load_ink()
	if mind == null or not _has_scene(mind.npc_id, starts) or not _w.player_knowledge.has_met(mind.npc_id):
		return null
	var me := AgentState.PLAYER_ID
	if _w.law.pursuit == me:
		return null  # l'appuntato gli corre dietro: non è il momento
	if mind.is_asleep() or mind.hostility_toward(me) != Hostility.Level.NONE or Offense.shuns(mind, me) or ExplainTalk.pending(mind, me) != null:
		return null
	return (_w.scenes as SceneBook).pick(library, mind.npc_id, starts, values(mind, here))


## La scena che parte quando il giocatore gli parla: quella del saluto, o quella per cui
## stava per venirgli incontro lui.
func greeting(mind: NpcMind, here: StringName = &"") -> TalkScene:
	var hello := ready(mind, TalkScene.ON_GREETING, here)
	var coming := ready(mind, TalkScene.ON_APPROACH, here)
	return coming if hello == null or (coming != null and coming.priority > hello.priority) else hello


## Ha una scena da vivere con il giocatore, che è lì: gli va incontro (NpcApproach).
func wants_to_approach(mind: NpcMind, here: StringName) -> TalkScene:
	if here == &"" or here != _w.player_place or GameClock.time.total_hours < mind.intentions.next_approach:
		return null
	if PlayerTalk.is_busy(mind) or Terror.is_terrified(mind, GameClock.time.total_hours):
		return null
	return ready(mind, TalkScene.ON_APPROACH, here)


## C'è almeno una scena non ancora vissuta che comincia così con `npc_id`? (controllo
## veloce, prima di raccogliere tutti i valori)
func _has_scene(npc_id: StringName, starts: StringName) -> bool:
	for s in library:
		if s.npc_id == npc_id and s.starts == starts and not (_w.scenes as SceneBook).has_played(s.id):
			return true
	return false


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


## La scena è finita: esegue le conseguenze e la segna. `walked_off` = il giocatore se
## n'è andato a metà: se aveva già risposto qualcosa la scena è vissuta e l'abitante ci
## resta un po' male; se non aveva ancora aperto bocca (o è stato l'abitante a scappare)
## non lascia niente e si può rivivere.
func finish(run: SceneRun, mind: NpcMind, here: StringName = &"", walked_off := false) -> void:
	if run == null or mind == null:
		return
	if run.ending == &"":
		if not walked_off or not run.answered:
			return
		run.ending = SceneBook.LEFT_HALFWAY
		run.requests.append(SceneEffect.make(SceneEffect.REGARD, LEFT_REGARD).to_request())
	left_over.clear()
	_run(run.requests, mind, here, run.scene.id)
	(_w.scenes as SceneBook).record(run, GameClock.time.day())
	_w.quest_works.check()  # una missione può chiudersi per come è finita la scena


## Le conseguenze di una missione chiusa (WorldQuests): le stesse richieste delle scene,
## dalle stesse porte. `source_id` = l'id della missione, per quelle rimandate.
func carry_out(requests: Array, mind: NpcMind, here: StringName, source_id: StringName) -> void:
	left_over.clear()
	_run(requests, mind, here, source_id)


## Esegue le richieste: prima quelle che bastano le menti (SceneApply), poi quelle che
## hanno bisogno del paese.
func _run(requests: Array, mind: NpcMind, here: StringName, scene_id: StringName) -> void:
	var player: AgentState = _w.agents.get(AgentState.PLAYER_ID)
	var now: float = GameClock.time.total_hours
	for q in SceneApply.apply(requests, mind, _w.player_knowledge, player, _w.items, now, GameClock.time.day(), _w.minds):
		if q.get("failed", false) or not _in_the_village(q, mind, here, scene_id):
			left_over.append(q)


## Una richiesta che passa dal paese vivo. False se non si è potuta fare.
func _in_the_village(q: Dictionary, mind: NpcMind, here: StringName, scene_id: StringName) -> bool:
	var key := StringName(q.get("key", &""))
	var amount := float(q.get("amount", 0.0))
	var subject := StringName(q.get("subject", &""))
	var object := StringName(q.get("object", &""))
	var now: float = GameClock.time.total_hours
	match StringName(q.get("kind", &"")):
		SceneEffect.REMEMBER:
			_report(subject if subject != &"" else AgentState.PLAYER_ID, key, object if object != &"" else mind.npc_id, amount, here, [mind.npc_id])
		SceneEffect.FACT:
			_report(subject, key, object, amount, here, _people(String(q.get("text", "")), mind, here))
		SceneEffect.REVEAL:
			return _reveal(SecretCatalog.shared().find(key), _people(String(q.get("text", "")), mind, here), mind, now)
		SceneEffect.BETWEEN:
			var a: NpcMind = _w.minds.get(subject)
			var b: NpcMind = _w.minds.get(object)
			if a == null or b == null:
				return false
			a.relationship_with(object).adjust_lasting(amount, amount * 0.5)
			b.relationship_with(subject).adjust_lasting(amount, amount * 0.5)
		SceneEffect.PACT:
			return _pact(key, String(q.get("text", "")), subject if subject != &"" else mind.npc_id, now)
		SceneEffect.PAUSE:
			return _pause(SecretCatalog.shared().find(key), int(amount))
		SceneEffect.DENY:
			(_w.secrets as SecretBook).fire(key, SecretAftermath.DENIES)
		SceneEffect.SETTLE:
			return _settle(mind, amount, now)
		SceneEffect.DEPART:
			return depart(mind.npc_id, String(q.get("text", "")))
		SceneEffect.LATER:
			(_w.scenes as SceneBook).postpone(q, mind.npc_id, scene_id, now)
		_:
			return false
	return true


## Un fatto nato in una scena è un fatto come gli altri: passa da RumorBus.report(), così
## pesa sulla stima di chi lo sa e può girare come voce.
func _report(subject: StringName, verb: StringName, object: StringName, weight: float, here: StringName, witnesses: Array[StringName]) -> void:
	if not witnesses.is_empty():
		RumorBus.report(RumorBus.make_fact(subject, verb, object, here, weight), witnesses)


## "rosa pina", "presenti" (chi è lì sveglio, compreso chi parla) o "paese" (tutti) ->
## gli id di chi c'è ancora.
func _people(text: String, mind: NpcMind, here: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for word in text.split(" ", false):
		for id: StringName in _w.minds:
			var there: bool = id == mind.npc_id or (here != &"" and _w.npc_places.get(id, &"") == here and not (_w.minds[id] as NpcMind).is_asleep())
			if (word == "paese" or StringName(word) == id or (word == "presenti" and there)) and not out.has(id):
				out.append(id)
	return out


func _reveal(secret: Secret, people: Array[StringName], teller: NpcMind, now: float) -> bool:
	if secret == null or not secret.has_fact():
		return false
	for id in people:
		var m: NpcMind = _w.minds[id]
		if secret.holders().has(id):
			continue
		var fact := secret.fact_memory(now)
		fact.source = Memory.Source.HEARD
		fact.heard_from = teller.npc_id
		fact.emotional_weight = CovertRules.WITNESS_WEIGHT
		m.memory.add(fact)
	(_w.secrets as SecretBook).forget_cache()
	return true


## Il patto sul segreto, come quelli di SecretTalk: una promessa non cancella un ricatto.
func _pact(secret_id: StringName, kind: String, npc_id: StringName, now: float) -> bool:
	var secret := SecretCatalog.shared().find(secret_id)
	if secret == null:
		return false
	var book: SecretBook = _w.secrets
	var key := SecretTalk.pact_key(secret, npc_id)
	var old: Dictionary = book.pacts.get(key, {})
	if kind == SecretTalk.PACT_BLACKMAIL:
		book.pacts[key] = {"kind": kind, "hour": now, "count": int(old.get("count", 0)) + 1}
	elif old.is_empty():
		book.pacts[key] = {"kind": kind, "hour": now}
	return true


func _pause(secret: Secret, for_days: int) -> bool:
	if secret == null:
		return false
	var until: int = GameClock.time.day() + for_days
	for id: StringName in secret.holders():
		var m: NpcMind = _w.minds.get(id)
		if m == null:
			continue
		var row: Dictionary = m.covert.get(String(secret.id), {"scares": 0, "wary_until": 0})
		row["wary_until"] = maxi(int(row["wary_until"]), until)
		m.covert[String(secret.id)] = row
	return true


## Il giocatore salda tutto quello che deve a `mind`, con `percent` di interessi.
func _settle(mind: NpcMind, percent: float, now: float) -> bool:
	var player: AgentState = _w.agents.get(AgentState.PLAYER_ID)
	var paid := 0
	for d in (_w.debts as DebtBook).between(AgentState.PLAYER_ID, mind.npc_id):
		var res := DebtRules.repay(_w.debts, d, player, mind.agent, d.amount, now)
		paid += int(res["paid"])
		_w.lending.player_repaid(d, res)
	var extra := int(roundf(paid * percent / 100.0))
	if extra > 0:
		Money.pay(player, mind.agent, mini(extra, player.money))
	_w.debts_changed.emit()
	return paid > 0


## A ogni ora: le conseguenze che dovevano arrivare più avanti (SceneEffect.LATER).
## Quelle di chi nel frattempo è morto o partito si perdono.
func on_hour(_day: int, _hour: int) -> void:
	var book: SceneBook = _w.scenes
	for p in book.take_due(GameClock.time.total_hours):
		var mind: NpcMind = _w.minds.get(p["npc"])
		if mind == null:
			continue
		var request: Dictionary = p["request"]
		if StringName(request["kind"]) == SceneEffect.DEPART and not _out_of_sight(mind.npc_id):
			p["at"] = GameClock.time.total_hours + 1.0
			book.pending.append(p)  # sparirebbe davanti al giocatore: più tardi
			continue
		_run([request], mind, _w.npc_places.get(mind.npc_id, &""), p["scene"])


func _out_of_sight(npc_id: StringName) -> bool:
	var at: Variant = _w.npc_positions.get(npc_id)
	return not at is Vector3 or (at as Vector3).distance_to(_w.player_position) > Departures.UNSEEN_METRES


## Porta unica di chi lascia il paese per sempre (decisione dell'utente, 06/12/2026):
## la mente smette di vivere qui (come per i morti sta in dead_minds, per i nomi e il
## salvataggio), il corpo sparisce (Npc ascolta agent_left), i conti si chiudono, il
## paese lo viene a sapere.
func depart(npc_id: StringName, where: String) -> bool:
	var mind: NpcMind = _w.minds.get(npc_id)
	if mind == null or not (_w.departures as Departures).record(npc_id, where, GameClock.time.total_hours):
		return false
	_w.minds.erase(npc_id)
	_w.dead_minds[npc_id] = mind
	_w.npc_positions.erase(npc_id)
	_w.npc_places.erase(npc_id)
	Departures.on_left(_w.minds, npc_id)
	if mind.actions.any(func(a: NpcAction) -> bool: return a != null and a.id == Departures.TEACHING_ACTION):
		Departures.close_school(_w.minds)
	_w.lending.on_death(npc_id)
	_report(npc_id, Departures.VERB_LEFT, StringName(where), Departures.LEFT_WEIGHT, &"", _people("paese", mind, &""))
	_w.agent_left.emit(npc_id, where)
	return true


func describe() -> String:
	_load_ink()
	var text := "%d scritte · %s" % [library.size(), (_w.scenes as SceneBook).describe()]
	if not (_w.departures as Departures).gone.is_empty():
		text += " · partiti: " + (_w.departures as Departures).describe()
	if not left_over.is_empty():
		var kinds: PackedStringArray = []
		for q in left_over:
			kinds.append("%s %s%s" % [q.get("kind", ""), q.get("key", ""), " (non riuscita)" if q.get("failed", false) else ""])
		text += " · in sospeso: " + ", ".join(kinds)
	return text
