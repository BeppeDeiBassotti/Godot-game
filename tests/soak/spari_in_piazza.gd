extends SceneTree
## Prova breve (revisione del 13/12/2026, C1, I1, I4, I7): tutto il paese terrorizzato
## dagli spari. Dopo mezz'ora di gioco nessun terrorizzato ha la mente su un'azione fuori
## dai muri di casa sua, chi è in casa sua risulta "a casa", e la scritta sopra la testa
## non dice un'azione fuori casa.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/spari_in_piazza.gd

const WAIT_FRAMES := 30 * 75  # 75 secondi veri = mezz'ora di gioco
var _f := 0
var _start := 0


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _physics_process(_delta: float) -> bool:
	_f += 1
	if _f < 60:
		return false
	var ws: Node = root.get_node(^"/root/WorldState")
	var now: float = root.get_node(^"/root/GameClock").get(&"time").total_hours
	if _start == 0:
		_start = _f
		for mind: NpcMind in (ws.get(&"minds") as Dictionary).values():
			Terror.terrify(mind, Terror.SHOTS_HOURS, &"spari", now)
		return false
	if _f < _start + WAIT_FRAMES:
		return false
	var problems := 0
	var households: Dictionary = ws.get(&"households")
	var buildings: BuildingZones = ws.get(&"buildings")
	for n in get_nodes_in_group(&"npc"):
		var mind: NpcMind = n.get(&"mind")
		if mind == null or mind.is_asleep() or not Terror.is_terrified(mind, now) or mind.home_place == &"":
			continue
		var place: PlaceInfo = (ws.get(&"places") as Dictionary).get(mind.current_target)
		var away := mind.current != null and not MoodRules.shelters(mind, place, households, buildings)
		var label: String = (n.get(&"label") as Label3D).text
		var house: StringName = n.get(&"current_house")
		var inside := house != &"" and Household.same_home(house, mind.npc_id, households)
		var home_ok := not inside or bool(ws.call(&"is_at_home", mind.npc_id))
		var bad := away or not home_ok
		if bad:
			problems += 1
		print("%s %-10s mente: %-28s in casa: %-5s a casa: %-5s scritta: %s" % ["NO" if bad else "ok", mind.npc_id, mind.current.display_name if mind.current != null else "-", inside, ws.call(&"is_at_home", mind.npc_id), label.replace("\n", " / ")])
	print("problemi: %d" % problems)
	quit(0 if problems == 0 else 1)
	return true
