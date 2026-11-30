extends TestCase
## Gli oggetti di scena delle attività (sim/activity_props.gd + actors/character/prop_models.gd):
## ogni attività o ha l'oggetto giusto o si fa a mani vuote per scelta, e gli oggetti esistono.

const MODEL_PATH := "res://actors/character/character_model.tscn"
const NPC_DIR := "res://data/npcs/"


func _npc_actions() -> Array[Array]:
	var out: Array[Array] = []
	for file in DirAccess.get_files_at(NPC_DIR):
		if not file.ends_with(".tres"):
			continue
		var def: NpcDefinition = load(NPC_DIR + file)
		for action in def.actions:
			out.append([def.id, action])
	return out


func _action(npc_id: StringName, action_id: StringName) -> NpcAction:
	for pair in _npc_actions():
		if pair[0] == npc_id and (pair[1] as NpcAction).id == action_id:
			return pair[1]
	return null


## Un'animazione nuova usata da un'attività va classificata: con oggetto o a mani vuote.
func test_every_activity_animation_is_classified() -> void:
	var checked := 0
	for pair in _npc_actions():
		var action: NpcAction = pair[1]
		checked += 1
		assert_true(action.prop != &"" or ActivityProps.is_known_animation(action.animation),
			"%s: l'azione %s usa l'animazione %s: mettila in ActivityProps.BY_ANIMATION (con un oggetto) o in BARE" % [pair[0], action.id, action.animation])
	assert_true(checked > 0, "nessuna azione controllata")


## Ogni oggetto di scena che un'attività può chiedere ha i suoi pezzi e i modelli esistono.
func test_every_prop_has_a_model() -> void:
	var props: Array[StringName] = []
	for anim: StringName in ActivityProps.BY_ANIMATION:
		props.append(ActivityProps.BY_ANIMATION[anim])
	for pair in _npc_actions():
		var p := ActivityProps.for_action(pair[1])
		if p != &"" and not props.has(p):
			props.append(p)
	for p in props:
		var pieces := PropModels.pieces(p)
		assert_true(not pieces.is_empty(), "l'oggetto di scena %s non ha pezzi in PropModels.PIECES" % p)
		for piece: Dictionary in pieces:
			assert_true(ResourceLoader.exists(piece.get("model", "")), "%s: manca il modello %s" % [p, piece.get("model", "")])
			assert_true(CharacterModel.SOCKETS.has(piece.get("socket", &"")), "%s: punto d'aggancio sconosciuto %s" % [p, piece.get("socket", &"")])


## Le animazioni con un oggetto esistono nel corpo.
func test_prop_animations_exist_in_the_model() -> void:
	var model := (load(MODEL_PATH) as PackedScene).instantiate()
	var player: AnimationPlayer = model.get_node("AnimationPlayer")
	for anim: StringName in ActivityProps.BY_ANIMATION:
		assert_true(player.has_animation(anim), "manca l'animazione %s" % anim)
	model.free()


## Il caso di partenza: Giulia lavora in piazza seduta sulla panchina col portatile sulle ginocchia.
func test_giulia_works_with_her_laptop_on_a_bench() -> void:
	var work := _action(&"giulia", &"lavoro_remoto")
	assert_not_null(work, "manca il lavoro in piazza di Giulia")
	assert_eq(work.animation, &"portatile")
	assert_eq(ActivityProps.for_action(work), &"portatile")
	# (NpcSpot.SEATED, nel corpo, la fa sedere sulla panchina più vicina della piazza)
	# a casa il portatile è già sul tavolo della postazione: non se ne aggiunge un secondo
	var research := _action(&"giulia", &"ricerche")
	assert_eq(research.station, &"scrivere")
	assert_eq(ActivityProps.for_action(research), &"")


func test_photos_in_the_wood_have_a_camera() -> void:
	assert_eq(ActivityProps.for_action(_action(&"giulia", &"foto_bosco")), &"macchina_fotografica")


func test_tools_for_the_jobs() -> void:
	assert_eq(ActivityProps.for_action(_action(&"ernesto", &"orto")), &"zappa")
	assert_eq(ActivityProps.for_action(_action(&"ernesto", &"legna")), &"accetta")
	assert_eq(ActivityProps.for_action(_action(&"rosa", &"servire")), &"bottiglia_e_bicchiere")
	assert_eq(ActivityProps.for_action(_action(&"don_livio", &"carte")), &"carte")
	assert_eq(ActivityProps.for_action(_action(&"ottavio", &"stalla")), &"secchio")
	assert_eq(ActivityProps.for_action(_action(&"ernesto", &"dormire")), &"")


func test_action_can_choose_or_refuse_its_prop() -> void:
	var a := NpcAction.new()
	a.animation = &"zappare"
	assert_eq(ActivityProps.for_action(a), &"zappa")
	a.prop = ActivityProps.NONE
	assert_eq(ActivityProps.for_action(a), &"")
	a.prop = &"breviario"
	assert_eq(ActivityProps.for_action(a), &"breviario")
	a.prop = &""
	a.animation = &"fotografare"
	a.station = &"fotografare"  # il treppiede ha già la sua macchina fotografica
	assert_eq(ActivityProps.for_action(a), &"")
	assert_eq(ActivityProps.for_action(null), &"")


## Il corpo mostra l'oggetto di scena e nasconde per quel tempo l'oggetto vero
## impugnato nella stessa mano; tolto l'oggetto di scena, quello vero torna a vedersi.
func test_model_prop_hides_the_held_item() -> void:
	var model: CharacterModel = (load(MODEL_PATH) as PackedScene).instantiate()
	var hand: Node3D = model.get_node(CharacterModel.SOCKETS[&"mano_principale"])
	model.set_slot_item(&"mano_principale", load("res://assets/modelli/oggetti/martello.glb"))
	var hammer: Node3D = hand.get_child(hand.get_child_count() - 1)
	model.set_prop(&"zappa")
	assert_eq(model.current_prop(), &"zappa")
	assert_false(hammer.visible, "durante l'attività il martello non si vede")
	assert_eq(hand.get_child_count(), 2, "Presa: martello e zappa")
	model.set_prop(&"portatile")  # sulle ginocchia: la mano è libera
	assert_true(hammer.visible, "il portatile non sta in mano: il martello si vede")
	model.set_prop(&"")
	assert_eq(model.current_prop(), &"")
	assert_true(hammer.visible, "finita l'attività il martello torna a vedersi")
	model.free()
