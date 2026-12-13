class_name Reflex
extends RefCounted
## Il primo riflesso di un abitante a quello che succede intorno (scheda 25): prima di
## pensare, un corpo vivo *si accorge*. Uno sparo fa sobbalzare, un rumore fa girare la
## testa, una cosa che cade lì vicino si guarda. È il gradino che viene prima di ogni
## altra reazione (terrore, allarme, denuncia): quelle le decide la mente con i suoi
## tempi, questo si vede subito.
##
## Regole pure: il corpo (actors/npc/npc_reflex.gd) passa che cosa è successo, dove e
## quanto lontano; qui si decide quanto forte è il riflesso, dopo quanti decimi di
## secondo parte (mai tutti nello stesso istante), quanto dura e se scappa una parola.
## Secondi veri, non ore di gioco: è un fatto del corpo, come l'andatura.

enum Grade { NONE, GLANCE, TURN, STARTLE }

## Gli stimoli (il `kind` di WorldState.noise_made): quanto è forte il riflesso da vicino
## e che cosa scappa detto. Uno stimolo nuovo è una riga qui; uno sconosciuto vale `DEFAULT`.
const KINDS := {
	&"sparo": {"grade": Grade.STARTLE, "line": &"riflesso_sparo", "danger": true, "cover": true},  # ci si china, mani sulla testa
	&"esplosione": {"grade": Grade.STARTLE, "line": &"riflesso_sparo", "danger": true, "cover": true},
	&"a_terra": {"grade": Grade.STARTLE, "line": &"riflesso_a_terra", "danger": true},  # uno cade a terra lì vicino
	&"caduta": {"grade": Grade.GLANCE, "line": &"riflesso_caduta", "danger": false},  # una cosa cade o viene posata
	&"guaito": {"grade": Grade.TURN, "line": &"riflesso_guaito", "danger": false},  # una bestia colpita che si lamenta
	&"campana": {"grade": Grade.GLANCE, "line": &"", "danger": false},
	&"porta": {"grade": Grade.GLANCE, "line": &"", "danger": false, "own": 1.8},  # una porta che si apre o si chiude
}
const DEFAULT := {"grade": Grade.TURN, "line": &"riflesso_rumore", "danger": false}

## Battute di ripiego (le voci di ognuno le scriverà il lavoro sui dialoghi): più varianti,
## perché tre persone che dicono la stessa frase sembrano tre pupazzi.
const LINES := {
	&"riflesso_sparo": ["Cos'è stato?!", "Madonna santa!", "Uno sparo!", "Oh!"],
	&"riflesso_rumore": ["Cos'è stato?", "Eh? Chi è?", "Hai sentito?", "Mh?"],
	&"riflesso_caduta": ["Eh?", "È caduto qualcosa.", "Oh, cos'è?"],
	&"riflesso_guaito": ["Cos'ha quella bestia?", "Chi è che fa male alle bestie?", "Ehi! Cos'è stato?"],
	&"riflesso_a_terra": ["Ehi! Tutto bene?!", "Oh mamma!", "È caduto!"],
}

## Sotto questa distanza lo stimolo l'ha fatto lui (è lui che è caduto, che ha posato,
## che ha aperto la porta: lì la riga dello stimolo dice `own`).
const OWN_METERS := 0.8
## Sotto questa parte del raggio (1 = sul posto, 0 = al limite) il riflesso cala di un grado.
const FAR := 0.35
## Entro questi metri una cosa che cade si guarda girandosi, non solo con la testa.
const CLOSE_METERS := 3.0
## Fegato (Assault.courage) da cui uno non sobbalza: si gira e basta.
const BRAVE := 60.0
## Curiosità da cui un'occhiata diventa girarsi a guardare, e sotto cui il girarsi
## resta un'occhiata (per le cose senza pericolo).
const CURIOUS := 70.0
const INCURIOUS := 25.0
## Lo stesso stimolo ripetuto entro questi secondi colpisce un grado di meno
## (al terzo sparo di fila nessuno sobbalza più: ha già capito).
const HABIT_SECONDS := 6.0
## Secondi tra due abitanti che dicono qualcosa per lo stesso tipo di stimolo.
const BARK_GAP_SECONDS := 1.2
## Uno sparo o uno scoppio entro questi metri strappa sempre un grido.
const SHOUT_METERS := 15.0


