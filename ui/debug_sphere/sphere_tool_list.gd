class_name SphereToolList
extends RefCounted
## Le descrizioni degli strumenti della sfera onnisciente per l'API di Claude (formato
## "tools" dei Messages). Solo dati: il codice che li esegue è in SphereTools.

## Le descrizioni degli strumenti per l'API (formato "tools" dei Messages).
const DEFINITIONS := [
	{
		"name": "panoramica",
		"description": "Lo stato del paese adesso: giorno, ora, stagione, meteo, polso del paese (regista), morti, legge, debiti, abitanti bloccati sul cammino, e una riga per ogni abitante (dove è, cosa fa, umore, distanza dal giocatore). Usalo per primo se non sai da dove partire.",
		"input_schema": {"type": "object", "properties": {}, "additionalProperties": false},
	},
	{
		"name": "scheda_abitante",
		"description": "La scheda completa di un abitante: cosa fa e perché (punteggi delle azioni), agenda, obiettivi, intenzioni, legami, carattere, umore e umore forte (es. terrorizzato), bisogni, cosa pensa del giocatore e degli altri, quanto percepisce il giocatore, segreti, posizione. Accetta l'id (es. ernesto) o il nome.",
		"input_schema": {"type": "object", "properties": {"chi": {"type": "string", "description": "id o nome dell'abitante"}}, "required": ["chi"], "additionalProperties": false},
	},
	{
		"name": "ricordi_abitante",
		"description": "I ricordi di un abitante, dai più importanti: cosa ha visto o sentito, da chi l'ha saputo, quando, dove, quanto pesa (emotional_weight -100..100), se è vero. Filtra con 'cerca' (una parola, es. il nome di una persona, un luogo, 'furto').",
		"input_schema": {"type": "object", "properties": {"chi": {"type": "string"}, "cerca": {"type": "string", "description": "parola da cercare nei ricordi (facoltativa)"}}, "required": ["chi"], "additionalProperties": false},
	},
	{
		"name": "registro",
		"description": "Il registro di gioco: le ultime voci (errori, avvisi, abitanti bloccati, decisioni dell'IA, cosa vede e sente ognuno, voci che passano di bocca in bocca, eventi). Filtra per abitante ('chi'), per tipo (errore, avviso, blocco, ia, lento, nota, evento, azione, ora, vede, sente, voci) e per parola ('cerca').",
		"input_schema": {"type": "object", "properties": {
			"chi": {"type": "string", "description": "id o nome dell'abitante (facoltativo)"},
			"tipo": {"type": "string", "description": "tipo di voce (facoltativo)"},
			"cerca": {"type": "string", "description": "parola da cercare (facoltativa)"},
			"quante": {"type": "integer", "description": "quante voci al massimo, dalle più recenti (predefinito 60)"},
		}, "additionalProperties": false},
	},
	{
		"name": "animali",
		"description": "Gli animali: quelli con un nome e un padrone (Otto il cane di Ottavio, la Contessa maiale di Ernesto, Bianchina capra di Tóni, Ginevra capra di Ottavio, il cavallo...) e quelli senza nome (gatto, mucche, capre, pecore, lepri, cinghiali). Per ognuno: specie, padrone, vivo o morto, chi l'ha ucciso se si sa, se il padrone lo sa, se manca, cosa sta facendo, salute, posizione e distanza dal giocatore. Usalo per ogni domanda su un animale o una 'bestia'.",
		"input_schema": {"type": "object", "properties": {"cerca": {"type": "string", "description": "nome, specie o padrone (facoltativo)"}}, "additionalProperties": false},
	},
	{
		"name": "giocatore",
		"description": "Il giocatore: dove è, salute, bisogni, soldi, inventario, cosa ha in mano, e per ogni abitante quanto lo sta percependo, se lo vede adesso, se è ostile.",
		"input_schema": {"type": "object", "properties": {}, "additionalProperties": false},
	},
]
