extends SceneTree
## La ricaduta di Gigi nel paese vero (sim/substances/relapse.gd, autoload/world_relapse.gd):
## da pulito non succede niente; il primo bicchiere offerto dal giocatore lo sanno quelli
## che c'erano; Rosa che lo vede brillo lo sgrida e lui prova a smettere; da brillo gli
## scappa di Nino davanti a chi c'è; Nino che lo vede lo ferma; alla grappa Rosa lo butta
## fuori (non abita più lì, dorme alla fermata) e asciutto lo riprende; la riga "Offri"
## mostra la percentuale. Pochi secondi.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/ricaduta_di_gigi.gd

const SETTLE_FRAMES := 60
const P := AgentState.PLAYER_ID
var _frame := 0
var _problems: Array[String] = []
var _world: Node
var _clock: Node
var _box: Node
var _player: Node3D
var _said: Array[StringName] = []
var _checked := 0


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _physics_process(_delta: float) -> bool:
	if current_scene == null:
		return false
	_frame += 1
	if _frame < SETTLE_FRAMES:
		return false
	_world = root.get_node(^"WorldState")
	_clock = root.get_node(^"GameClock")
	_player = get_first_node_in_group(&"player") as Node3D
	_box = get_first_node_in_group(&"dialogue_box")
	if _box == null:
		_box = (load("res://ui/dialogue_box.tscn") as PackedScene).instantiate()
		current_scene.add_child(_box)
	_world.armed_seen.connect(func(_id: StringName, situation: StringName, _values: Dictionary) -> void: _said.append(situation))
	_clean()
	_offer_row()
	_first_glass()
	_rosa_sees()
	_blurts()
	_nino_sees()
	_thrown_out_and_back()
	_collapses_and_is_saved()
	_collapses_and_dies()
	for p in _problems:
		print("PROBLEMA: ", p)
	print("Ricaduta di Gigi: %d passi provati, %s" % [_checked, "ok" if _problems.is_empty() else "%d problemi" % _problems.size()])
	quit(0 if _problems.is_empty() else 1)
	return true


## Sul fondo da troppi giorni, con la grappa in corpo.
func _to_the_brink(gigi: NpcMind) -> void:
	var st := Relapse.state(gigi)
	st["stage"] = Relapse.Stage.BOTTOM
	st["out"] = true
	st["quit_day"] = 0
	st["bottom_days"] = Relapse.DEADLY_DAYS
	_tipsy(gigi)


## Sul fondo il corpo cede: a terra moribondo; soccorso in tempo, prova a smettere.
func _collapses_and_is_saved() -> void:
	var gigi := _mind(&"gigi")
	_to_the_brink(gigi)
	_check(gigi)
	_expect(gigi.agent.condition.is_dying(), "sul fondo da %d giorni Gigi doveva crollare a terra" % Relapse.DEADLY_DAYS)
	_expect(_world.rescue(&"gigi", P), "il giocatore doveva poterlo soccorrere")
	_check(gigi)
	_expect(not gigi.agent.condition.is_dying() and Relapse.is_quitting(gigi), "soccorso in tempo doveva provare a smettere")


## Nessuno lo soccorre: muore di alcol, dalla porta unica della morte.
func _collapses_and_dies() -> void:
	var gigi := _mind(&"gigi")
	gigi.agent.condition.knocked_out_until = -1.0
	_to_the_brink(gigi)
	_check(gigi)
	_expect(gigi.agent.condition.is_dying(), "doveva crollare di nuovo")
	_clock.time.total_hours += CombatRules.DYING_HOURS + 0.2
	gigi.agent.condition.update(_clock.time.total_hours)
	_world.combat._check_in = 0.0
	_world.combat.watch_the_fallen(1.0)
	_expect(_world.deaths.is_dead(&"gigi"), "senza soccorso Gigi doveva morire")
	_expect(_world.deaths.is_dead(&"gigi") and gigi.agent.condition.cause_of_death == Relapse.CAUSE_DRINK, "la causa doveva essere l'alcol, è %s" % gigi.agent.condition.cause_of_death)


func _mind(id: StringName) -> NpcMind:
	return _world.minds.get(id)


