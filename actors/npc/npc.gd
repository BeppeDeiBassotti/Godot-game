extends Character
## Un NPC: un Character il cui "cervello" è NpcMind (sim/), l'Utility AI.
## Qui si traduce la decisione della mente in intenzioni per il corpo:
## camminare verso il luogo, saltare gli ostacoli bassi, fare l'animazione
## dell'azione (NpcAction.animation), raccogliere oggetti (NpcAction.pick_up_item).
## Corpo, inventario e azioni fisiche sono gli stessi del giocatore.

const BASE_PHRASES: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
## Raggio entro cui cerca l'oggetto da raccogliere, attorno al luogo dell'azione.
const PICK_UP_SEARCH_RADIUS := 8.0
## Se cammina ma resta fermo per questo tempo, prova a saltare l'ostacolo.
const STUCK_JUMP_SECONDS := 0.5

@export var definition: NpcDefinition
## Distanza entro cui l'NPC è considerato "arrivato" in un luogo.
@export var arrive_distance := 1.2

var mind: NpcMind
var _say_timer := 0.0
var _stuck_time := 0.0
## Oggetto da raccogliere per l'azione corrente (null = nessuno / già fatto).
var _fetch_target: Pickup
var _fetch_done := false
## Trova la strada sulla navmesh del paese (world/navigazione.gd).
var _nav: NavigationAgent3D
## Da quanto cammina senza avanzare: dopo un po' ricalcola il percorso.
var _repath_time := 0.0
## Con chi sta parlando in un dialogo (null = nessuno): intanto sta fermo e lo guarda.
var conversation_partner: Node3D
## Secondi prima di poter ripetere una battuta di reazione (sospetto, furto).
var _react_say_left := 0.0
var _player_cache: Character
## Distanze delle reazioni al giocatore (metri).
const FLEE_DISTANCE := 15.0
const CHASE_DISTANCE := 12.0
const CHASE_STOP := 1.8
const WARN_DISTANCE := 6.0
const REACT_SAY_SECONDS := 5.0

@onready var label: Label3D = $Label3D
@onready var perception: Node3D = $Perception


func _ready() -> void:
	if definition == null:
		push_error("%s: manca la NpcDefinition" % name)
		set_physics_process(false)
		return
	character_id = definition.id
	mind = NpcMind.from_definition(definition)
	agent = mind.agent  # inventario condiviso tra mente e corpo
	starting_items = definition.starting_items  # es. le chiavi di casa
	super._ready()
	_nav = NavigationAgent3D.new()
	_nav.path_desired_distance = 0.6
	_nav.target_desired_distance = arrive_distance * 0.8
	_nav.radius = 0.25
	_nav.height = 1.8
	_nav.path_max_distance = 3.0
	add_child(_nav)
	mind.action_changed.connect(_on_action_changed)
	picked_up.connect(_on_picked_up)
	WorldState.register_npc(mind)
	WorldState.theft_witnessed.connect(_on_theft_witnessed)
	WorldState.thing_missed.connect(_on_thing_missed)
	_mood = MoodBubble.new()
	_mood.name = "Umore"
	_mood.position = Vector3(0, label.position.y + 0.3, 0)
	add_child(_mood)
	if model != null:
		model.apply_appearance(definition.skin_color, definition.shirt_color, definition.pants_color, definition.hair_color, definition.shoes_color)
		model.scale = Vector3.ONE * definition.height_scale
	# TODO(milestone 3): collegare perception.saw/heard a RumorBus.report().


## Entro quanti metri dal luogo cerca un posto a sedere libero per le azioni "seduto".
const SEAT_SEARCH := 8.0
## Da quanto vicino si accomoda sul posto (i banchi sono troppo stretti per la navmesh).
const SEAT_SNAP := 2.5

var _seat: Seat
## Nuvoletta dell'umore sopra il nome (ui/mood_bubble.gd).
var _mood: MoodBubble
var _seat_return := Vector3.ZERO  # dove si rimette in piedi
var _seat_walk := 0.0             # secondi passati a raggiungere il posto
var _no_seat := false             # nessun posto libero: per terra fino alla prossima azione


func _physics_process(delta: float) -> void:
	_think(delta)
	super._physics_process(delta)
	_update_label(delta)


