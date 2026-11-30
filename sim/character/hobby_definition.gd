class_name HobbyDefinition
extends Resource
## Un passatempo che un abitante può scegliersi nel tempo libero (catalogo in
## data/hobbies/catalogo.tres, scritto da tools/build_hobbies.gd). Dice cosa si fa
## (un'NpcAction modello) e a quale carattere piace: HobbyChooser fa i conti.
## È un modello condiviso: non si modifica a runtime.

@export var id: StringName
@export var label: String
## L'attività. Se `at_home`, il luogo diventa la casa di chi lo sceglie.
@export var action: NpcAction
@export var at_home: bool = false
## Quanto piace secondo gli assi: asse -> peso (-1..1). Conta lo scarto da 50.
@export var axes: Dictionary = {}
## Tratti che lo rendono attraente (+1 ciascuno) o sgradito (-1 ciascuno).
@export var good_traits: Array[StringName] = []
@export var bad_traits: Array[StringName] = []
## Valori: valore -> peso (-1..1). Conta lo scarto da 50.
@export var values: Dictionary = {}
