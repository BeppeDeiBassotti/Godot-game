extends SceneTree
## Segreti scopribili (scheda 18, S4): sulla scena vera, un'attività nascosta si scopre
## guardandola senza farsi vedere, e chi la fa rinuncia se si accorge di te.
##  1. Giulia ha un impegno nascosto alla miniera (messo qui dalla prova: i dati veri
##     li scrive il thread dei segreti). Da sola ci va e comincia.
##  2. Il giocatore le arriva alle spalle, a una decina di metri: l'ha vista fare, e ha
##     l'indizio. Lei non se n'è accorta e va avanti.
##  3. A "cosa stai facendo?" direbbe la copertura.
##  4. La notte dopo il giocatore le si pianta davanti: lei lo vede e lascia perdere.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/segreti_scopribili.gd

const S := preload("res://tools/segreti/_base.gd")
const P := &"player"
const SECRET := &"prova_scavi"

var _f := 0
var _player: CharacterBody3D
var _giulia: CharacterBody3D
var _ws: Node
var _clock: Node
var _mind: NpcMind
var _secret: Secret
var _step := 0
var _wait := 0
var _problems: Array[String] = []
var _spot: Vector3


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	_f += 1
	if _f < 30:
		return false
	if _f > 30 * 240:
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
	_ws = root.get_node("WorldState")
	_clock = root.get_node("GameClock")
	_player = get_first_node_in_group(&"player") as CharacterBody3D
	for n in get_nodes_in_group(&"npc"):
		var body := n as CharacterBody3D
		body.set_physics_process(false)
		if body.get(&"character_id") == &"giulia":
			_giulia = body
		else:
			_place(body, body.global_position + Vector3(0.0, 0.0, 400.0))  # gli altri fuori dai piedi
			_ws.npc_places[body.get(&"character_id")] = &""
	_mind = _ws.minds[&"giulia"]
	_spot = (_ws.places[&"miniera"] as PlaceInfo).position
	# un segreto di prova con un fatto, e l'impegno nascosto: adesso, alla miniera
	_secret = S.secret(SECRET, &"giulia", {"title": "Prova", "vague_title": "Prova", "fact_verb": &"odd_habit", "fact_object": &"miniera"})
	_mind.secrets.append(_secret)
	_mind.goals.goals.clear()
	_mind.agenda.entries.clear()
	_mind.awareness.clear()
	_covert_now()
	_place(_giulia, _spot)
	_giulia.rotation.y = 0.0  # guarda verso -Z
	_ws.npc_places[&"giulia"] = &"miniera"
	_place(_player, _spot + Vector3(0.0, 0.0, 300.0))
	print("=== Segreti scopribili")
	_wait = 30 * 8


## Un impegno nascosto che comincia adesso: va alla miniera, dice di riordinare le ricerche.
func _covert_now() -> void:
	var now: float = _clock.time.total_hours
	var e: Dictionary = _mind.agenda.add(&"prova_notte", "Due passi", [&"foto_miniera"] as Array[StringName], now, 3.0, 1.0)
	e["covert"] = String(SECRET)
	e["cover"] = "ricerche"
	var c := Commitment.create(&"prova_notte", "Due passi", &"foto_miniera", 0.0, 1.0, 1.0, [99] as Array[int])
	c.covert_secret = SECRET
	c.cover_action = &"ricerche"
	if _mind.schedule.all(func(x: Commitment) -> bool: return x.id != c.id):
		_mind.schedule.append(c)
	for need: Need in _mind.needs.values():
		need.value = 90.0  # niente bisogni urgenti che passino davanti
	_mind.current_elapsed = 99.0  # finisce quello che stava facendo e sceglie


func _place(body: CharacterBody3D, pos: Vector3) -> void:
	body.global_position = pos + Vector3(0.0, 0.1, 0.0)
	body.set(&"velocity", Vector3.ZERO)
	_ws.npc_positions[body.get(&"character_id")] = body.global_position


func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok" if ok else "NO", what])
	if not ok:
		_problems.append(what)


func _now() -> float:
	return _clock.time.total_hours


func _run_step() -> bool:
	match _step:
		1:
			_check(CovertRules.is_doing(_mind, _now()), "da sola va alla miniera e comincia (sta facendo: %s)" % (_mind.current.id if _mind.current != null else &"niente"))
			_check(not _ws.player_knowledge.has_clue(Clue.seen_id(SECRET)), "da lontano il giocatore non ha visto niente")
			# alle sue spalle (lei guarda verso -Z), a dieci metri, di giorno
			_place(_player, _spot + Vector3(0.0, 0.0, 10.0))
			_wait = 30 * 3
		2:
			_check(_ws.player_knowledge.has_clue(Clue.seen_id(SECRET)), "da dietro, a dieci metri, l'ha vista fare: ha l'indizio")
			var aw: Awareness = _mind.awareness.get(P)
			_check(aw == null or not aw.detected, "lei non se n'è accorta")
			_check(CovertRules.is_doing(_mind, _now()), "e va avanti")
			_check(SecretRules.level(_ws.player_knowledge, _secret) >= SecretRules.Level.SUSPECT, "nel taccuino è almeno un sospetto")
			_check(ActionTalk.covering(_mind) != null and ActionTalk.covering(_mind).id == &"ricerche", "a chi chiede direbbe la copertura (%s)" % ActionTalk.clause(_mind))
			# le si pianta davanti
			_place(_player, _spot + Vector3(0.0, 0.0, -3.0))
			_wait = 30 * 6
		3:
			var e: Dictionary = _mind.agenda.entries.filter(func(x: Dictionary) -> bool: return String(x.get("covert", "")) == String(SECRET))[0]
			_check(String(e["outcome"]) == CovertRules.GIVEN_UP, "vede il giocatore davanti a sé e lascia perdere (%s)" % e["outcome"])
			_check(not CovertRules.is_doing(_mind, _now()), "non la sta più facendo (ora: %s)" % (_mind.current.id if _mind.current != null else &"niente"))
			_check(_mind.relationship_with(P).suspicion > 0.0, "e adesso sospetta di lui")
			print("=== Segreti scopribili: %s" % ("OK" if _problems.is_empty() else "%d problemi" % _problems.size()))
			quit(0 if _problems.is_empty() else 1)
			return true
	return false
