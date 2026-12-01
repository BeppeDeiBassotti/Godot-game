class_name DialogueChoice
extends Resource
## Una risposta che il giocatore può scegliere nella finestra di dialogo.
## Le scelte sono dati (data/dialogue/scelte_base.tres): per aggiungerne una
## non serve codice. L'NPC risponde con una frase del frasario della
## situazione `reply_situation`, scelta come sempre per umore, affetto, ora e personalità.

## Quando la scelta compare, rispetto all'NPC occupato (es. mentre dorme).
enum When { FREE, BUSY, ALWAYS }

## Come l'NPC risponde.
## FRASE: una frase della situazione `reply_situation`.
## STATO: si lamenta del bisogno più basso se va male, altrimenti usa `reply_situation`.
## VOCE: racconta uno dei ricordi più interessanti (frasi della situazione &"voce",
##       con il segnaposto {voce}); se non vuole o non sa niente usa `reply_situation`.
enum Reply { FRASE, STATO, VOCE }

@export var id: StringName
## Cosa dice il giocatore. Segnaposto: {npc}.
@export var text: String
@export var reply_situation: StringName = &"chiacchiera"
@export var reply: Reply = Reply.FRASE
@export var when: When = When.FREE
## Chiude il dialogo dopo la risposta dell'NPC.
@export var ends_dialogue: bool = false
## Si può scegliere una sola volta per conversazione.
@export var once_per_conversation: bool = true
## Affetto dell'NPC verso il giocatore richiesto per vedere la scelta (-100..100).
@export_range(-100, 100) var min_affection: float = -100.0
@export_range(-100, 100) var max_affection: float = 100.0
## Effetto sulla relazione. Gli aumenti rispettano il tempo di attesa
## (PlayerTalk.AFFECTION_COOLDOWN_HOURS), le diminuzioni valgono sempre.
@export var affection_delta: float = 0.0
@export var trust_delta: float = 0.0
## Se non vuoto, l'NPC ricorda il fatto "giocatore <verbo> NPC" (es. &"insulted")
## e potrà raccontarlo in giro come voce.
@export var fact_verb: StringName = &""
@export_range(-100, 100) var fact_weight: float = 0.0


func is_available(mind: NpcMind, busy: bool) -> bool:
	if when == When.FREE and busy:
		return false
	if when == When.BUSY and not busy:
		return false
	# la stima (affetto + ricordi freschi), come ogni scelta che dipende dal rapporto
	var affection := mind.regard_for(AgentState.PLAYER_ID)
	return affection >= min_affection and affection <= max_affection
