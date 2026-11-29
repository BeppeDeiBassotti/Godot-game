class_name NpcMind
extends RefCounted
## Il cervello di un NPC: bisogni + memoria + relazioni + decisione (Utility AI).
## Non conosce nodi né scene: si testa da solo (vedi tests/unit/).
## Il corpo (actors/npc/npc.gd) legge `current` e lo esegue.

signal action_changed(action: NpcAction)
## Emesso da TalkAction: RumorBus lo usa per far passare le voci.
signal talked_with(other_id: StringName)

## Ore di gioco oltre la durata dopo cui un'azione viene abbandonata (es. NPC bloccato).
const GIVE_UP_EXTRA_HOURS := 3.0

var npc_id: StringName
var display_name: String
var personality: Personality
var needs: Dictionary = {}           # StringName -> Need
var memory := MemoryStore.new()
var relationships: Dictionary = {}   # StringName -> Relationship
var actions: Array[NpcAction] = []
var secrets: Array[Secret] = []

var current: NpcAction
var current_elapsed: float = 0.0     # ore passate sul posto
var current_total: float = 0.0       # ore dall'inizio, viaggio compreso
## Ultimi punteggi calcolati (per la modalità debug).
var last_scores: Dictionary = {}     # StringName -> float


## Crea una mente viva da una scheda. Duplica le risorse: due NPC non
## condividono mai lo stesso Need.
static func from_definition(def: NpcDefinition) -> NpcMind:
	var mind := NpcMind.new()
	mind.npc_id = def.id
	mind.display_name = def.display_name
	mind.personality = def.personality.duplicate() if def.personality else Personality.new()
	for n in def.needs:
		var copy: Need = n.duplicate()
		mind.needs[copy.id] = copy
	mind.actions = def.actions.duplicate()
	for s in def.secrets:
		mind.secrets.append(s.duplicate())
	for other: Variant in def.initial_relationships:
		var v: Vector2 = def.initial_relationships[other]
		mind.relationships[StringName(other)] = Relationship.create(v.x, v.y)
	return mind


func relationship_with(other_id: StringName) -> Relationship:
	if not relationships.has(other_id):
		relationships[other_id] = Relationship.create(0.0, 0.0)
	return relationships[other_id]


## Un "tick cognitivo": percepire/ricordare/valutare/scegliere/agire.
func tick(delta_hours: float, ctx: WorldContext) -> void:
	for n: Need in needs.values():
		n.decay(delta_hours, personality)
	memory.decay(delta_hours)
	for r: Relationship in relationships.values():
		r.drift_to_baseline(delta_hours)

	if current != null:
		current_total += delta_hours
		if ctx.is_at(npc_id, current.target_place):
			current_elapsed += delta_hours
			current.perform(self, delta_hours, ctx)

	if _current_is_finished():
		_set_current(choose_action(ctx))


func _current_is_finished() -> bool:
	if current == null:
		return true
	return current_elapsed >= current.duration_hours \
		or current_total >= current.duration_hours + GIVE_UP_EXTRA_HOURS


func _set_current(action: NpcAction) -> void:
	current = action
	current_elapsed = 0.0
	current_total = 0.0
	action_changed.emit(action)


## Punteggia tutte le azioni e sceglie con estrazione pesata tra le prime 3.
func choose_action(ctx: WorldContext) -> NpcAction:
	var scored: Array = []
	last_scores.clear()
	for a in actions:
		var s := a.score(self, ctx)
		last_scores[a.id] = s
		if s > 0.0:
			scored.append([s, a])
	if scored.is_empty():
		return null
	scored.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	return _weighted_pick(scored.slice(0, 3), ctx.rng)


static func _weighted_pick(candidates: Array, rng: RandomNumberGenerator) -> NpcAction:
	var total := 0.0
	for c in candidates:
		total += c[0]
	var roll := rng.randf() * total
	for c in candidates:
		roll -= c[0]
		if roll <= 0.0:
			return c[1]
	return candidates[-1][1]
