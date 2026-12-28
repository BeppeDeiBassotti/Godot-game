class_name Zombie
extends Character
## Uno zombie della zona lontana (release 0.3). Un corpo semplice, come gli animali:
## niente mente (NpcMind), niente WorldState.minds, niente ricordi né voci. Vaga
## attorno al centro della zona, ti insegue quando ti vede o ti sente sparare, prepara
## il morso (si vede arrivare) e ti colpisce con Character.strike(), la stessa porta di
## tutti i colpi. I numeri sono in data/zombie/zombie.tres (ZombieData); quanto incassa
## per tipo d'arma lo dice CombatRules.resist_factor() (molto duri contro le armi da
## fuoco). A salute zero con un'arma che uccide muore subito; il corpo sparisce dopo un
## po' e la zona (world/zona_zombie.gd) ne fa arrivare un altro.
## Uno "scorridore" (`raider`, mandato dal regista con l'evento zombie_in_paese) scende
## invece in paese seguendo la navmesh, ci gira, insegue chi vede (anche gli abitanti,
## che scappano: ZombieScare) e all'alba torna nel bosco e sparisce. Morde solo il
## giocatore: la morte degli abitanti è per sempre e non la decide un evento a caso.

signal died(zombie: Zombie)

## Oltre questa distanza dal giocatore non pensa (risparmia: la zona è lontana).
const THINK_DISTANCE := 140.0
## Lascia perdere chi gli scappa oltre la vista per tanto.
const GIVE_UP_SECONDS := 6.0
## Dopo averti steso ti lascia stare per un po' (il tempo di rialzarti e scappare).
const SPARE_SECONDS := 20.0
const REACH_MARGIN := 0.3

@export var data: ZombieData
## Centro e raggio della zona in cui vaga (li imposta ZombieZone).
var home := Vector3.ZERO
var roam_radius := 25.0
## Una mappa di navigazione tutta sua (l'arena con gli ostacoli): chi insegue la segue. Vuota
## = nel bosco va dritto addosso.
var nav_map := RID()

var _rng := RandomNumberGenerator.new()
var _wander_to := Vector3.ZERO
var _wander_left := 0.0
var _windup := -1.0
var _groan_left := 3.0
var _chasing_left := 0.0
var _spare_left := 0.0
var _corpse_left := -1.0
var _player: Character

## Scorridore: dove va (la piazzetta), da dove viene e quando torna indietro (ore di gioco).
var raider := false
var raid_target := Vector3.ZERO
var zone_home := Vector3.ZERO
var leave_at := 0.0
## Sotto questa distanza dalla zona (o lontano da tutti) uno scorridore che torna sparisce.
const RAID_GONE_NEAR_ZONE := 15.0
const RAID_GONE_FAR := 70.0
## Raggio in cui gira attorno alla meta, ogni quanto ricalcola il percorso e quanto
## vicino arriva a un abitante (non lo morde: lo fa solo scappare).
const RAID_ROAM := 10.0
const RAID_REPATH := 2.5
const RAID_NPC_STOP := 1.6
## Con una mappa sua: ogni quanto rifà la strada e quanto da vicino passa le svolte.
const CHASE_REPATH := 0.4
const CHASE_CORNER := 0.35
var _path: PackedVector3Array = []
var _repath_in := 0.0
var _stuck_check := 0.0
var _stuck_from := Vector3.ZERO
var _sidestep_left := 0.0
var _sidestep := Vector3.ZERO


func _ready() -> void:
	if data == null:
		data = ZombieData.load_default()
	if character_id == &"":
		character_id = data.id
	agent = AgentState.create(character_id)  # suo e basta: non è registrato in WorldState
	ragdoll_on_death = true  # da morto cade come un fantoccio (Ragdoll)
	agent.condition.health = data.health
	resistance = data
	dies_at_once = true
	tireless = true
	blood_fx = &"sangue_zombie"
	walk_speed = data.walk_speed
	sprint_speed = data.run_speed
	_rng.seed = hash(character_id)
	super._ready()
	add_to_group(&"zombie")
	if model != null:
		# pelle verdognola, vestiti sbiaditi e sporchi, curvo in avanti
		var skin := Color(0.45, 0.56, 0.38).lerp(Color(0.55, 0.55, 0.45), _rng.randf())
		var shirt: Color = [Color(0.58, 0.52, 0.4), Color(0.52, 0.27, 0.22), Color(0.36, 0.42, 0.45)][_rng.randi() % 3]
		model.apply_appearance(skin, shirt, Color(0.32, 0.29, 0.25), Color(0.14, 0.12, 0.1), Color(0.12, 0.1, 0.09))
		model.rotation_degrees.x = -12.0
	var world := get_node_or_null(^"/root/WorldState")
	if world != null:
		world.noise_made.connect(_on_noise)
	got_hit.connect(_on_got_hit)


