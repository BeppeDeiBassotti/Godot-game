class_name NpcLook
extends RefCounted
## Fa cambiare abito a un abitante secondo quello che fa (OutfitRules): pigiama, lavoro,
## grembiule per intagliare, in casa la sera, la festa la domenica. I vestiti sono oggetti
## (ClothingRules): ci si cambia solo in casa, prendendo dal baule; quello che manca (rubato)
## non si mette. Il corpo si ridisegna quando cambia quello che ha addosso. Guarda due volte
## al secondo, non a ogni passo. Chi ha solo i vecchi `looks` cambia come prima.

const CHECK_EVERY := 0.5
## Secondi reali tra un cambio d'abito e il successivo (75 s = mezz'ora di gioco).
const MIN_BETWEEN_CHANGES := 75.0

var _npc: Npc
var _look: StringName = &""
var _worn_key := "-"
var _left := 0.0
var _since_change := INF


func _init(npc: Npc) -> void:
	_npc = npc


func update(delta: float) -> void:
	var def := _npc.definition
	if def == null or _npc.model == null or (def.looks.is_empty() and def.clothes.is_empty()):
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = CHECK_EVERY
	# dentro casa (davvero) ci si può cambiare; l'abito lo decide dove sta andando: chi esce
	# di casa all'una di notte si toglie il pigiama prima di uscire
	var inside := _house(WorldState.npc_places.get(def.id, &""), def.id)
	var home := inside and _house(_npc.mind.current_target, def.id)
	var want := OutfitRules.look_for_def(def, _npc.activity, GameClock.time.hour(), home, GameClock.time.weekday())
	if def.clothes.is_empty():
		if want != _look:
			_look = want
			_wear(def.with_look(want))
		return
	var agent := _npc.mind.agent
	WorldClothes.dress(def.id, def, agent)
	# fuori casa ancora in pigiama o in pantofole (dopo un salto di tempo il corpo ricompare
	# già fuori): si dà per cambiato prima di uscire
	var stuck_home_clothes := not inside and want != _look and (_look == &"pigiama" or _look == &"casa" or _wearing_home_look(def, agent))
	# appena cambiato non si ricambia: chi attraversava la soglia di casa si spogliava e si
	# rivestiva a ogni passaggio (Michele, 18 cambi in 34 ore: diario del 28/12/2026)
	_since_change += CHECK_EVERY
	if _look != &"" and _since_change < MIN_BETWEEN_CHANGES and not stuck_home_clothes:
		return
	if (inside or stuck_home_clothes) and want != _look:
		_since_change = 0.0
		ClothingRules.change_to(def, want, def.id, agent.worn, WorldClothes.wardrobe_of(def.id), GameClock.time.total_hours)
		_look = want
	var key := ",".join(PackedStringArray(agent.worn.items.map(func(i: ItemInstance) -> String: return str(i.uid))))
	if key != _worn_key:
		_worn_key = key
		_wear(ClothingRules.compose(def, agent.worn.items))


## Ha addosso qualcosa dell'abito di casa o del pigiama (e non dell'abito che vuole).
func _wearing_home_look(def: NpcDefinition, agent: AgentState) -> bool:
	var home_items := ClothingRules.set_items(def, &"pigiama") + ClothingRules.set_items(def, &"casa")
	for item in agent.worn.items:
		if home_items.has(item.item_id) and not ClothingRules.set_items(def, &"").has(item.item_id):
			return true
	return false


## `place_id` è casa sua o il suo letto (non la bottega di famiglia: all'osteria di Rosa
## Gigi non si mette il pigiama).
func _house(place_id: StringName, id: StringName) -> bool:
	var p: PlaceInfo = WorldState.places.get(place_id)
	return p != null and (p.has_tag(&"casa") or p.has_tag(&"letto")) and Household.same_home(p.owner_id, id, WorldState.households)


func _wear(d: NpcDefinition) -> void:
	CharacterOutfit.clear(_npc.model)
	_npc.model.apply_appearance(d.skin_color, d.shirt_color, d.pants_color, d.hair_color, d.shoes_color)
	if not CharacterOverride.apply(_npc.model, d.id, _look):
		CharacterOutfit.apply(_npc.model, d)
