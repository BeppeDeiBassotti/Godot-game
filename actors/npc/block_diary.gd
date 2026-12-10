class_name BlockDiary
extends RefCounted
## Il diario dei blocchi (scheda 24, A2): quando un abitante si incastra davvero (torna
## indietro, chiede permesso, si rimette sul percorso, rinuncia) il gioco scrive una riga
## in user://blocchi.txt: quando, chi, quale rimedio, dove, dove andava e contro cosa
## sbatteva. Serve a trovare i blocchi che il giocatore vede e la prova lunga no: chi
## gioca può mandare il file, e ogni riga diventa una prova che lo rifà.
## Su Windows il file è in %APPDATA%\Godot\app_userdata\<nome del progetto>\blocchi.txt.

const PATH := "user://blocchi.txt"
## Oltre questa grandezza il file ricomincia (tiene l'ultima metà).
const MAX_BYTES := 200000
## Lo stesso abitante nello stesso punto: una riga ogni tanti secondi reali.
const SAME_SPOT_SECONDS := 20.0
const SAME_SPOT_RADIUS := 2.0

static var _last: Dictionary = {}  # npc -> {"pos": Vector3, "at": secondi}


## Scrive il blocco di `body` (rimedio `step`) e restituisce la riga ("" se non scritta).
static func note(body: CharacterBody3D, step: StuckTracker.Step, next_point: Vector3, target_name: String, clock: String) -> String:
	var id := String(body.get(&"character_id"))
	var now := Time.get_ticks_msec() / 1000.0
	var last: Dictionary = _last.get(id, {})
	if not last.is_empty() and now - float(last["at"]) < SAME_SPOT_SECONDS \
			and (last["pos"] as Vector3).distance_to(body.global_position) < SAME_SPOT_RADIUS:
		return ""
	_last[id] = {"pos": body.global_position, "at": now}
	var line := "%s %s: %s in %s, andando a %s, prossimo punto %s%s" % [
		clock, id, StuckTracker.Step.keys()[step], body.global_position.snappedf(0.01), target_name,
		next_point.snappedf(0.01), hit_text(body, next_point)]
	_append(line)
	return line


## Contro cosa sbatte andando verso `next_point` (" · urta …"), o "".
static func hit_text(body: CharacterBody3D, next_point: Vector3) -> String:
	var wish := next_point - body.global_position
	wish.y = 0.0
	if wish.length() < 0.01:
		return ""
	var hit := KinematicCollision3D.new()
	if not body.test_move(body.global_transform, wish.normalized() * 0.2, hit, 0.001, false, 4):
		return ""
	var names: PackedStringArray = []
	for i in hit.get_collision_count():
		var other := hit.get_collider(i) as Node
		if other != null and hit.get_normal(i).y < 0.7:
			names.append(String(other.name))
	return "" if names.is_empty() else " · urta " + ", ".join(names)


static func _append(line: String) -> void:
	var old := ""
	if FileAccess.file_exists(PATH):
		old = FileAccess.get_file_as_string(PATH)
		if old.length() > MAX_BYTES:
			old = old.substr(old.length() >> 1)
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(old + line + "\n")
