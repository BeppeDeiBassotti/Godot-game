class_name DialogueLine
extends Resource
## Una frase che un NPC può dire, con le condizioni per poterla dire.
## Le frasi sono dati (data/dialogue/*.tres): per aggiungerne una non serve codice.
##
## Segnaposto nel testo: {saluto} (Buongiorno/Buonasera/... secondo l'ora),
## {npc} (nome dell'NPC), {azione} (cosa sta facendo: "bere", "messa del mattino"),
## {sto} (la frase intera: "sto bevendo", "ho da fare: messa del mattino").

## Situazioni: &"saluto", &"chiacchiera", &"lamentela", &"occupato" e quelle
## delle risposte nel dialogo (&"come_va", &"cosa_fai", &"voce", &"niente_voci",
## &"confidenza", &"offeso", &"congedo": vedi data/dialogue/scelte_base.tres).
@export var situation: StringName = &"saluto"
@export_multiline var text: String
## Solo per questo NPC (&"" = vale per tutti).
@export var npc_id: StringName = &""
## Solo mentre l'NPC fa questa azione (&"" = qualsiasi).
@export var action_id: StringName = &""
## Per le lamentele: il bisogno di cui si lamenta. Per le leve sui segreti e le denunce
## (SecretTalk): il segreto di cui si parla.
@export var need_id: StringName = &""
## Affetto dell'NPC verso il giocatore (-100..100).
@export_range(-100, 100) var min_affection: float = -100.0
@export_range(-100, 100) var max_affection: float = 100.0
## Soddisfazione (umore) dell'NPC (0..100).
@export_range(0, 100) var min_satisfaction: float = 0.0
@export_range(0, 100) var max_satisfaction: float = 100.0
## Fascia oraria (se to_hour < from_hour scavalca la mezzanotte).
@export_range(0, 24) var from_hour: float = 0.0
@export_range(0, 24) var to_hour: float = 24.0
## Requisito di personalità (es. &"sociability" tra 0 e 35 = solo i musoni).
@export var personality_axis: StringName = &""
@export_range(0, 100) var min_axis: float = 0.0
@export_range(0, 100) var max_axis: float = 100.0
## Solo se l'NPC ricorda che il giocatore gli ha fatto questo (es. &"insulted"):
## un ricordo "player <verbo> <npc>" nella sua memoria.
@export var remembers_verb: StringName = &""
## Per le opinioni ("Cosa pensa di Rosa?"): la persona di cui si parla.
## &"" = chiunque; altrimenti solo per lei (es. Ernesto su &"giulia").
@export var about_id: StringName = &""
## Affetto e fiducia dell'NPC verso la persona di cui si parla (-100..100).
@export_range(-100, 100) var min_about_affection: float = -100.0
@export_range(-100, 100) var max_about_affection: float = 100.0
@export_range(-100, 100) var min_about_trust: float = -100.0
@export_range(-100, 100) var max_about_trust: float = 100.0
## Solo quando l'NPC ha questo ruolo adesso (RoleRules: &"lavoro", &"casa",
## &"ospite", &"fuori"; &"" = sempre). "Un bicchiere?" di Rosa vale solo al lavoro.
@export var role: StringName = &""
## Vale solo in questo stato d'animo forte (MoodRules.state(): per ora &"scosso", le ore
## dopo uno spavento). &"" = in ogni stato.
@export var mood_state: StringName = &""
@export var weight: float = 1.0


func matches(situation_id: StringName, mind: NpcMind, hour: float, about_need: StringName, about_person: StringName = &"", state: StringName = &"") -> bool:
	if situation != situation_id:
		return false
	if mood_state != &"" and mood_state != state:
		return false
	if npc_id != &"" and npc_id != mind.npc_id:
		return false
	if action_id != &"" and (mind.current == null or mind.current.id != action_id):
		return false
	if need_id != &"" and need_id != about_need:
		return false
	# soglie sulla stima (affetto + ricordi freschi), come le altre scelte sui rapporti
	var affection := mind.regard_for(AgentState.PLAYER_ID)
	if affection < min_affection or affection > max_affection:
		return false
	if mind.satisfaction < min_satisfaction or mind.satisfaction > max_satisfaction:
		return false
	if not _in_hours(hour):
		return false
	if about_id != &"" and about_id != about_person:
		return false
	if about_person != &"":
		var a := mind.regard_for(about_person)
		var t := mind.trust_for(about_person)
		if a < min_about_affection or a > max_about_affection or t < min_about_trust or t > max_about_trust:
			return false
	if role != &"" and role != mind.role:
		return false
	if remembers_verb != &"" and not mind.memory.knows(remembered_key(mind)):
		return false
	if personality_axis != &"":
		var v := mind.personality.get_axis(personality_axis)
		if v < min_axis or v > max_axis:
			return false
	return true


## Una frase "scura": scritta per chi è scosso, giù di morale o ce l'ha con il giocatore.
## Quando una frase scura va bene, quelle di tutti i giorni tacciono (PhraseBook.narrow()).
func is_dark() -> bool:
	return mood_state != &"" or max_satisfaction < 100.0 or max_affection < 100.0


## Una frase da giornata buona (@alta).
func is_bright() -> bool:
	return min_satisfaction > 0.0


## Le frasi più specifiche (per un NPC, un umore, un'ora) vincono su quelle generiche.
func effective_weight() -> float:
	var specificity := 0
	if npc_id != &"": specificity += 2
	if action_id != &"": specificity += 1
	if min_affection > -100.0 or max_affection < 100.0: specificity += 1
	if min_satisfaction > 0.0 or max_satisfaction < 100.0: specificity += 1
	if from_hour > 0.0 or to_hour < 24.0: specificity += 1
	if personality_axis != &"": specificity += 1
	if remembers_verb != &"": specificity += 3
	if role != &"": specificity += 2
	if mood_state != &"": specificity += 2
	if about_id != &"": specificity += 3
	if min_about_affection > -100.0 or max_about_affection < 100.0: specificity += 1
	if min_about_trust > -100.0 or max_about_trust < 100.0: specificity += 1
	return weight * (1.0 + specificity)


## Chiave del ricordo richiesto da `remembers_verb` (vedi Memory.key()).
func remembered_key(mind: NpcMind) -> String:
	return "%s|%s|%s" % [AgentState.PLAYER_ID, remembers_verb, mind.npc_id]


func _in_hours(hour: float) -> bool:
	var h := fposmod(hour, 24.0)
	if from_hour <= to_hour:
		return h >= from_hour and h < to_hour
	return h >= from_hour or h < to_hour
