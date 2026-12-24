class_name SceneBook
extends RefCounted
## Il registro delle scene scritte a mano (scheda 19): quali sono successe, com'è
## finita ognuna, i segni che hanno lasciato. Sta in WorldState e si salva (R8) con la
## sua sezione; le scene lo leggono con SceneGate.ENDING e SceneGate.FLAG.

## id scena -> {ending, day, path}
var played: Dictionary = {}
var flags: Array[StringName] = []
## Le conseguenze che arrivano più avanti (SceneEffect.LATER), in ordine di scrittura:
## [{at: ora di gioco, scene, npc, title, request}].
var pending: Array[Dictionary] = []
## Il finale di chi si alza e se ne va a metà scena (dopo aver già risposto qualcosa).
const LEFT_HALFWAY := &"andato_via"


## Segna la scena finita. `day` = il giorno della partita.
func record(run: SceneRun, day: int) -> void:
	if run == null or run.scene == null or run.ending == &"":
		return
	played[run.scene.id] = {"ending": run.ending, "day": day, "path": run.path.duplicate()}
	for f in run.flags:
		if not flags.has(f):
			flags.append(f)


## Mette in attesa la richiesta `q` (SceneEffect.LATER) nata nella scena di `npc_id`.
func postpone(q: Dictionary, npc_id: StringName, scene_id: StringName, now: float) -> void:
	pending.append({"at": due_hour(q, now), "scene": scene_id, "npc": npc_id, "request": q["later"]})


## Tra `amount` giorni, o alle 11 del prossimo giorno della settimana scritto in `text`.
static func due_hour(q: Dictionary, now: float) -> float:
	var weekday := SceneWords.WEEKDAYS.find(String(q.get("text", "")))
	if weekday < 0:
		return now + float(q.get("amount", 0.0)) * 24.0
	var midnight := floorf(now / 24.0) * 24.0
	for ahead in range(1, 8):
		var at := midnight + ahead * 24.0 + 11.0
		if GameTime.weekday_of(int(at / 24.0) + 1) == weekday:
			return at
	return now


## Toglie e restituisce le conseguenze la cui ora è arrivata.
func take_due(now: float) -> Array[Dictionary]:
	var due: Array[Dictionary] = []
	var still: Array[Dictionary] = []
	for p in pending:
		if float(p["at"]) <= now:
			due.append(p)
		else:
			still.append(p)
	pending = still
	return due


func has_played(scene_id: StringName) -> bool:
	return played.has(scene_id)


func ending_of(scene_id: StringName) -> StringName:
	return StringName(played.get(scene_id, {}).get("ending", &""))


## Una scena si vive una volta sola per partita.
func can_open(scene: TalkScene, values: Dictionary) -> bool:
	return scene != null and not has_played(scene.id) and scene.is_open(values)


## La scena che comincia adesso con `npc_id` nel modo `starts`, o null: quella pronta
## con la priorità più alta (a parità, la prima per id: niente caso).
func pick(scenes: Array[TalkScene], npc_id: StringName, starts: StringName, values: Dictionary) -> TalkScene:
	var best: TalkScene = null
	for s in scenes:
		if s == null or s.npc_id != npc_id or s.starts != starts or not can_open(s, values):
			continue
		if best == null or s.priority > best.priority or (s.priority == best.priority and String(s.id) < String(best.id)):
			best = s
	return best


## Quello che SceneGate legge da qui: i segni e i finali ("scena:finale").
func add_to(values: Dictionary) -> void:
	values[SceneGate.FLAG] = flags.duplicate()
	var ends: Array[StringName] = []
	for id: StringName in played:
		ends.append(StringName("%s:%s" % [id, played[id]["ending"]]))
	values[SceneGate.ENDING] = ends


## Una riga per F3: quante scene sono successe e come sono finite le ultime.
func describe() -> String:
	if played.is_empty():
		return "nessuna vissuta"
	var ids: Array = played.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return int(played[a]["day"]) > int(played[b]["day"]) if int(played[a]["day"]) != int(played[b]["day"]) else String(a) < String(b))
	var parts: PackedStringArray = []
	for id: StringName in ids.slice(0, 3):
		parts.append("%s → %s (giorno %d)" % [id, played[id]["ending"], int(played[id]["day"])])
	return "%d vissute, %d segni, %d conseguenze in arrivo · %s" % [played.size(), flags.size(), pending.size(), ", ".join(parts)]


func to_dict() -> Dictionary:
	var p := {}
	for id: StringName in played:
		var e: Dictionary = played[id]
		var steps: Array[String] = []
		for step: Variant in e.get("path", []):
			steps.append(String(step))
		p[String(id)] = {"ending": String(e["ending"]), "day": int(e["day"]), "path": steps}
	var f: Array[String] = []
	for flag in flags:
		f.append(String(flag))
	var later: Array[Dictionary] = []
	for w in pending:
		later.append({"at": w["at"], "scene": String(w["scene"]), "npc": String(w["npc"]), "request": SaveCodec.plain(w["request"])})
	return {"played": p, "flags": f, "pending": later}


func load_dict(d: Dictionary) -> void:
	played.clear()
	flags.clear()
	pending.clear()
	for w: Dictionary in d.get("pending", []):
		pending.append({"at": float(w.get("at", 0.0)), "scene": StringName(w.get("scene", "")), "npc": StringName(w.get("npc", "")),
			"request": SceneEffect.request_from(w.get("request", {}))})
	var p: Dictionary = d.get("played", {})
	for id: Variant in p:
		var e: Dictionary = p[id]
		var steps: Array[StringName] = []
		for step: Variant in e.get("path", []):
			steps.append(StringName(step))
		played[StringName(id)] = {"ending": StringName(e.get("ending", "")), "day": int(e.get("day", 0)), "path": steps}
	for flag: Variant in d.get("flags", []):
		flags.append(StringName(flag))