static func info(kind: StringName) -> Dictionary:
	return KINDS.get(kind, DEFAULT)


## Quanto forte è il riflesso a uno stimolo `kind` a `distance` metri, che si sente fino
## a `radius`. Chi dorme non ha riflessi (svegliarsi è un'altra regola).
## Di notte si è più nervosi (`night`): quello che di giorno vale un'occhiata fa girare.
static func grade(kind: StringName, distance: float, radius: float, asleep: bool, night := false) -> Grade:
	if asleep or radius <= 0.0 or distance > radius or distance < float(info(kind).get("own", OWN_METERS)):
		return Grade.NONE
	var g: int = info(kind)["grade"]
	if kind == &"caduta" and distance <= CLOSE_METERS:
		g = Grade.TURN
	elif 1.0 - distance / radius < FAR:
		g -= 1
	if night and g == Grade.GLANCE:
		g = Grade.TURN
	return maxi(g, Grade.NONE) as Grade


## Il carattere cambia il riflesso: chi ha fegato non sobbalza, il curioso si gira anche
## per poco, chi non lo è per niente dà solo un'occhiata.
static func temper(g: Grade, kind: StringName, courage: float, curiosity: float) -> Grade:
	if g == Grade.STARTLE and courage >= BRAVE:
		return Grade.TURN
	if bool(info(kind)["danger"]):
		return g
	if g == Grade.GLANCE and curiosity >= CURIOUS:
		return Grade.TURN
	if g == Grade.TURN and curiosity <= INCURIOUS:
		return Grade.GLANCE
	return g


## Lo stesso stimolo sentito `seconds_since` secondi fa (negativo = mai): un grado di meno.
static func habituated(g: Grade, seconds_since: float) -> Grade:
	if g == Grade.NONE or seconds_since < 0.0 or seconds_since >= HABIT_SECONDS:
		return g
	return (g - 1) as Grade


## Dopo quanti secondi parte: le persone reagiscono in due-quattro decimi, e mai tutte
## insieme. Più è forte, più è svelto; chi è attento (0.8..1.2) è più svelto.
static func delay(g: Grade, attention: float, rng: RandomNumberGenerator) -> float:
	var span := Vector2(0.3, 0.9)
	match g:
		Grade.STARTLE:
			span = Vector2(0.15, 0.4)
		Grade.TURN:
			span = Vector2(0.25, 0.65)
	return rng.randf_range(span.x, span.y) / maxf(attention, 0.5)


## Per quanti secondi resta girato a guardare; i curiosi di più.
static func hold(g: Grade, curiosity: float, rng: RandomNumberGenerator) -> float:
	var span := Vector2(1.2, 2.0)
	match g:
		Grade.STARTLE:
			span = Vector2(2.5, 4.0)
		Grade.TURN:
			span = Vector2(2.0, 3.5)
	return rng.randf_range(span.x, span.y) * lerpf(0.8, 1.3, clampf(curiosity / 100.0, 0.0, 1.0))


## Gli scappa una parola? Per un'occhiata mai; i chiacchieroni più spesso. E non subito
## dopo un altro (`seconds_since_other`, negativo = nessuno ha parlato).
## `sure`: un pericolo lì a due passi (shouts): un grido scappa a chiunque.
static func speaks(g: Grade, kind: StringName, sociability: float, seconds_since_other: float, rng: RandomNumberGenerator, sure := false) -> bool:
	if g < Grade.TURN or info(kind)["line"] == &"":
		return false
	if sure:
		return true  # anche se un altro ha appena gridato: lì vicino gridano in più d'uno
	if seconds_since_other >= 0.0 and seconds_since_other < BARK_GAP_SECONDS:
		return false
	var chance := 0.8 if g == Grade.STARTLE else 0.45
	return rng.randf() < chance * lerpf(0.6, 1.25, clampf(sociability / 100.0, 0.0, 1.0))


## Un pericolo (sparo, scoppio) entro SHOUT_METERS: chi lo sente grida, non borbotta.
static func shouts(kind: StringName, distance: float) -> bool:
	return bool(info(kind)["danger"]) and bool(info(kind).get("cover", false)) and distance <= SHOUT_METERS


## Una delle battute di ripiego della situazione.
static func fallback(situation: StringName, rng: RandomNumberGenerator) -> String:
	var lines: Array = LINES.get(situation, [])
	return String(lines[rng.randi() % lines.size()]) if not lines.is_empty() else ""
