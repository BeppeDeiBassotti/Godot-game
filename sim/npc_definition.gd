class_name NpcDefinition
extends Resource
## Scheda di un NPC, modificabile nell'editor (data/npcs/*.tres).
## È un "modello": NpcMind.from_definition() ne fa una copia viva.

@export var id: StringName
@export var display_name: String
@export var age: int
@export_multiline var description: String
@export var personality: Personality
## Il luogo di casa (preferito per bere, lavarsi, dormire).
@export var home_place: StringName
@export var needs: Array[Need] = []
@export var actions: Array[NpcAction] = []
@export var secrets: Array[Secret] = []
## Relazioni iniziali: altro_id -> Vector2(affetto, fiducia).
@export var initial_relationships: Dictionary = {}
## Frasi dell'NPC. Se vuoto usa solo il frasario comune (data/dialogue/base_phrases.tres).
@export var phrase_book: PhraseBook
