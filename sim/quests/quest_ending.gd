class_name QuestEnding
extends Resource
## Un modo di finire una missione (QuestDefinition.endings). Una missione con i finali
## non si "consegna": si chiude in uno dei modi scritti qui, e ognuno lascia qualcosa nel
## paese. Due tipi:
## - con `npc`: è una riga del giocatore nel dialogo con quell'abitante (`label`), che
##   compare quando valgono le condizioni `when`; lui risponde `line`.
## - senza `npc`: si chiude da sola quando le condizioni valgono (per esempio una scena
##   scritta a mano è finita in un certo modo: SceneGate.ENDING).
## Le conseguenze (`effects`) sono le stesse richieste delle scene (SceneEffect): le
## esegue il paese passando dalle porte che ci sono già (WorldQuests, R6).

@export var id: StringName
## Il nome del finale nel menu delle missioni ("La guerra della posta").
@export var title: String
## Con chi si chiude parlando (&"" = da sola).
@export var npc: StringName = &""
## La riga del giocatore.
@export var label: String
## Quando la riga compare (o, senza `npc`, quando la missione si chiude da sola).
@export var when: Array[SceneGate] = []
## La battuta di ripiego di chi ascolta (situazione "missione_<id>_fine_<finale>").
@export_multiline var line: String
## Com'è andata, per il menu delle missioni.
@export_multiline var epilogue: String
@export var effects: Array[SceneEffect] = []


func is_open(values: Dictionary) -> bool:
	return SceneGate.all_hold(when, values)


## Le richieste da eseguire (come SceneRun.requests).
func requests() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in effects:
		if e != null:
			out.append(e.to_request())
	return out
