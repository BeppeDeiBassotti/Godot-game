class_name IntentionBook
extends RefCounted
## Le intenzioni sociali che un NPC ha in testa adesso (NpcMind.intentions): poche, al
## massimo una per persona. Solo stato salvabile; le regole sono in SocialIntentions.

var held: Array[Intention] = []
## "tipo|persona" -> primo giorno in cui può tornargli in mente (l'ha appena fatto, o
## ha lasciato perdere).
var resting: Dictionary = {}
## Promesse del giocatore: oggetto (StringName) -> ultimo giorno buono per portarlo.
var promises: Dictionary = {}
## Oggetto (StringName) -> giorno in cui l'ha chiesto al giocatore (non lo richiede lo stesso giorno).
var asked: Dictionary = {}
## Ore di gioco totali prima delle quali non va di nuovo incontro al giocatore.
var next_approach := 0.0


## L'intenzione verso `toward`, o null.
func toward(person: StringName) -> Intention:
	for i in held:
		if i.toward == person:
			return i
	return null


## Le intenzioni di un certo tipo, dalla più forte.
func of_kind(kind: StringName) -> Array[Intention]:
	return held.filter(func(i: Intention) -> bool: return i.kind == kind)


func is_resting(kind: StringName, person: StringName, day: int) -> bool:
	return day < int(resting.get(_key(kind, person), 0))


func rest(kind: StringName, person: StringName, until_day: int) -> void:
	resting[_key(kind, person)] = until_day


func to_dict() -> Dictionary:
	return {"held": held.map(func(i: Intention) -> Dictionary: return i.to_dict()), "resting": resting.duplicate(),
		"promises": promises.duplicate(), "asked": asked.duplicate(), "next_approach": next_approach}


func load_dict(d: Dictionary) -> void:
	held.clear()
	for row: Dictionary in d.get("held", []):
		held.append(Intention.from_dict(row))
	resting = (d.get("resting", {}) as Dictionary).duplicate()
	next_approach = float(d.get("next_approach", 0.0))
	promises.clear()
	asked.clear()
	for item: Variant in d.get("promises", {}):
		promises[StringName(item)] = int(d["promises"][item])
	for item: Variant in d.get("asked", {}):
		asked[StringName(item)] = int(d["asked"][item])


static func _key(kind: StringName, person: StringName) -> String:
	return "%s|%s" % [kind, person]
