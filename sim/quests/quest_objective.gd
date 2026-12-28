class_name QuestObjective
extends Resource
## Un passo di una missione (QuestDefinition): cosa deve aver fatto il giocatore. Dati,
## non codice: un tipo di passo nuovo è una voce di Kind e un caso in QuestRules.is_done().

enum Kind {
	KNOW_FACT,   ## il giocatore sa il fatto `fact_id` (PlayerKnowledge: "oggetto_<id>" per una cosa presa in mano)
	HAVE_ITEMS,  ## ha addosso almeno `count` oggetti tra i tipi `item_ids`
	HAVE_PERMIT, ## ha il patentino del Comune in corso di validità (OrdinanceBook)
	DELIVER,     ## torna da chi gli ha dato la missione (si chiude nel dialogo, QuestTalk)
	WHEN,        ## valgono le condizioni `when` (SceneGate: un indizio trovato, quanto sa di un segreto, una scena finita)
	DECIDE,      ## la scelta finale: non è mai fatto da solo, lo chiude uno dei finali (QuestEnding)
}

@export var id: StringName
@export var kind: Kind = Kind.KNOW_FACT
## La riga nel menu delle missioni (M).
@export var text: String
## Un consiglio sotto la riga, finché il passo non è fatto ("" = niente).
@export var hint: String
## Facoltativo: la missione si chiude anche senza (il patentino: senza si rischia la multa).
@export var optional: bool = false
@export var fact_id: StringName = &""
@export var item_ids: Array[StringName] = []
@export var count: int = 1
## Per HAVE_ITEMS: gli oggetti con questo tag ma non tra `item_ids` sono quelli sbagliati
## (un porcino malefico al posto di un porcino): chi ha dato la missione li riconosce.
@export var decoy_tag: StringName = &""
## Per WHEN: le condizioni, lette sui valori di QuestFacts (senza un abitante: solo
## quello che riguarda il giocatore).
@export var when: Array[SceneGate] = []