func _physics_process(delta: float) -> void:
	_think(delta)
	super._physics_process(delta)


func _think(delta: float) -> void:
	move_input = Vector3.ZERO
	wants_sprint = false
	if is_dead():
		if _corpse_left < 0.0:
			_corpse_left = data.corpse_seconds
			play_sound(&"zombie_morte")
		_corpse_left -= delta
		if _corpse_left <= 0.0:
			died.emit(self)
			queue_free()
		return
	if is_knocked_out():
		return
	if raider:
		_raid(delta)
		return
	var player := _find_player()
	if player == null:
		return
	var to := player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	if dist > THINK_DISTANCE:
		return
	_groan_left -= delta
	if _groan_left <= 0.0:
		_groan_left = _rng.randf_range(4.0, 9.0)
		play_sound(&"zombie_verso")
	_spare_left -= delta
	if player.is_knocked_out():
		_spare_left = SPARE_SECONDS
		_windup = -1.0
	if dist <= data.sight and _spare_left <= 0.0:
		_chasing_left = GIVE_UP_SECONDS
	else:
		_chasing_left -= delta
	if _chasing_left > 0.0 and _spare_left <= 0.0:
		_fight(delta, player, dist)
	else:
		_windup = -1.0
		_wander(delta)


func _fight(delta: float, player: Character, dist: float) -> void:
	var weapon := data.attack()
	var walled := nav_map.is_valid() and _windup < 0.0 and not _reaches(player)
	if not walled:
		_face(player.global_position, delta)
	if _windup >= 0.0:
		_windup -= delta
		if _windup < 0.0:
			var origin := global_position + Vector3(0.0, 1.35, 0.0)
			var aim := player.global_position + Vector3(0.0, player.stand_height * 0.7, 0.0)
			if strike(origin, aim - origin, weapon, player) != null:
				play_sound(&"zombie_morso")
		return
	var bite_reach := (weapon.reach if weapon != null else CombatRules.PUNCH_REACH) - REACH_MARGIN
	if nav_map.is_valid() and (walled or dist > bite_reach):
		_walk_to(player.global_position, delta, dist > 2.5)
		return
	if dist > bite_reach:
		move_input = (player.global_position - global_position).normalized()
		move_input.y = 0.0
		wants_sprint = dist > 2.5
		return
	if can_punch():
		_windup = weapon.windup if weapon != null else CombatRules.PUNCH_WINDUP
		if model != null:
			model.play_action(&"pugno")