## Il "cervello" del corpo: legge mind.current e imposta le intenzioni.
func _think(delta: float) -> void:
	WorldState.set_npc_position(mind.npc_id, global_position)
	var here := _current_place()
	WorldState.set_npc_place(mind.npc_id, here)
	move_input = Vector3.ZERO
	wants_sprint = false
	wants_crouch = false
	activity = &""
	if conversation_partner != null:
		if seated:
			activity = &"seduto_panca"  # resta seduto anche se gli si parla
		else:
			_face(conversation_partner.global_position, delta)
		return
	if _react_to_player(delta):
		return
	if mind.current == null:
		return
	# Non è (più) sul posto: ci va, a meno che si sia allontanato apposta per
	# prendere l'oggetto che serve all'azione.
	if _seat != null:
		# va al posto a sedere o ci è seduto: per la mente è sul posto dell'azione
		WorldState.set_npc_place(mind.npc_id, mind.current_target)
	elif mind.current_target != &"" and here != mind.current_target and not _is_fetching():
		move_input = _steer_to(_target_position())
		if move_input != Vector3.ZERO:
			_jump_if_stuck(delta)
		return
	if _fetch_item(delta):
		return
	activity = mind.current.animation
	wants_crouch = activity == &"accovacciato"
	if activity == &"seduto" and not _no_seat:
		activity = &"seduto_panca" if _sit(delta, here) else &""


## Va al posto libero più vicino nel luogo in cui si trova (`here`) e ci si siede.
## Vero quando è seduto. Solo posti dello stesso luogo, così non sceglie un banco
## dall'altra parte di un muro.
func _sit(delta: float, here: StringName) -> bool:
	if seated:
		return true
	if _seat == null:
		_seat = Seat.nearest_free(get_tree(), global_position, SEAT_SEARCH, here)
		if _seat == null:
			_no_seat = true
			return false
		_seat.occupant = self
	var to := _seat.global_position - global_position
	to.y = 0.0
	if to.length() > SEAT_SNAP:
		_seat_walk += delta
		if _seat_walk > 5.0:
			# non ci arriva: niente teletrasporto, si siede dov'è
			_seat.occupant = null
			_seat = null
			_no_seat = true
			return false
		move_input = _steer_to(_seat.global_position)
		return false
	_seat_return = global_position
	seated = true
	collision.disabled = true
	global_position = _seat.global_position
	rotation.y = _seat.global_rotation.y
	return true


## Si alza e libera il posto (cambio di azione).
func _stand_up() -> void:
	if seated:
		global_position = _seat_return
		collision.disabled = false
		seated = false
	if _seat != null:
		_seat.occupant = null
		_seat = null
	_seat_walk = 0.0
	_no_seat = false


## Il luogo in cui si trova adesso, dalla posizione (R9): la meta se c'è arrivato,
## altrimenti il luogo più vicino entro `arrive_distance`, altrimenti nessuno.
func _current_place() -> StringName:
	var target := mind.current_target
	if target != &"" and not WorldState.places.has(target):
		return target  # meta che non esiste nella scena: come arrivato, per non girare a vuoto
	return WorldState.place_at(global_position, arrive_distance, target)


## Sta andando a prendere un oggetto per l'azione corrente.
func _is_fetching() -> bool:
	return not _fetch_done and _fetch_target != null and is_instance_valid(_fetch_target) and _fetch_target.is_available()


## Arrivato sul posto, se l'azione chiede di raccogliere qualcosa va a prenderlo.
## Restituisce true finché se ne sta occupando.
func _fetch_item(delta: float) -> bool:
	if _fetch_done or not mind.current.wants_to_pick_up(mind):
		return false
	if is_busy():
		return true
	if _fetch_target == null or not is_instance_valid(_fetch_target) or not _fetch_target.is_available():
		_fetch_target = _find_pickup(mind.current.pick_up_item)
		if _fetch_target == null:
			_fetch_done = true  # niente da raccogliere qui: pazienza
			return false
	var to_item := _fetch_target.global_position - global_position
	to_item.y = 0.0
	if to_item.length() > reach * 0.6:
		move_input = _steer_to(_fetch_target.global_position)
		_jump_if_stuck(delta)
		return true
	if pick_up(_fetch_target):
		_fetch_done = true
		_fetch_target = null
		return true
	_fetch_done = true  # non ci sta nell'inventario o non raggiungibile
	return false


func _find_pickup(item_id: StringName) -> Pickup:
	var best: Pickup = null
	var best_dist := PICK_UP_SEARCH_RADIUS
	for node in get_tree().get_nodes_in_group(&"pickup"):
		var p := node as Pickup
		if p == null or p.item_id != item_id or not p.is_available():
			continue
		var d := global_position.distance_to(p.global_position)
		if d < best_dist:
			best_dist = d
			best = p
	return best


