class_name NpcDefinition
extends Resource
## Scheda di un NPC, modificabile nell'editor (data/npcs/*.tres).
## È un "modello": NpcMind.from_definition() ne fa una copia viva.

@export var id: StringName
@export var display_name: String
@export var age: int
@export_multiline var description: String
@export var personality: Personality
@export var needs: Array[Need] = []
@export var actions: Array[NpcAction] = []
@export var secrets: Array[Secret] = []
## Relazioni iniziali: altro_id -> Vector2(affetto, fiducia).
@export var initial_relationships: Dictionary = {}
