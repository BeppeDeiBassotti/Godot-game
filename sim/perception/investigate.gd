class_name Investigate
extends RefCounted
## Dopo il riflesso, la curiosità (scheda 25, R3): chi ha sentito un rumore che non torna,
## o ha visto uno finire a terra, va a vedere? Come in un paese vero non ci vanno tutti:
## **uno va, gli altri restano a guardare** da dove sono. Regole pure; la strada la fa il
## corpo (actors/npc/npc_investigate.gd). Per i pericoli veri (spari, esplosioni) qui non
## si decide niente: lì comandano il terrore e la fuga.

enum Role { NONE, WATCH, GO }

## Gli stimoli per cui qualcuno va a vedere, quanti al massimo, e cosa dice arrivando.
const CHECKS := {
	&"a_terra": {"max": 2, "arrive": &"controllo_a_terra"},
	&"guaito": {"max": 1, "arrive": &"controllo_guaito"},  # una bestia che si lamenta
}
## Un rumore qualunque (scasso, vetro rotto, uno stimolo senza riga in Reflex.KINDS).
const NOISE := {"max": 1, "arrive": &"controllo_niente"}
## Per questi non si muove nessuno: si guarda e basta, o si scappa. Una porta che si
## apre o si chiude non è un mistero: chi andava a vederla restava piantato sulla soglia,
## la porta si richiudeva, rifaceva rumore e si ricominciava (12/12/2026, "si buggano
## sulle porte").
const NEVER: Array[StringName] = [&"sparo", &"esplosione", &"caduta", &"campana", &"porta"]

## Oltre questi metri nessuno si scomoda.
const MAX_DISTANCE := 25.0
## Fegato da cui uno va di persona, e curiosità da cui ci va anche con poco fegato
## (gli stessi numeri di Alertness, che deciderà le cose più serie: scheda 20).
const CHECK_COURAGE := Alertness.CHECK_COURAGE
const CHECK_CURIOSITY := Alertness.CHECK_CURIOSITY

const LINES := {
	&"controllo_vado": ["Vado a vedere.", "Fammi vedere cos'è.", "Aspetta, guardo io."],
	&"controllo_niente": ["Mah. Non c'è nessuno.", "Niente. Sarà stato il gatto.", "Boh. Tutto a posto."],
	&"controllo_guaito": ["Cos'hai, eh? Chi è stato?", "Buona, buona. Fammi vedere.", "Chi ti ha fatto male?"],
	&"controllo_a_terra": ["Ehi! Mi senti?", "Su, su, che è successo?", "Oh! Sveglia!"],
}


static func info(kind: StringName) -> Dictionary:
	return CHECKS.get(kind, NOISE)


## La parte di un abitante davanti a uno stimolo: `grade` il suo riflesso (solo chi si è
## girato o ha sobbalzato si pone la domanda), `going` quanti ci stanno già andando.
## `own`: è la sua bestia che si lamenta: ci va sempre, chiunque sia e quanti che siano.
static func role(kind: StringName, grade: Reflex.Grade, distance: float, courage: float, curiosity: float, child: bool, going: int, own := false) -> Role:
	if own and grade >= Reflex.Grade.GLANCE:
		return Role.GO
	if grade < Reflex.Grade.TURN or NEVER.has(kind):
		return Role.NONE
	if child or distance > MAX_DISTANCE or going >= int(info(kind)["max"]):
		return Role.WATCH
	if courage >= CHECK_COURAGE or curiosity >= CHECK_CURIOSITY:
		return Role.GO
	return Role.WATCH


static func fallback(situation: StringName, rng: RandomNumberGenerator) -> String:
	var lines: Array = LINES.get(situation, [])
	return String(lines[rng.randi() % lines.size()]) if not lines.is_empty() else ""