## Direzione in cui camminare per arrivare a `target`: segue la navmesh del paese
## (gira attorno alle case, entra dalle porte). Mentre la navmesh si cuoce aspetta;
## se la scena non ha navmesh, o non trova una strada, va dritto come prima.
func _steer_to(target: Vector3) -> Vector3:
	var direct := target - global_position
	direct.y = 0.0
	if _nav == null:
		return direct.normalized()
	# se il paese ha una navmesh ancora in cottura (circa un secondo all'avvio), aspetta fermo
	var region := get_tree().get_first_node_in_group(&"navigazione")
	if region != null and not region.get(&"baked"):
		return Vector3.ZERO
	if not _nav.target_position.is_equal_approx(target):
		_nav.target_position = target
	if horizontal_speed() < walk_speed * 0.25:
		_repath_time += get_physics_process_delta_time()
		if _repath_time > 1.5:
			# bloccato (spinto contro un muro prima che la navmesh fosse pronta, o urtato):
			# nuovo percorso dalla posizione attuale
			_repath_time = 0.0
			_nav.target_position = target + Vector3(0.01, 0.0, 0.0)
	else:
		_repath_time = 0.0
	var next := _nav.get_next_path_position()
	var to_next := next - global_position
	to_next.y = 0.0
	if _nav.get_current_navigation_path().is_empty() or to_next.length() < 0.05:
		return direct.normalized()
	return to_next.normalized()


## Se vuole camminare ma non avanza (sasso, gradino), salta.
func _jump_if_stuck(delta: float) -> void:
	if is_on_floor() and horizontal_speed() < walk_speed * 0.25:
		_stuck_time += delta
		if _stuck_time > STUCK_JUMP_SECONDS:
			_stuck_time = 0.0
			jump()
	else:
		_stuck_time = 0.0


func _on_action_changed(_action: NpcAction) -> void:
	_stand_up()
	_fetch_done = false
	_fetch_target = null


func _target_position() -> Vector3:
	if mind.current == null or mind.current_target == &"":
		return global_position
	return WorldState.place_position(mind.current_target, global_position)


## Una porta chiusa a chiave gli ha sbarrato la strada (vedi Door._refuse()).
func door_blocked(_door: Node) -> void:
	mind.door_blocked(WorldState.make_context())


## Chiamato dal giocatore quando preme E guardando l'NPC: apre il dialogo.
## Accovacciato invece prova a frugargli nelle tasche (Player.open_pockets()).
## Chi è ostile o scappa non si ferma a parlare.
func interact(player: Node) -> void:
	if player is Character and (player as Character).is_crouching and player.has_method("open_pockets"):
		player.open_pockets(self)
		return
	var level := mind.hostility_toward((player as Character).character_id if player is Character else AgentState.PLAYER_ID)
	if Hostility.refuses_talk(level):
		_say(_reaction_line(level))
		return
	DialogueBox.open_for(self, player)


## Suggerimento sotto il mirino: parlare o, accovacciati, rubare.
func interaction_hint() -> String:
	var player := _player()
	if player != null and player.is_crouching:
		var r := TheftRules.can_attempt(mind, player.character_id, true)
		return "E: fruga nelle tasche di %s" % mind.display_name if r == TheftRules.Result.OK else TheftRules.MESSAGES[r]
	return "E: parla"


## Il giocatore è stato sorpreso a rubargli qualcosa: si gira e reagisce.
func on_caught_stealing(thief: Character) -> void:
	_react_to_theft(thief.character_id)


func _react_to_theft(thief_id: StringName) -> void:
	_say(_reaction_line(mind.hostility_toward(thief_id)))
	_react_say_left = REACT_SAY_SECONDS


## Ha visto qualcuno prendere roba di un altro (o sua, da casa o da terra).
func _on_theft_witnessed(thief_id: StringName, _victim_id: StringName, witnesses: Array[StringName]) -> void:
	if witnesses.has(mind.npc_id):
		_react_to_theft(thief_id)


func _name_of(id: StringName) -> String:
	var other: NpcMind = WorldState.minds.get(id)
	return other.display_name if other != null else MemoryText.name_of(id, {})


## Si è accorto che gli manca qualcosa: lo dice ad alta voce.
func _on_thing_missed(owner_id: StringName, item_id: StringName, suspect: StringName) -> void:
	if owner_id != mind.npc_id:
		return
	var def := ItemDefinition.find(item_id)
	var what: String = def.display_name if def != null else String(item_id).replace("_", " ")
	var text := _line_for(&"oggetto_sparito", "Dov'è finito il mio %s? Qualcuno è entrato in casa!" % what)
	if suspect != &"":
		text = _line_for(&"oggetto_sparito_sospetto", "Il mio %s è sparito... e qui c'è stato solo %s." % [what, _name_of(suspect)])
	_say(text)


