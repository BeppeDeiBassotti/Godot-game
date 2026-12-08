class_name DialogueTopic
extends Resource
## Un argomento di conversazione: una domanda del giocatore e le risposte
## dell'NPC, a tre livelli di sincerità (superficie, mezza verità, verità).
## Gli argomenti sono dati (data/dialogue/argomenti/<npc>.tres): per
## aggiungerne uno non serve codice.
##
## Botta e risposta: un argomento con `parent_id` compare come domanda
## successiva solo dopo che l'NPC ha risposto all'argomento padre.
## Sblocchi: `requires_knowledge` elenca cose che il giocatore deve sapere
## (PlayerKnowledge), `teaches_*` quelle che impara dalla risposta.
##
## Quanto l'NPC si apre dipende dall'intesa col giocatore
## (fiducia + metà dell'affetto, vedi DialogueSession.rapport()).

## Come risponde (scheda dell'utente, 08/12/2026; per ora solo Bill, gli altri restano OLD):
##   OLD     come prima: superficie, mezza verità, verità; la bugia, a volte, al posto della verità
##   PLAIN   domanda non scomoda: superficiale, dettagliata, profonda (answer_*), mai una bugia,
##           salvo chi è caotico che ogni tanto dice `lie` per gioco
##   AWKWARD domanda scomoda: al primo gradino chi è disonesto dice `lie`, chi è onesto svia
##           (answer_surface); poi mezza verità, verità
enum Style { OLD, PLAIN, AWKWARD }

@export var id: StringName
## Come risponde: vedi Style.
@export var style: Style = Style.OLD
## Cosa chiede il giocatore. Segnaposto: {npc}.
@export var question: String
## Argomento a cui questo segue (&"" = domanda principale).
@export var parent_id: StringName = &""
## Cose che il giocatore deve sapere perché la domanda compaia.
@export var requires_knowledge: Array[StringName] = []
## Se il giocatore sa già una di queste cose la domanda non compare più.
@export var hidden_by_knowledge: Array[StringName] = []
## Indizi dei segreti (Clue.id, PlayerKnowledge.clues): la domanda compare solo dopo
## averne trovato almeno uno (un alambicco visto in cantina, una lettera letta). Vuoto = sempre.
@export var requires_any_clue: Array[StringName] = []

## La domanda riguarda quello che l'NPC sta facendo: compare (in cima) solo mentre fa una
## di queste azioni. Vuoto = sempre.
@export var during_actions: Array[StringName] = []
## Con `during_actions`: compare anche se il giocatore ha visto da vicino una di queste
## cose (PlayerKnowledge.looked_at, es. &"intagliare@casa_ernesto": il banco da intaglio).
@export var seen_things: Array[StringName] = []

@export_group("Risposte")
## Livello 1: quello che dice a tutti.
@export_multiline var answer_surface: String
@export var min_rapport_surface: float = -100.0
## Livello 2: una mezza verità, a chi gli sta simpatico (vuoto = non c'è).
@export_multiline var answer_half: String
@export var min_rapport_half: float = 20.0
## Livello 3: la verità, solo a chi si fida (vuoto = non c'è).
@export_multiline var answer_truth: String
@export var min_rapport_truth: float = 50.0
## Cosa dice quando non vuole rispondere affatto (vuoto = frase "rifiuto" del frasario).
@export_multiline var refusal: String
## Quando il giocatore richiede una cosa già detta: la versione breve di ogni risposta
## (vuota = ripete la risposta intera), detta dopo "te l'ho già detto" del frasario (RepeatTalk).
@export_multiline var again_surface: String
@export_multiline var again_half: String
@export_multiline var again_truth: String
## Come il giocatore richiede la domanda (varianti; si aggiungono a quelle con un
## prefisso di RepeatTalk.PREFIXES). Segnaposto come in `question`.
@export var question_again: Array[String] = []
@export_group("")

@export_group("Cosa impara il giocatore")
@export var teaches_surface: Array[StringName] = []
@export var teaches_half: Array[StringName] = []
@export var teaches_truth: Array[StringName] = []
@export_group("")

@export_group("Segreti e bugie")
## Il segreto a cui l'argomento si avvicina (&"" = nessuno). Chiederne alza il sospetto.
## Se è suo (o ci è dentro), la mezza verità e la verità sono indizi per il giocatore
## (SecretRules.told); se è di un altro che lui conosce, è la sua testimonianza
## (ClueBook.testimony).
@export var secret_id: StringName = &""
## Sospetto in più a ogni domanda (0..100).
@export var sensitivity: float = 0.0
## Al posto della verità può dire questa bugia (vuoto = non mente mai).
@export_multiline var lie: String
## Cosa "impara" il giocatore dalla bugia (un fatto falso, utile per smascherarla).
@export var lie_teaches: Array[StringName] = []
## La bugia breve quando la richiedi (vuota = ripete la bugia intera).
@export_multiline var lie_again: String
## Quanto spesso mente su questa domanda, in partenza (percento, 0..90): alla probabilità si
## aggiungono il sospetto verso il giocatore e la poca onestà del carattere
## (DialogueSession.lie_chance()). 20 = normale; 0 = mente solo se sospetta o è disonesto.
@export var lie_base: float = 20.0
@export_group("")

@export_group("Effetti")
## Effetto sulla relazione quando l'NPC risponde (gli aumenti rispettano il
## tempo di attesa dell'affetto, le diminuzioni valgono sempre).
@export var affection_delta: float = 0.0
@export var trust_delta: float = 0.0
## Di cosa si parla, per i ricordi e le voci: "il forestiero fa domande su <about>".
@export var about: StringName = &""
@export_group("")


## La risposta da ripetere a chi la richiede: la versione breve se c'è.
func answer_again(level: int, lied: bool = false) -> String:
	if lied and (level == 3 or style != Style.OLD):
		return lie_again if lie_again != "" else lie
	var short: String = ["", again_surface, again_half, again_truth][clampi(level, 0, 3)]
	return short if short != "" else answer(level)


## Il testo del livello `level` (1..3), "" se manca.
func answer(level: int) -> String:
	match level:
		1: return answer_surface
		2: return answer_half
		3: return answer_truth
	return ""


## Il livello più alto che l'NPC concede con questa intesa (0 = nessuno).
func level_for(rapport: float) -> int:
	if answer_truth != "" and rapport >= min_rapport_truth:
		return 3
	if answer_half != "" and rapport >= min_rapport_half:
		return 2
	if answer_surface != "" and rapport >= min_rapport_surface:
		return 1
	return 0


func teaches(level: int) -> Array[StringName]:
	match level:
		1: return teaches_surface
		2: return teaches_half
		3: return teaches_truth
	return []