func _npc(id: StringName) -> Node3D:
	for node in get_nodes_in_group(&"npc"):
		if node.get(&"mind") != null and node.mind.npc_id == id:
			return node
	return null


func _expect(ok: bool, what: String) -> void:
	_checked += 1
	if not ok:
		_problems.append(what)


## Mette all'osteria, svegli, Gigi e quelli di `ids`; gli altri altrove. Mezzogiorno.
func _at_the_osteria(ids: Array[StringName], with_player := false) -> void:
	_clock.time.total_hours = floorf(_clock.time.total_hours / 24.0) * 24.0 + 12.0
	for id: StringName in _world.minds:
		_world.npc_places[id] = &"osteria" if id == &"gigi" or ids.has(id) else &"bosco"
		var mind := _mind(id)
		if mind.is_asleep():
			mind.current = null
	_world.player_place = &"osteria" if with_player else &"bosco"
	_world._frame_ctx = null


func _tipsy(gigi: NpcMind) -> void:
	gigi.agent.condition.effects.clear()
	var now: float = _clock.time.total_hours
	SubstanceRules.take(gigi.agent.condition, &"vino", now)
	SubstanceRules.take(gigi.agent.condition, &"vino", now)


func _check(gigi: NpcMind) -> void:
	_world._frame_ctx = null
	_world.relapse.check(gigi)


func _clean() -> void:
	var gigi := _mind(&"gigi")
	_expect(gigi != null, "manca Gigi")
	if gigi == null:
		return
	_expect(gigi.actions.filter(func(a: NpcAction) -> bool: return a is RelapseAction).size() == 4, "Gigi non ha imparato le azioni della ricaduta")
	_at_the_osteria([&"rosa"])
	_check(gigi)
	_expect(Relapse.stage(gigi) == Relapse.Stage.CLEAN and _said.is_empty(), "da pulito non deve succedere niente")


## La finestra di dialogo: con il vino in tasca la riga "Offri" ha la percentuale.
func _offer_row() -> void:
	var gigi := _npc(&"gigi")
	_at_the_osteria([], true)
	_world.player_knowledge.meet(&"gigi", _clock.time.total_hours)
	_player.global_position = gigi.global_position + Vector3(1.2, 0.0, 0.0)
	var wine: ItemInstance = _world.items.create(ItemDefinition.find(&"vino"), P)
	Inventory.transfer(wine, null, _player.agent.inventory, P, _clock.time.total_hours)
	_box.start(gigi, _player)
	var found := false
	for o: DialogueOption in _box._choices:
		if o.kind == DialogueOption.Kind.OFFER and o.item == wine:
			found = o.chance >= 0
	_expect(found, "da Gigi manca «Offri: vino» con la percentuale: %s" % [_box._choices.map(func(o: DialogueOption) -> String: return "%s (%d)" % [o.label, o.chance])])
	_box.close()


func _first_glass() -> void:
	var gigi := _mind(&"gigi")
	_at_the_osteria([&"ettore"], true)
	Relapse.on_drink(gigi, &"vino", P, _clock.time.day())
	_check(gigi)
	var ettore := _mind(&"ettore")
	_expect(ettore.memory.about(P).any(func(m: Memory) -> bool: return m.verb == Relapse.VERB_MADE), "Ettore era lì e non sa chi ha fatto bere Gigi")
	_expect(not Relapse.knows(gigi, &"rosa"), "Rosa non c'era: non deve saperlo")


func _rosa_sees() -> void:
	var gigi := _mind(&"gigi")
	var rosa := _mind(&"rosa")
	Relapse.state(gigi)["stage"] = Relapse.Stage.VISIBLE
	_tipsy(gigi)
	_said.clear()
	_at_the_osteria([&"rosa"])
	_check(gigi)
	_expect(Relapse.knows(gigi, &"rosa"), "Rosa lo ha davanti brillo e non se ne accorge")
	_expect(_said.has(&"ricaduta_moglie_scopre"), "Rosa non dice niente")
	_expect(Relapse.is_quitting(gigi), "sgridato da Rosa ai primi gradini deve provare a smettere")
	_expect(rosa.memory.about(P).any(func(m: Memory) -> bool: return m.verb == Relapse.VERB_MADE), "Rosa non viene a sapere chi è stato")