## Reazioni al giocatore che vengono prima della routine: scappa, lo insegue,
## lo avverte o si gira a guardare se ha sentito qualcosa. True se se ne occupa.
func _react_to_player(delta: float) -> bool:
	_react_say_left -= delta
	var player := _player()
	if player == null or mind.is_asleep():
		return false
	var to := player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var level := mind.hostility_toward(player.character_id)
	var aw: Awareness = mind.awareness.get(player.character_id)
	match level:
		Hostility.Level.FLEEING:
			if dist < FLEE_DISTANCE:
				move_input = _steer_to(global_position - to.normalized() * 6.0)
				wants_sprint = true
				_jump_if_stuck(delta)
				_say_reaction(level)
				return true
		Hostility.Level.HOSTILE:
			if dist < CHASE_DISTANCE:
				if dist > CHASE_STOP:
					move_input = _steer_to(player.global_position)
					wants_sprint = dist > 4.0
					_jump_if_stuck(delta)
				else:
					_face(player.global_position, delta)
				_say_reaction(level)
				return true
		Hostility.Level.WARNING:
			if dist < WARN_DISTANCE and aw != null and aw.detected:
				_face(player.global_position, delta)
				_say_reaction(level)
				return true
	# Ha sentito o intravisto qualcosa: si ferma e si gira a guardare.
	if aw != null and not aw.detected and aw.state() == Awareness.State.SUSPICIOUS:
		_face(player.global_position, delta)
		if _react_say_left <= 0.0:
			_say(_line_for(&"insospettito", "Chi c'è?"))
			_react_say_left = REACT_SAY_SECONDS * 2.0
		return true
	return false


func _say_reaction(level: Hostility.Level) -> void:
	if _react_say_left > 0.0:
		return
	_say(_reaction_line(level))
	_react_say_left = REACT_SAY_SECONDS


## Battuta per un grado di ostilità: dal frasario (situazioni furto_sospetto,
## furto_avvertimento, furto_ostile, furto_fuga) o quella di ripiego.
func _reaction_line(level: Hostility.Level) -> String:
	const SITUATIONS := {
		Hostility.Level.SUSPICIOUS: &"furto_sospetto",
		Hostility.Level.WARNING: &"furto_avvertimento",
		Hostility.Level.HOSTILE: &"furto_ostile",
		Hostility.Level.FLEEING: &"furto_fuga",
	}
	if not SITUATIONS.has(level):
		return "..."
	return _line_for(SITUATIONS[level], Hostility.DEFAULT_LINES[level])


func _line_for(situation: StringName, fallback: String) -> String:
	var line := PhraseBook.pick(dialogue_books(), situation, mind, GameClock.time.hour(), WorldState.rng)
	return line.text if line != null else fallback


func _player() -> Character:
	if _player_cache == null or not is_instance_valid(_player_cache):
		_player_cache = get_tree().get_first_node_in_group(&"player") as Character
	return _player_cache


## Frasario dell'NPC + frasario comune a tutti.
func dialogue_books() -> Array[PhraseBook]:
	var books: Array[PhraseBook] = [mind.phrase_book, BASE_PHRASES]
	return books


## Gli argomenti di cui si può parlare con questo NPC
## (data/dialogue/argomenti/<id>.tres; vuoto se il file non c'è).
func dialogue_topics() -> TopicBook:
	var path := "res://data/dialogue/argomenti/%s.tres" % mind.npc_id
	if ResourceLoader.exists(path):
		return load(path) as TopicBook
	return TopicBook.new()


## Punto da guardare quando gli si parla (più o meno gli occhi).
func head_position() -> Vector3:
	var h := 1.55 * (definition.height_scale if definition != null else 1.0)
	return global_position + Vector3(0.0, h, 0.0)


func begin_conversation(partner: Node3D) -> void:
	conversation_partner = partner
	label.visible = false  # nome e battute sono già nella finestra di dialogo
	_mood.visible = false


func end_conversation() -> void:
	conversation_partner = null
	label.visible = true
	_mood.visible = true


func _face(point: Vector3, delta: float) -> void:
	var to := point - global_position
	if Vector2(to.x, to.z).length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), clampf(turn_speed * delta, 0.0, 1.0))


func _say(text: String) -> void:
	label.text = "%s: %s" % [mind.display_name, text]
	_say_timer = 4.0


func _update_label(delta: float) -> void:
	if conversation_partner != null:
		return  # le battute sono nella finestra di dialogo
	if _say_timer > 0.0:
		_say_timer -= delta
		return
	_mood.show_satisfaction(mind.satisfaction)
	var doing := mind.current.display_name if mind.current != null else "..."
	label.text = "%s\n%s" % [mind.display_name, doing]


## Come il giocatore: ciò che raccoglie lo tiene in mano, se la mano è libera
## (Ernesto torna dal bosco con la legna in mano).
func _on_picked_up(item: ItemInstance) -> void:
	if equipped == null and slot_of(item) == &"":
		equip(item, AgentState.SLOT_MAIN)
