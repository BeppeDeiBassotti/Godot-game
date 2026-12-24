extends SceneTree
## Ferite in scena (sim/combat/wounds.gd): sulla scena vera, breve (pochi secondi di gioco).
##  0. Il giocatore colpito alle gambe vicino a un abitante: qualcuno viene a soccorrerlo
##     e lo rimette in piedi; le bende fermano il sangue.
##  1. Uno sparo alla gamba destra di Ernesto: zoppica sulla destra.
##  2. Uno alla sinistra: non si regge, striscia, ha bisogno d'aiuto.
##  3. Il giocatore lo aiuta (E): si rialza zoppicando.
##  4. Uno sparo alla testa: prima l'attimo della morte (niente fantoccio), poi il fantoccio.
##  5. Modalità Survival: uno sparo al braccio destro fa cadere la pistola e lascia una mano
##     sola; uno alla testa uccide sul colpo e apre il menu di chi è morto, senza risveglio.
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
	if _f > 30 * 90:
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


## Mette un oggetto nell'inventario del giocatore e prova a impugnarlo.
func _give_and_hold(id: StringName) -> void:
	var agent: AgentState = _player.get(&"agent")
	var item: ItemInstance = root.get_node("WorldState").get(&"items").call(&"create", ItemDefinition.find(id))
	Inventory.transfer(item, null, agent.inventory, AgentState.PLAYER_ID, 0.0)
	_player.call(&"equip", item)


## Uno sparo di pistola al giocatore (stesse misure di _shoot).
func _shoot_player(k: float, side: float) -> void:
	var b := _player.global_basis
	var point := _player.global_position + Vector3.UP * float(_player.get(&"stand_height")) * k + b.x * side
	_player.call(&"take_hit", 34.0, point, b.z, &"pistola", &"")


## Ferisce le gambe del giocatore accanto a un abitante sveglio che non ce l'ha con lui.
func _wound_the_player() -> void:
	var ws := root.get_node("WorldState")
	for n in get_nodes_in_group(&"npc"):
		var mind: NpcMind = ws.minds.get(n.get(&"character_id"))
		if mind != null and not mind.is_asleep() and not mind.is_knocked_out() and not Childhood.is_child(mind) \
				and mind.hostility_toward(AgentState.PLAYER_ID) == Hostility.Level.NONE:
			_player.global_position = (n as Node3D).global_position + Vector3(2.0, 0.0, 0.0)
			print("  (vicino a %s)" % mind.npc_id)
			break
	var cond: AgentCondition = (_player.get(&"agent") as AgentState).condition
	cond.wounds.hit(Wounds.LEG_L, 45.0, &"sparo", &"")
	cond.wounds.hit(Wounds.LEG_R, 45.0, &"sparo", &"")
	cond.wounds.bandage()  # qui conta il soccorso, non il sangue


func _run_step() -> bool:
	var w: Wounds = _npc.call(&"wounds")
	var model: Node = _npc.get(&"model")
	match _step:
		1:
			_wound_the_player()  # prima di ogni sparo: nessuno ha ancora paura di lui
			_wait = 30
		2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25:
			var pw: Wounds = _player.call(&"wounds")
			if pw.can_stand():
				_check(true, "il giocatore a terra: qualcuno lo soccorre e si rialza (%s)" % pw.describe())
				_step = 25
			elif _step == 25:
				_check(false, "il giocatore a terra: nessuno lo soccorre in 24 secondi")
			_wait = 30
		26:
			var cond: AgentCondition = (_player.get(&"agent") as AgentState).condition
			cond.wounds = Wounds.new()
			cond.wounds.hit(Wounds.ARM_L, 20.0, &"lama", AgentState.PLAYER_ID)
			_check(bool(FirstAid.apply(cond, FirstAid.BANDAGES)[0]) and not cond.wounds.is_bleeding(), "le bende fermano il sangue")
			cond.wounds = Wounds.new()
			_player.global_position = _npc.global_position + Vector3(2.0, 0.0, 0.0)
			_shoot(0.3, 0.06)
			_wait = 20
		27:
			_check(w.limps() and w.bad_leg() == Wounds.LEG_R, "gamba destra: zoppica (%s)" % w.describe())
			_check(model.get(&"gait") == &"zoppica_dx", "e il corpo zoppica sulla destra (%s)" % model.get(&"gait"))
			_shoot(0.3, -0.06)
			_wait = 20
		28:
			_check(not w.can_stand() and _npc.call(&"needs_rescue"), "tutte e due: non si regge e ha bisogno d'aiuto")
			_check(model.get(&"gait") == &"striscia", "striscia (%s)" % model.get(&"gait"))
			_check(String(_npc.call(&"interaction_hint")).begins_with("E: aiuta"), "il suggerimento dice di aiutarlo")
			_player.global_position = _npc.global_position + Vector3(1.0, 0.0, 0.0)
			_check(_player.call(&"rescue", _npc), "il giocatore comincia a soccorrerlo")
			_wait = int(30 * (CombatRules.RESCUE_SECONDS + 0.5))
		29:
			_check(w.can_stand() and w.limps(), "soccorso: si rialza zoppicando (%s)" % w.describe())
			_shoot(0.92, 0.0)
			_wait = 3
		30:
			_check(_npc.call(&"is_dead"), "sparo alla testa: morto")
			_check(_npc.get(&"ragdoll") == null, "prima l'attimo della morte, non subito il fantoccio")
			_wait = 30
		31:
			_check(_npc.get(&"ragdoll") != null, "poi cade come un fantoccio")
			root.get_node("WorldState").set(&"survival", true)  # senza scriverlo nelle impostazioni
			(_player.get(&"agent") as AgentState).condition.revive(100.0)
			_give_and_hold(&"pistola")
			_wait = 5
		32:
			var agent: AgentState = _player.get(&"agent")
			_check(agent.condition.harsh and agent.equipped_in(AgentState.SLOT_MAIN) != null, "Survival: il giocatore ha la pistola in mano")
			_shoot_player(0.65, 0.2)
			_wait = 5
		33:
			var agent: AgentState = _player.get(&"agent")
			_check(agent.equipped_in(AgentState.SLOT_MAIN) == null, "colpito al braccio destro: la pistola cade")
			_give_and_hold(&"ak47")
			_check(agent.equipped_in(AgentState.SLOT_MAIN) == null, "con un braccio solo il fucile non si tiene")
			_give_and_hold(&"coltello")
			_check(agent.equipped_in(AgentState.SLOT_MAIN) != null, "un coltello sì, con la sinistra")
			_wait = 5
		34:
			for mani in get_nodes_in_group(&"mani"):
				var view: Node3D = mani.call(&"view")
				_check(view != null and view.position.x < 0.0, "e si vede a sinistra")
			_shoot_player(0.92, 0.0)
			_wait = 30 * 7
		35:
			var cond: AgentCondition = (_player.get(&"agent") as AgentState).condition
			_check(cond.is_dead(), "sparo in testa: morto sul colpo")
			var menu := _player.get_node_or_null(^"MenuPausa") as CanvasLayer  # senza il tipo: gli autoload non ci sono ancora
			_check(menu != null and menu.visible and paused, "niente risveglio: c'è il menu di chi è morto")
			if _problems.is_empty():
				print("=== Ferite in scena: tutto bene ===")
				quit(0)
			else:
				print("=== Ferite in scena: %d problemi ===" % _problems.size())
				quit(1)
			return true
	return false
