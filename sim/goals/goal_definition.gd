class_name GoalDefinition
extends Resource
## Il modello di un obiettivo a medio termine: qualcosa che un NPC vuole ottenere in
## giorni o settimane ("legna per l'inverno", "imparare a suonare la chitarra"),
## spezzato in passi in ordine. Vedi docs/schede/06_obiettivi.md.
##
## Tre orizzonti: il breve termine sono bisogni e voglie del momento (Utility AI e
## agenda), il medio è questo, il lungo è lo scopo di vita (NpcDefinition.life_goal,
## per ora solo raccontato).

@export var id: StringName
## Come si legge in F3 e nelle frasi: "Legna per l'inverno".
@export var label: String
@export var steps: Array[GoalStep] = []
## Giorni a disposizione dalla nascita; oltre, l'obiettivo fallisce. 0 = senza scadenza.
@export var deadline_days: int = 7
## Quanto ci tiene (0..1): passa alle voci d'agenda dei suoi passi.
@export_range(0, 1) var importance: float = 0.5
## Punti di umore quando riesce o quando fallisce.
@export var reward_mood: float = 15.0
@export var fail_mood: float = -18.0
## Se vero l'NPC se lo dà da solo all'inizio della partita (gli inneschi veri: PR O3).
@export var starts_active: bool = false
## Se da 0 a 6, rinasce da solo ogni settimana in quel giorno (0 = lunedì): la cena
## speciale del sabato si prepara dal venerdì. -1 = mai (gli altri inneschi: PR O3).
@export_range(-1, 6) var repeat_weekday: int = -1


static func create(p_id: StringName, p_label: String, p_steps: Array[GoalStep], p_deadline_days: int = 7, p_importance: float = 0.5) -> GoalDefinition:
	var g := GoalDefinition.new()
	g.id = p_id
	g.label = p_label
	g.steps = p_steps
	g.deadline_days = p_deadline_days
	g.importance = p_importance
	return g
