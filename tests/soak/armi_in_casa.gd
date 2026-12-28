extends SceneTree
## Le armi tenute in casa (sim/combat/home_guns.gd), sulla scena vera, meno di un minuto:
##  1. L'arma di ognuno dei tre è davvero nel suo mobile.
##  2. Il giocatore ferisce l'Ines: Ernesto corre a prendere la doppietta, avverte, e chi
##     resta lì davanti si prende il colpo. L'appuntato non se la prende con Ernesto.
##  3. Passato il pericolo la rimette nel baule.
##  4. Se nel baule non c'è più, lo dice e non resta incantato.
##  5. Anche Tóni e Don Livio arrivano al mobile dove tengono la loro.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/armi_in_casa.gd

const FPS := 30

var _f := 0
var _step := 0
var _since := 0
var _ws: Node
var _player: CharacterBody3D
var _npc: CharacterBody3D
var _mind: NpcMind
var _box: Object
var _took := false
var _warned := false
var _shot := false
var _problems := 0


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	_f += 1
	if _f < FPS:
		return false
	if _player == null:
		_setup()
		return false
	_since += 1
	match _step:
		0:
			_hurt_ines()
			_next()
		1:
			_stand_in_front()
			if _shot or _since > FPS * 100:
				_check(_took, "Ernesto prende la doppietta dal baule")
				_check(_warned, "avverte prima di sparare")
				_check(_shot, "chi resta lì si prende il colpo")
				_check(not _is_wanted(), "l'appuntato non cerca Ernesto per questo")
				_player.global_position = Vector3(150.0, 30.0, 150.0)
				_ws.get(&"alarms").get(&"alarms").clear()
				HomeGuns.calm(_mind)
				_next()
		2:
			_player.velocity = Vector3.ZERO
			if HomeGuns.carried(_mind.agent, &"ernesto") == null or _since > FPS * 60:
				_check(HomeGuns.find_in(_box.get(&"inventory"), &"ernesto") != null, "passato il pericolo la rimette nel baule")
				var inv: Inventory = _box.get(&"inventory")
				var gun := HomeGuns.find_in(inv, &"ernesto")
				if gun != null:
					Inventory.transfer(gun, inv, null, AgentState.PLAYER_ID, 0.0)
				HomeGuns.raise(_mind, HomeGuns.Motive.VIOLENCE, _now())
				_next()
		3:
			if HomeGuns.is_missing(_mind, _now()) or _since > FPS * 60:
				_check(HomeGuns.is_missing(_mind, _now()), "se gliel'hanno presa se ne accorge")
				_next()
		4:
			# Tóni per uno zombie, Don Livio perché l'hanno visto: arrivano ai loro mobili?
			var armed := 0
			for id: StringName in [&"toni", &"don_livio"]:
				var m: NpcMind = _ws.get(&"minds")[id]
				HomeGuns.raise(m, HomeGuns.Motive.ZOMBIE if id == &"toni" else HomeGuns.Motive.SECRET, _now())
				if HomeGuns.carried(m.agent, id) != null:
					armed += 1
			if armed == 2 or _since > FPS * 90:
				_check(armed == 2, "anche Tóni e Don Livio arrivano alla loro arma (%.0f secondi)" % (float(_since) / FPS))
				print("problemi: %d" % _problems)
				quit(1 if _problems > 0 else 0)
				return true
	return false


func _next() -> void:
	_step += 1
	_since = 0


func _now() -> float:
	return root.get_node("GameClock").get(&"time").total_hours


func _setup() -> void:
	_ws = root.get_node("WorldState")
	_player = get_first_node_in_group(&"player") as CharacterBody3D
	for n in get_nodes_in_group(&"npc"):
		if n.get(&"character_id") == &"ernesto":
			_npc = n as CharacterBody3D
	_mind = _ws.get(&"minds")[&"ernesto"]
	print("=== Armi in casa ===")
	for id: StringName in HomeGuns.GUNS:
		var box: Object = _ws.get(&"home_guns").call(&"keeping_place", id)
		_check(box != null and HomeGuns.find_in(box.get(&"inventory"), id) != null, "%s: %s in %s" % [id, HomeGuns.info(id)["item"], HomeGuns.info(id)["kept"]])
	_box = _ws.get(&"home_guns").call(&"keeping_place", &"ernesto")
	_ws.connect(&"noise_made", func(_pos: Vector3, _r: float, kind: StringName) -> void:
		if kind == &"sparo" and HomeGuns.carried(_mind.agent, &"ernesto") != null:
			_shot = true)


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok " if ok else "NO ", what])
	if not ok:
		_problems += 1


## Una coltellata all'Ines, che Ernesto viene a sapere.
func _hurt_ines() -> void:
	var alarms: AlarmBook = _ws.get(&"alarms")
	var alarm := alarms.open(Alarm.KIND_WOUND, AgentState.PLAYER_ID, &"ines", ArmedRules.Threat.BLADE, _npc.global_position, &"piazzetta", _now())
	alarms.sense(alarm, _mind, true, 5.0, _now(), _ws.get(&"rng"))


## Il giocatore resta fermo davanti a Ernesto appena ha l'arma in mano.
func _stand_in_front() -> void:
	var gun := HomeGuns.carried(_mind.agent, &"ernesto")
	if gun == null:
		_player.global_position = Vector3(150.0, 30.0, 150.0)
		_player.velocity = Vector3.ZERO
		return
	if not _took:
		_took = true
		print("  (presa dopo %.0f secondi)" % (float(_since) / FPS))
	var guard: Vector3 = _ws.get(&"home_guns").call(&"guard_point", _mind)
	if _npc.global_position.distance_to(guard) < 2.5 and _player.global_position.distance_to(guard) > 20.0:
		var out := guard - (_ws.get(&"places")[_mind.home_place] as PlaceInfo).position
		out.y = 0.0
		_player.global_position = guard + out.normalized() * 6.0 + Vector3.UP * 0.5
		print("  (davanti alla porta dopo %.0f secondi)" % (float(_since) / FPS))
		_mind.awareness_of(AgentState.PLAYER_ID).alert(1.0)
	if _npc.get(&"home_gun").get(&"_warned_for") > 0.5 and not _shot:
		_warned = true


func _is_wanted() -> bool:
	for m: Memory in (_ws.get(&"minds")[&"cuccurullo"] as NpcMind).memory.about(&"ernesto"):
		if m.subject == &"ernesto" and m.verb in LawForce.VIOLENT:
			return true
	return false
