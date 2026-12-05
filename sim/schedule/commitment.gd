class_name Commitment
extends Resource
## Un impegno fisso nella giornata di un NPC: "alle 7 la stalla", "giovedì alle 21
## le carte". È un modello (sta in NpcDefinition.schedule): lo stato vivo di ogni
## giorno lo tiene l'Agenda della mente.
##
## Un impegno è una promessa, non un copione: spinge forte verso la sua azione
## nella sua finestra, ma un bisogno urgente o un imprevisto possono vincere.
## Rispettarlo o saltarlo pesa sull'umore (vedi Agenda.resolve()).

@export var id: StringName
## Come si legge nell'agenda (pannello F3): "Mungitura", "Messa".
@export var label: String
## L'azione da fare (NpcAction.id tra quelle dell'NPC).
@export var action_id: StringName
## Altre azioni che valgono lo stesso (pranzo: a casa oppure all'osteria).
@export var alternatives: Array[StringName] = []
## Giorni in cui vale (0 = lunedì ... 6 = domenica). Vuoto = tutti i giorni.
@export var days: Array[int] = []
## Ora d'inizio (0..24).
@export_range(0, 24) var start_hour: float = 8.0
## Quante ore dovrebbe dedicarci.
@export var duration_hours: float = 1.0
## Entro quante ore dall'inizio è ancora puntuale.
@export var tolerance_hours: float = 0.5
## Quanto ci tiene (0..1): forza della spinta e peso sull'umore.
@export_range(0, 1) var importance: float = 0.5
## Attività nascosta (scheda 18): il segreto a cui appartiene (&"" = impegno normale) e
## l'azione che dice di fare al suo posto. Le regole stanno in CovertRules. L'etichetta
## (`label`) di un impegno nascosto è quella che lui direbbe ("Due passi"): è la sola
## che finisce nelle battute.
@export var covert_secret: StringName = &""
@export var cover_action: StringName = &""


func applies_on(weekday: int) -> bool:
	return days.is_empty() or days.has(weekday)


static func create(p_id: StringName, p_label: String, p_action: StringName, p_start: float, p_duration: float, p_importance: float = 0.5, p_days: Array[int] = [], p_tolerance: float = 0.5, p_alternatives: Array[StringName] = []) -> Commitment:
	var c := Commitment.new()
	c.id = p_id
	c.label = p_label
	c.action_id = p_action
	c.start_hour = p_start
	c.duration_hours = p_duration
	c.importance = p_importance
	c.days = p_days
	c.tolerance_hours = p_tolerance
	c.alternatives = p_alternatives
	return c


## Tutte le azioni che contano per questo impegno, la principale per prima.
func action_ids() -> Array[StringName]:
	var ids: Array[StringName] = [action_id]
	ids.append_array(alternatives)
	return ids
