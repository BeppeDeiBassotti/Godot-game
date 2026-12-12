class_name NpcLook
extends RefCounted
## Fa cambiare abito a un abitante secondo quello che fa (OutfitRules): pigiama, lavoro,
## grembiule per intagliare. Guarda due volte al secondo, non a ogni passo.

const CHECK_EVERY := 0.5

var _npc: Npc
var _look: StringName = &""
var _left := 0.0


func _init(npc: Npc) -> void:
	_npc = npc


func update(delta: float) -> void:
	var def := _npc.definition
	if def == null or def.looks.is_empty() or _npc.model == null:
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = CHECK_EVERY
	var home := _npc.mind.current_target == def.home_place and def.home_place != &"" and _npc.mind.current_target == WorldState.place_at(_npc.global_position, 4.0, def.home_place)
	var want := OutfitRules.look_for_def(def, _npc.activity, GameClock.time.hour(), home)
	if want != _look:
		_look = want
		_wear(def.with_look(want))


func _wear(d: NpcDefinition) -> void:
	CharacterOutfit.clear(_npc.model)
	_npc.model.apply_appearance(d.skin_color, d.shirt_color, d.pants_color, d.hair_color, d.shoes_color)
	if not CharacterOverride.apply(_npc.model, d.id, _look):
		CharacterOutfit.apply(_npc.model, d)
