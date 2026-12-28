class_name SceneRun
extends RefCounted
## Una scena scritta a mano mentre si svolge (logica pura, scheda 19): a che momento
## siamo, quali righe vede il giocatore, cosa succede quando ne sceglie una.
## Non tocca il mondo: raccoglie in `requests` le conseguenze da eseguire e in `spoken`
## le battute da mostrare. La prova di una riga (inganna, intimidisci, convinci) la
## decide chi la chiama, con Persuasion e la soglia del giorno: qui arriva solo l'esito.

var scene: TalkScene
var current: SceneBeat
## Il finale raggiunto (&"" finché la scena non è finita).
var ending: StringName = &""
## I momenti attraversati, in ordine (per il taccuino, i test e F3).
var path: Array[StringName] = []
## Il giocatore ha già scelto almeno una riga.
var answered := false
## Le richieste raccolte fin qui (SceneEffect.to_request()), nell'ordine in cui eseguirle.
var requests: Array[Dictionary] = []
## I segni messi da questa scena: valgono subito per le sue condizioni.
var flags: Array[StringName] = []
## Le battute da mostrare da quando si è scelto l'ultima volta: [{speaker, text, face}].
var spoken: Array[Dictionary] = []
## Quanti momenti di fila senza scelta si attraversano al massimo (contro i giri a vuoto).
const MAX_CHAIN := 32


static func begin(talk_scene: TalkScene) -> SceneRun:
	var r := SceneRun.new()
	r.scene = talk_scene
	r._enter(talk_scene.start)
	return r


func is_over() -> bool:
	return ending != &"" or current == null


## I valori con dentro i segni messi fin qui dalla scena.
func values_now(values: Dictionary) -> Dictionary:
	if flags.is_empty():
		return values
	var out := values.duplicate()
	var all: Array = (values.get(SceneGate.FLAG, []) as Array).duplicate()
	all.append_array(flags)
	out[SceneGate.FLAG] = all
	return out


## Le righe da mostrare adesso: [{choice, locked, hint, chance, factors}]. `locked` =
## si vede ma non si può scegliere. `chance` = -1 se non è una prova.
func options(values: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if is_over():
		return out
	var now := values_now(values)
	for c in current.choices:
		if c == null:
			continue
		var open := SceneGate.all_hold(c.gates, now)
		if not open and c.locked_hint == "":
			continue
		out.append({
			"choice": c, "locked": not open, "hint": "" if open else c.locked_hint,
			"chance": c.chance_with(now) if c.is_check() else -1.0,
			"factors": c.factors_with(now) if c.is_check() else PackedStringArray(),
		})
	return out


## Il giocatore sceglie `choice`. `passed` è l'esito della prova, se la riga ne ha una.
func choose(choice: SceneChoice, passed: bool = true) -> void:
	if is_over() or not current.choices.has(choice):
		return
	answered = true
	spoken.clear()
	_apply(choice.effects)
	_enter(choice.to_fail if choice.is_check() and not passed else choice.to)


func _enter(beat_id: StringName) -> void:
	var steps := 0
	var id := beat_id
	while steps < MAX_CHAIN:
		steps += 1
		current = scene.beat(id)
		if current == null:
			return
		path.append(current.id)
		spoken.append({"speaker": current.speaker if current.speaker != &"" else scene.npc_id, "text": current.text, "face": current.face})
		_apply(current.effects)
		if current.is_ending():
			ending = current.ending
			return
		if not current.choices.is_empty() or current.next == &"":
			return
		id = current.next
	current = null


func _apply(effects: Array[SceneEffect]) -> void:
	for e in effects:
		if e == null:
			continue
		if e.kind == SceneEffect.FLAG and not flags.has(e.key):
			flags.append(e.key)
		requests.append(e.to_request())
