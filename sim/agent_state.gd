class_name AgentState
extends RefCounted
## La parte comune a giocatore e NPC nella simulazione (vedi docs/ARCHITETTURA.md, R1 e R2):
## chi è e cosa porta con sé. Vive in sim/ ed è registrata in WorldState,
## così la mente dell'NPC la vede e il salvataggio la trova. Il corpo
## (Character) tiene solo un riferimento.
## TODO(milestone 2): spostare qui anche needs e satisfaction da NpcMind,
## quando il giocatore avrà i suoi bisogni.

## Id del giocatore: usare sempre questa costante invece di scrivere &"player".
const PLAYER_ID := &"player"

## &"player", &"ernesto", ...
var id: StringName
var inventory: Inventory


static func create(p_id: StringName, max_weight: float = 20.0, max_slots: int = 12) -> AgentState:
	var a := AgentState.new()
	a.id = p_id
	a.inventory = Inventory.create(p_id, max_weight, max_slots)
	return a
