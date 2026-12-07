class_name RepeatTalk
extends RefCounted
## Le domande richieste: quando il giocatore torna su una cosa che l'abitante gli ha già
## detto, la riga del menu non è più identica ("Stavo pensando… Sai di formaggio, Bill.")
## e l'abitante risponde con il suo "te l'ho già detto" (frasario, situazione `gia_detto`)
## seguito dalla versione breve della risposta (DialogueTopic.answer_again()). Poi, se
## insiste, "ripetuto", "insistenza" e "basta" come sempre (DialogueSession.ask_topic()).

## I modi di richiedere una domanda qualsiasi: prefisso + la domanda com'è scritta.
const PREFIXES: Array[String] = [
	"Stavo pensando… ",
	"Torno su una cosa… ",
	"Scusa, di nuovo… ",
	"Non mi ricordo bene… ",
	"Ancora una cosa… ",
]


## La domanda già fatta come la dice il giocatore la volta dopo. Sceglie tra le varianti
## scritte per l'argomento e i prefissi, sempre la stessa finché non la richiede di nuovo
## (`asks` = quante volte l'ha già chiesta), così il menu non cambia sotto gli occhi.
static func question(t: DialogueTopic, asks: int) -> String:
	var pool: Array[String] = []
	pool.append_array(t.question_again)
	for p in PREFIXES:
		pool.append(p + t.question)
	return pool[posmod(hash(String(t.id)) + asks, pool.size())]


## L'abitante ha già risposto a questo argomento (in questa o in un'altra conversazione)?
static func answered(mind: NpcMind, t: DialogueTopic) -> bool:
	return int((mind.topic_progress.get(t.id, {}) as Dictionary).get("level", 0)) > 0