func _blurts() -> void:
	var gigi := _mind(&"gigi")
	var st := Relapse.state(gigi)
	st["stage"] = Relapse.Stage.TALKS
	st["quit_day"] = 0
	_tipsy(gigi)
	_said.clear()
	_at_the_osteria([&"ettore"], true)
	_check(gigi)
	var secret := SecretCatalog.shared().find(&"padre_nino")
	_expect(_said.has(&"ricaduta_scappa"), "da brillo al terzo gradino non gli scappa niente")
	_expect(_mind(&"ettore").memory.find_by_key(secret.fact_key()) != null, "Ettore era lì e non ha saputo di Nino")
	_expect(_world.player_knowledge.has_clue(Clue.confessed_id(secret.id)), "il giocatore era lì e non l'ha sentito")


func _nino_sees() -> void:
	var gigi := _mind(&"gigi")
	_tipsy(gigi)
	_said.clear()
	_at_the_osteria([&"nino"])
	_check(gigi)
	_expect(_said.has(&"ricaduta_bambino_smette"), "Nino lo vede bere e Gigi non dice niente")
	_expect(Relapse.is_quitting(gigi) and bool(Relapse.state(gigi)["firm"]), "visto da Nino al terzo gradino deve smettere per davvero")


func _thrown_out_and_back() -> void:
	var gigi := _mind(&"gigi")
	var st := Relapse.state(gigi)
	st["stage"] = Relapse.Stage.HEAVY
	st["quit_day"] = 0
	st["firm"] = false
	st["drink_days"] = Relapse.HEAVY_PATIENCE
	st["last_day"] = _clock.time.day()
	_said.clear()
	_at_the_osteria([&"rosa"])
	_check(gigi)
	var house: Household = _world.households.get(&"casa_rosa")
	_expect(Relapse.is_out(gigi) and Relapse.stage(gigi) == Relapse.Stage.BOTTOM, "alla grappa, con Rosa che lo sa, deve finire fuori di casa")
	_expect(_said.has(&"ricaduta_cacciato"), "Rosa lo caccia senza dire niente")
	_expect(house != null and not house.has_member(&"gigi") and house.has_member(&"rosa"), "buttato fuori non deve più abitare da Rosa")
	_expect(gigi.home_place == &"fermata", "fuori di casa la sua casa è la fermata, non %s" % gigi.home_place)
	var ctx: WorldContext = _world.make_context()
	ctx.hour = 23.5
	var bed := gigi.actions.filter(func(a: NpcAction) -> bool: return a.id == &"dormire")
	var street := gigi.actions.filter(func(a: NpcAction) -> bool: return a.id == &"dormire_fuori")
	_expect(not bed.is_empty() and not (bed[0] as NpcAction).is_available(gigi, ctx), "buttato fuori non deve poter dormire nel letto di casa")
	_expect(not street.is_empty() and (street[0] as NpcAction).is_available(gigi, ctx), "buttato fuori deve poter dormire alla fermata")
	# un salvataggio e ritorno delle menti: resta fuori
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveCodec.plain(MindSave.to_dict(gigi))))
	gigi.home_place = &"casa_rosa"
	MindSave.load_dict(gigi, saved)
	_check(gigi)
	_expect(Relapse.is_out(gigi) and gigi.home_place == &"fermata" and not house.has_member(&"gigi"), "dopo un caricamento deve restare fuori di casa")
	# asciutto da tre giorni: Rosa lo riprende
	Relapse.quit(gigi, _clock.time.day())
	st = Relapse.state(gigi)
	st["last_day"] = _clock.time.day() - Relapse.BACK_AFTER
	_said.clear()
	_check(gigi)
	_expect(not Relapse.is_out(gigi) and house.has_member(&"gigi") and gigi.home_place == &"casa_rosa", "asciutto da tre giorni Rosa deve riprenderlo in casa")
	_expect(_said.has(&"ricaduta_ripreso"), "Rosa lo riprende senza dire niente")