## Tra la sua testa e il giocatore non c'è niente di solido: di qua da un muro non morde.
func _reaches(player: Character) -> bool:
	var from := global_position + Vector3(0.0, 1.35, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from, player.global_position + Vector3(0.0, player.stand_height * 0.7, 0.0), 1)
	q.exclude = [get_rid(), player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or not hit["collider"] is StaticBody3D


## Lo scorridore: chi vede lo insegue (il giocatore lo morde, gli abitanti no),
## altrimenti cammina verso la meta seguendo la navmesh e ci gira attorno; all'alba
## torna verso il bosco e sparisce.
func _raid(delta: float) -> void:
	var now: float = GameClock.time.total_hours
	var leaving := now >= leave_at
	var player := _find_player()
	_groan_left -= delta
	if _groan_left <= 0.0:
		_groan_left = _rng.randf_range(4.0, 9.0)
		play_sound(&"zombie_verso")
	if leaving:
		var far := player == null or player.global_position.distance_to(global_position) > RAID_GONE_FAR
		if far or global_position.distance_to(zone_home) < RAID_GONE_NEAR_ZONE:
			queue_free()
			return
	_spare_left -= delta
	if player != null and player.is_knocked_out():
		_spare_left = SPARE_SECONDS
		_windup = -1.0
	if player != null and not leaving:
		var dist := Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length()
		if dist <= data.sight and _spare_left <= 0.0:
			_chasing_left = GIVE_UP_SECONDS
		else:
			_chasing_left -= delta
		if _chasing_left > 0.0 and _spare_left <= 0.0:
			_fight(delta, player, dist)
			return
	_windup = -1.0
	var prey: Character = null if leaving else _nearest_npc()
	if prey != null:
		var d := prey.global_position.distance_to(global_position)
		_face(prey.global_position, delta)
		if d > RAID_NPC_STOP:
			_walk_to(prey.global_position, delta, true)
		return
	var goal := zone_home if leaving else raid_target
	if not leaving and global_position.distance_to(raid_target) < RAID_ROAM:
		home = raid_target
		roam_radius = RAID_ROAM
		_wander(delta)
		return
	_walk_to(goal, delta, false)


## Un abitante sveglio e in piedi entro la vista (il più vicino).
func _nearest_npc() -> Character:
	var best: Character = null
	var best_dist := data.sight
	for n: Node in get_tree().get_nodes_in_group(&"npc"):
		var c := n as Character
		if c == null or c.is_knocked_out() or c.is_indoor:
			continue
		var d := c.global_position.distance_to(global_position)
		if d < best_dist:
			best_dist = d
			best = c
	return best


## Cammina (o corre) verso `point` sulla navmesh del paese (o su `nav_map`); se non avanza fa un passo di lato.
func _walk_to(point: Vector3, delta: float, run: bool) -> void:
	_repath_in -= delta
	if _repath_in <= 0.0 or _path.is_empty():
		_repath_in = CHASE_REPATH if nav_map.is_valid() else RAID_REPATH
		_path = NavigationServer3D.map_get_path(nav_map if nav_map.is_valid() else get_world_3d().navigation_map, global_position, point, true)
	var next := point
	var corner := CHASE_CORNER if nav_map.is_valid() else 1.0
	while not _path.is_empty():
		var p := _path[0]
		if Vector2(p.x - global_position.x, p.z - global_position.z).length() > corner:
			next = p
			break
		_path.remove_at(0)
	_stuck_check -= delta
	if _stuck_check <= 0.0:
		_stuck_check = 2.0
		if global_position.distance_to(_stuck_from) < 0.4:
			var a := _rng.randf() * TAU
			_sidestep = Vector3(cos(a), 0.0, sin(a))
			_sidestep_left = 1.2
			_path.clear()
		_stuck_from = global_position
	var dir := next - global_position
	dir.y = 0.0
	if _sidestep_left > 0.0:
		_sidestep_left -= delta
		dir = _sidestep
	if dir.length() > 0.05:
		move_input = dir.normalized() * (1.0 if run else 0.7)
		wants_sprint = run
		_face(global_position + dir, delta)


func _wander(delta: float) -> void:
	_wander_left -= delta
	if _wander_left <= 0.0 or global_position.distance_to(_wander_to) < 1.0:
		_wander_left = _rng.randf_range(4.0, 10.0)
		var a := _rng.randf() * TAU
		_wander_to = home + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.0, roam_radius)
		if _rng.randf() < 0.35:
			_wander_to = global_position  # resta lì, ondeggiando
	var to := _wander_to - global_position
	to.y = 0.0
	if to.length() > 1.0:
		move_input = to.normalized() * 0.6
		_face(_wander_to, delta)


func _face(point: Vector3, delta: float) -> void:
	var to := point - global_position
	if Vector2(to.x, to.z).length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), clampf(turn_speed * delta, 0.0, 1.0))


## Uno sparo o un'esplosione entro l'udito: viene a vedere.
func _on_noise(pos: Vector3, radius: float, kind: StringName) -> void:
	if is_dead() or kind not in [&"sparo", &"esplosione"]:
		return
	if pos.distance_to(global_position) <= minf(radius, data.hearing):
		_chasing_left = GIVE_UP_SECONDS * 2.0
		_spare_left = 0.0


## Chi lo colpisce si fa notare subito.
func _on_got_hit(_attacker_id: StringName, _damage: float, _down: bool) -> void:
	_chasing_left = GIVE_UP_SECONDS * 2.0
	_spare_left = 0.0


func _find_player() -> Character:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Character
	return _player
