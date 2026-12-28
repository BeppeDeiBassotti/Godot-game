class_name QuestDefinition
extends Resource
## Una missione: chi la dà, quando la offre, i passi, la ricompensa e le battute di
## ripiego. Dati in data/missioni/<id>.tres, generati da tools/build_quests.gd; lo stato
## (presa, finita) sta in QuestLog. Le regole sono in QuestRules, il dialogo in QuestTalk.

@export var id: StringName
@export var title: String
## Chi la dà (id dell'abitante).
@export var giver: StringName
## Due righe per il menu delle missioni: cosa ti ha chiesto e perché.
@export_multiline var summary: String
## L'affetto per il giocatore (-100..100, il numero "con te" della finestra del Tab) che
## serve perché te la proponga.
@export var min_affection: float = 5.0
## La riga del dialogo con cui il giocatore chiede se c'è da fare qualcosa.
@export var ask_label: String = "Ti serve una mano?"
## La riga per tornare a parlarne quando è in corso.
@export var turn_in_label: String = "Per quella cosa…"
@export var objectives: Array[QuestObjective] = []
## Ricompensa: tipo d'oggetto -> quanti; euro.
@export var reward_items: Dictionary = {}
@export var reward_money: int = 0
## La ricompensa a parole, per il menu ("una toma intera").
@export var reward_text: String
## Affetto in più quando la chiudi (oltre alla ricompensa), e peso del ricordo.
@export var reward_affection: float = 8.0
@export var memory_weight: float = 6.0
## I modi di finirla (QuestEnding). Vuoto = una missione "a consegna", come i porcini:
## si chiude portando le cose a chi l'ha data.
@export var endings: Array[QuestEnding] = []
## Oltre all'affetto: le condizioni perché chi la dà te la proponga (SceneGate sui
## valori del dialogo: un segno, un'ora, un posto).
@export var offer_when: Array[SceneGate] = []
## La propone solo dopo che hai finito quest'altra missione (&"" = subito).
@export var after: StringName = &""
## Le battute di ripiego per i momenti di QuestTalk.MOMENTS (le varianti per abitante
## stanno nel suo frasario, situazione "missione_<id>_<momento>").
@export var lines: Dictionary = {}


## Il passo `id`, o null.
func objective(objective_id: StringName) -> QuestObjective:
	for o in objectives:
		if o.id == objective_id:
			return o
	return null


## Il passo da consegnare (DELIVER), o null.
func delivery() -> QuestObjective:
	for o in objectives:
		if o.kind == QuestObjective.Kind.DELIVER:
			return o
	return null


## Il primo passo con gli oggetti da portare (quello che si consegna), o null.
func items_objective() -> QuestObjective:
	for o in objectives:
		if o.kind == QuestObjective.Kind.HAVE_ITEMS:
			return o
	return null


func ending(ending_id: StringName) -> QuestEnding:
	for e in endings:
		if e != null and e.id == ending_id:
			return e
	return null
