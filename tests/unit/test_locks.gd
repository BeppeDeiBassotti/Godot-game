extends TestCase
## Chiavi e serrature: chi apre cosa, scasso, forzare, copie dal fabbro e
## chiavi sparite di cui il proprietario si accorge.

const CASA: LockDefinition = preload("res://data/locks/casa_ernesto.tres")
const CANTINA: LockDefinition = preload("res://data/locks/cantina_ernesto.tres")
const CHIAVE: ItemDefinition = preload("res://data/items/chiave_casa_ernesto.tres")
const CHIAVE_CANTINA: ItemDefinition = preload("res://data/items/chiave_cantina_ernesto.tres")
const GRIMALDELLO: ItemDefinition = preload("res://data/items/grimaldello.tres")
const PICCONE: ItemDefinition = preload("res://data/items/piccone.tres")
const MELA: ItemDefinition = preload("res://data/items/mela.tres")

var registry := ItemRegistry.new()
var locks := LockRegistry.new()


func _setup() -> void:
	locks = LockRegistry.new()
	locks.register(CASA)
	locks.register(CANTINA)


func _give(agent_inv: Inventory, def: ItemDefinition, owner := &"") -> ItemInstance:
	var item := registry.create(def, owner)
	assert_true(Inventory.transfer(item, null, agent_inv, agent_inv.owner_id, 0.0), "%s non entra" % def.id)
	return item


func test_lock_data_is_consistent() -> void:
	# Ogni chiave apre una serratura che esiste in data/locks/ (e viceversa c'è una chiave).
	var lock_ids := {}
	for file in DirAccess.get_files_at("res://data/locks/"):
		if file.trim_suffix(".remap").ends_with(".tres"):
			var def := load("res://data/locks/" + file.trim_suffix(".remap")) as LockDefinition
			assert_not_null(def, file)
			lock_ids[def.id] = false
	for def in ItemDefinition.all():
		if def.is_key():
			assert_true(lock_ids.has(def.opens_lock), "%s apre una serratura inesistente" % def.id)
			lock_ids[def.opens_lock] = true
	for id: StringName in lock_ids:
		assert_true(lock_ids[id], "nessuna chiave per %s" % id)


func test_unknown_lock_is_always_open() -> void:
	_setup()
	assert_false(locks.is_locked(&"porta_che_non_esiste"))
	assert_false(locks.can_unlock(AgentState.create(&"x"), &"porta_che_non_esiste"))


func test_only_the_right_key_unlocks() -> void:
	_setup()
	var ernesto := AgentState.create(&"ernesto")
	assert_true(locks.is_locked(&"casa_ernesto"), "la casa di Ernesto parte chiusa")
	assert_false(locks.can_unlock(ernesto, &"casa_ernesto"))
	_give(ernesto.inventory, CHIAVE_CANTINA)
	assert_false(locks.can_unlock(ernesto, &"casa_ernesto"), "la chiave della cantina non apre la casa")
	_give(ernesto.inventory, CHIAVE)
	assert_true(locks.can_unlock(ernesto, &"casa_ernesto"))
	assert_true(locks.set_locked(&"casa_ernesto", false))
	assert_false(locks.is_locked(&"casa_ernesto"))


func test_npc_and_player_use_the_same_rule() -> void:
	_setup()
	var player := AgentState.create(AgentState.PLAYER_ID)
	_give(player.inventory, CHIAVE)
	assert_true(locks.can_unlock(player, &"casa_ernesto"), "anche il giocatore con la chiave apre")


func test_picking_needs_a_tool_and_opens_sometimes() -> void:
	_setup()
	var rng := seeded_rng()
	var apple := registry.create(MELA)
	assert_false(LockRules.try_pick(locks, &"casa_ernesto", apple, rng)["ok"], "con una mela non si scassina")
	assert_true(locks.is_locked(&"casa_ernesto"))
	var pick := registry.create(GRIMALDELLO)
	var opened := false
	for i in 30:
		if LockRules.try_pick(locks, &"casa_ernesto", pick, rng)["ok"]:
			opened = true
			break
	assert_true(opened, "in 30 tentativi col grimaldello si apre")
	assert_false(locks.is_locked(&"casa_ernesto"))
	assert_false(locks.is_broken(&"casa_ernesto"), "scassinare non rompe la serratura")


