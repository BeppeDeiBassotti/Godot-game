extends SceneTree
## Ferite in scena (sim/combat/wounds.gd): sulla scena vera, breve (pochi secondi di gioco).
##  1. Uno sparo alla gamba destra di Ernesto: zoppica sulla destra.
##  2. Uno alla sinistra: non si regge, striscia, ha bisogno d'aiuto.
##  3. Il giocatore lo aiuta (E): si rialza zoppicando.
##  4. Uno sparo alla testa: prima l'attimo della morte (niente fantoccio), poi il fantoccio.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/ferite_in_scena.gd

const VICTIM := &"ernesto"

var _f := 0
var _step := 0
var _wait := 0
var _player: CharacterBody3D
var _npc: CharacterBody3D
var _problems: Array[String] = []


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	_f += 1
	if _f < 30:
		return false
	if _f > 30 * 60:
		print("  NO  la prova non finisce (passo %d)" % _step)
		quit(1)
		return true
	if _player == null:
		_setup()
		return false
	if _wait > 0:
		_wait -= 1
		return false
	_step += 1
	return _run_step()


func _setup() -> void:
	_player = get_first_node_in_group(&"player") as CharacterBody3D
	for n in get_nodes_in_group(&"npc"):
		if n.get(&"character_id") == VICTIM:
			_npc = n as CharacterBody3D
	_player.global_position = _npc.global_position + Vector3(2.0, 0.0, 0.0)
	print("=== Ferite in scena ===")


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok " if ok else "NO ", what])
	if not ok:
		_problems.append(what)


## Spara a `_npc` con la pistola nel punto all'altezza `k` (frazione) e `side` metri a destra.
func _shoot(k: float, side: float) -> void:
	var b := _npc.global_basis
	var point := _npc.global_position + Vector3.UP * float(_npc.get(&"stand_height")) * k + b.x * side
	_npc.call(&"take_hit", 34.0, point, -b.z.rotated(Vector3.UP, PI), &"pistola", AgentState.PLAYER_ID)


func _run_step() -> bool:
	var w: Wounds = _npc.call(&"wounds")
	var model: Node = _npc.get(&"model")
	match _step:
		1:
			_shoot(0.3, 0.06)
			_wait = 20
		2:
			_check(w.limps() and w.bad_leg() == Wounds.LEG_R, "gamba destra: zoppica (%s)" % w.describe())
			_check(model.get(&"gait") == &"zoppica_dx", "e il corpo zoppica sulla destra (%s)" % model.get(&"gait"))
			_shoot(0.3, -0.06)
			_wait = 20
		3:
			_check(not w.can_stand() and _npc.call(&"needs_rescue"), "tutte e due: non si regge e ha bisogno d'aiuto")
			_check(model.get(&"gait") == &"striscia", "striscia (%s)" % model.get(&"gait"))
			_check(String(_npc.call(&"interaction_hint")).begins_with("E: aiuta"), "il suggerimento dice di aiutarlo")
			_player.global_position = _npc.global_position + Vector3(1.0, 0.0, 0.0)
			_check(_player.call(&"rescue", _npc), "il giocatore comincia a soccorrerlo")
			_wait = int(30 * (CombatRules.RESCUE_SECONDS + 0.5))
		4:
			_check(w.can_stand() and w.limps(), "soccorso: si rialza zoppicando (%s)" % w.describe())
			_shoot(0.92, 0.0)
			_wait = 3
		5:
			_check(_npc.call(&"is_dead"), "sparo alla testa: morto")
			_check(_npc.get(&"ragdoll") == null, "prima l'attimo della morte, non subito il fantoccio")
			_wait = 30
		6:
			_check(_npc.get(&"ragdoll") != null, "poi cade come un fantoccio")
			if _problems.is_empty():
				print("=== Ferite in scena: tutto bene ===")
				quit(0)
			else:
				print("=== Ferite in scena: %d problemi ===" % _problems.size())
				quit(1)
			return true
	return false
