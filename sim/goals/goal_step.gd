class_name GoalStep
extends Resource
## Un passo di un obiettivo: "far legna nel bosco per due ore". È un modello (sta in
## GoalDefinition.steps); quando è pronto diventa una voce dell'agenda dell'NPC.

## Come si legge in agenda e in F3: "Far legna nel bosco".
@export var label: String
## L'azione da fare (NpcAction.id tra quelle dell'NPC).
@export var action_id: StringName
## Ore da dedicarci in tutto; si possono fare in più volte.
@export var hours: float = 1.0
## Quante ore al massimo in una volta sola (una voce d'agenda).
@export var session_hours: float = 1.5
## Fascia del giorno in cui si può fare.
@export_range(0, 24) var from_hour: float = 8.0
@export_range(0, 24) var to_hour: float = 19.0
## Giorni in cui si può fare (0 = lunedì). Vuoto = tutti.
@export var days: Array[int] = []
## Se non vuoto, serve averne addosso almeno `needs_count` per cominciare.
@export var needs_item: StringName = &""
@export var needs_count: int = 1
## Se vero, finito il passo quello che serviva viene usato e sparisce (la legna spaccata).
@export var uses_up: bool = false
## Cosa si ritrova in tasca finito il passo (la legna dal bosco, i chiodi dal fabbro).
@export var gives_item: ItemDefinition
@export var gives_count: int = 1
## Al massimo una volta al giorno: tre ore di legna diventano tre giorni di fila.
@export var once_a_day: bool = false
## Se vero il passo si fa a casa della persona di cui parla l'obiettivo (Goal.about).
@export var at_about_home: bool = false
## Se non vuoto il passo si fa in questo luogo (place_id), qualunque luogo l'azione
## sceglierebbe da sé: dare una mano a casa del giocatore (RenovationHelp).
@export var at_place: StringName = &""
## Cosa fare al suo posto quando manca quello che serve (comprare, cercare, chiedere).
@export var fallback: GoalStep


func allowed_on(weekday: int) -> bool:
	return days.is_empty() or days.has(weekday)


static func create(p_label: String, p_action: StringName, p_hours: float, p_from: float = 8.0, p_to: float = 19.0, p_session: float = 1.5) -> GoalStep:
	var s := GoalStep.new()
	s.label = p_label
	s.action_id = p_action
	s.hours = p_hours
	s.from_hour = p_from
	s.to_hour = p_to
	s.session_hours = p_session
	return s
