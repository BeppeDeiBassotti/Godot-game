class_name Alarm
extends RefCounted
## Un'emergenza in paese (scheda 26): uno sparo, uno ferito, uno ammazzato. Non è "quello
## che il paese sa": è il fatto, più **quello che ne sa ognuno** (`notes`: una AlarmNote
## per abitante). Chi ha visto sa chi è stato, chi ha solo sentito no, chi l'ha saputo da
## un grido sa quello che gli hanno gridato. Le decisioni le prende ognuno dalla sua nota
## (AlarmRules); il giro lo fa AlarmBook.

const KIND_SHOT := &"sparo"
const KIND_WOUND := &"ferito"
const KIND_DEATH := &"morto"
## Una bestia con un nome e un padrone ammazzata (WorldState.animals): `victim` è il
## padrone, `animal` la bestia.
const KIND_ANIMAL := &"bestia"
## Dal meno al più grave: un'emergenza che peggiora sale, non scende.
const RANK := {&"sparo": 0, &"bestia": 1, &"ferito": 2, &"morto": 3}

var id: int = 0
var kind: StringName = KIND_SHOT
## La verità (la sa solo chi ha visto): chi è stato, a chi, con cosa (ArmedRules.Threat).
var culprit: StringName = &""
var victim: StringName = &""
## La bestia ammazzata (KIND_ANIMAL), o &"".
var animal: StringName = &""
## La bestia è solo ferita (finché nessun colpo la ammazza).
var animal_hurt_only := false
var threat: int = ArmedRules.Threat.NONE
var pos := Vector3.ZERO
var place: StringName = &""
var hour: float = 0.0
## Chi l'ha detto all'autorità (&"" = non lo sa ancora), e quando.
var warned_by: StringName = &""
var warned_hour: float = -1.0
## L'ultima volta che qualcuno ha preso o cambiato parte (per il ripensamento).
var last_change: float = 0.0
## Chi sta chiedendo conto a chi ha trovato sul posto: uno alla volta (gli altri guardano).
var asker: StringName = &""
## npc_id -> AlarmNote
var notes: Dictionary = {}


func is_warned() -> bool:
	return warned_by != &""


func note_of(npc_id: StringName) -> AlarmNote:
	return notes.get(npc_id)


## Una cosa da poco per il paese: uno picchiato a mani nude, ancora vivo (niente armi).
func is_minor() -> bool:
	if kind == KIND_ANIMAL:
		return animal_hurt_only or threat != ArmedRules.Threat.GUN  # una bestia ferita, o ammazzata non a fucilate: si denuncia, non si scappa
	return kind == KIND_WOUND and threat == ArmedRules.Threat.NONE


## Peggiora (mai il contrario): uno sparo che diventa un ferito, un ferito che muore. La
## vittima resta quella del fatto più grave (un cane ammazzato dopo un morto non la cambia).
func worsen(new_kind: StringName, new_victim: StringName, new_threat: int) -> void:
	var graver := int(RANK.get(new_kind, 0)) >= int(RANK.get(kind, 0))
	if graver:
		kind = new_kind
	if new_victim != &"" and (graver or victim == &""):
		victim = new_victim
	threat = maxi(threat, new_threat)


func to_dict() -> Dictionary:
	var ns := {}
	for npc_id: StringName in notes:
		ns[String(npc_id)] = (notes[npc_id] as AlarmNote).to_dict()
	return {
		"id": id, "kind": String(kind), "culprit": String(culprit), "victim": String(victim), "animal": String(animal), "animal_hurt_only": animal_hurt_only, "threat": threat,
		"pos": [pos.x, pos.y, pos.z], "place": String(place), "hour": hour, "warned_by": String(warned_by),
		"warned_hour": warned_hour, "last_change": last_change, "asker": String(asker), "notes": ns,
	}


static func from_dict(d: Dictionary) -> Alarm:
	var a := Alarm.new()
	a.id = int(d.get("id", 0))
	a.kind = StringName(d.get("kind", "sparo"))
	a.culprit = StringName(d.get("culprit", ""))
	a.victim = StringName(d.get("victim", ""))
	a.animal = StringName(d.get("animal", ""))
	a.animal_hurt_only = bool(d.get("animal_hurt_only", false))
	a.threat = int(d.get("threat", 0))
	var p: Array = d.get("pos", [0.0, 0.0, 0.0])
	a.pos = Vector3(float(p[0]), float(p[1]), float(p[2]))
	a.place = StringName(d.get("place", ""))
	a.hour = float(d.get("hour", 0.0))
	a.warned_by = StringName(d.get("warned_by", ""))
	a.warned_hour = float(d.get("warned_hour", -1.0))
	a.last_change = float(d.get("last_change", 0.0))
	a.asker = StringName(d.get("asker", ""))
	var ns: Dictionary = d.get("notes", {})
	for npc_id: String in ns:
		a.notes[StringName(npc_id)] = AlarmNote.from_dict(ns[npc_id])
	return a