func test_harder_locks_are_harder_to_pick() -> void:
	assert_true(LockRules.pick_chance(CANTINA.difficulty, 1.0) < LockRules.pick_chance(CASA.difficulty, 1.0))
	assert_true(LockRules.pick_chance(0.5, 0.4) < LockRules.pick_chance(0.5, 1.0), "il cacciavite è peggio del grimaldello")


func test_forcing_breaks_the_lock_for_good() -> void:
	_setup()
	var pick := registry.create(PICCONE)
	assert_true(LockRules.force(locks, &"cantina_ernesto", pick))
	assert_false(locks.is_locked(&"cantina_ernesto"))
	assert_true(locks.is_broken(&"cantina_ernesto"))
	assert_false(locks.set_locked(&"cantina_ernesto", true), "una serratura forzata non si richiude")
	assert_false(LockRules.force(locks, &"casa_ernesto", registry.create(MELA)), "con una mela non si forza")


func test_locksmith_copy_opens_the_same_lock() -> void:
	_setup()
	var original := registry.create(CHIAVE, &"ernesto")
	var copy := LockRules.copy_key(original, registry, AgentState.PLAYER_ID)
	assert_not_null(copy)
	assert_true(copy.uid != original.uid, "la copia è un oggetto nuovo")
	assert_eq(copy.definition.opens_lock, &"casa_ernesto")
	assert_eq(copy.owner_id, AgentState.PLAYER_ID)
	assert_eq(registry.keys_for(&"casa_ernesto").size(), 2)
	assert_eq(LockRules.copy_key(registry.create(MELA), registry, &"x"), null, "una mela non si copia")


func test_owner_notices_stolen_spare_key_only_at_home() -> void:
	_setup()
	var ernesto := AgentState.create(&"ernesto")
	var drawer := Inventory.create(&"comodino_ernesto", 20.0, 6)
	var owners := {&"comodino_ernesto": &"ernesto"}
	var carried := _give(ernesto.inventory, CHIAVE, &"ernesto")
	var spare := _give(drawer, CHIAVE, &"ernesto")
	assert_eq(LockRules.missing_keys(&"ernesto", locks, registry, owners).size(), 0, "tutto al suo posto")
	# Il giocatore prende la chiave di riserva dal comodino.
	var player := AgentState.create(AgentState.PLAYER_ID)
	assert_true(Inventory.transfer(spare, drawer, player.inventory, AgentState.PLAYER_ID, 10.0))
	var missing := LockRules.missing_keys(&"ernesto", locks, registry, owners)
	assert_eq(missing.size(), 1)
	assert_eq(missing[0], spare)
	var noticed := {}
	assert_eq(LockRules.newly_noticed(missing, false, noticed).size(), 0, "fuori casa non se ne accorge")
	assert_eq(LockRules.newly_noticed(missing, true, noticed).size(), 1, "a casa se ne accorge")
	assert_eq(LockRules.newly_noticed(missing, true, noticed).size(), 0, "e non due volte")
	# La chiave torna nel comodino: se la ritrovasse sparita, se ne accorgerebbe di nuovo.
	assert_true(Inventory.transfer(spare, player.inventory, drawer, AgentState.PLAYER_ID, 11.0))
	assert_eq(LockRules.newly_noticed(LockRules.missing_keys(&"ernesto", locks, registry, owners), true, noticed).size(), 0)
	assert_true(noticed.is_empty())
	assert_true(ernesto.inventory.has(carried))


func test_copies_made_by_others_are_unknown_to_owner() -> void:
	_setup()
	var ernesto := AgentState.create(&"ernesto")
	var key := _give(ernesto.inventory, CHIAVE, &"ernesto")
	var player := AgentState.create(AgentState.PLAYER_ID)
	var copy := LockRules.copy_key(key, registry, AgentState.PLAYER_ID)
	assert_true(Inventory.transfer(copy, null, player.inventory, AgentState.PLAYER_ID, 0.0))
	assert_eq(LockRules.missing_keys(&"ernesto", locks, registry, {}).size(), 0, "Ernesto non sa della copia")
	assert_true(locks.can_unlock(player, &"casa_ernesto"), "ma la copia apre")


func test_npc_definition_gives_house_keys() -> void:
	var def: NpcDefinition = load("res://data/npcs/ernesto.tres")
	var ids: Array[StringName] = []
	for item in def.starting_items:
		ids.append(item.opens_lock)
	assert_true(ids.has(&"casa_ernesto"), "Ernesto parte con la chiave di casa")
	assert_true(ids.has(&"cantina_ernesto"), "e con quella della cantina")
