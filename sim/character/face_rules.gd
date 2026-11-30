class_name FaceRules
extends RefCounted
## Che faccia fa un abitante (logica pura): dall'umore, dal carattere, dall'ostilità
## verso il giocatore e dalla reazione in corso ricava un'espressione, e dice dove
## tende a guardare. Il corpo (actors/character/character_face.gd) la segue e basta.
## Vedi docs/schede/10_facce_e_carattere.md, sezione 4.
##
## Un'espressione è un Dictionary di numeri:
##   brow_lift   -1..1  sopracciglia giù / su
##   brow_angle  -1..1  preoccupate (punte interne su) / aggrottate a V
##   mouth_curve -1..1  bocca in giù / sorriso
##   mouth_open   0..1  bocca chiusa / aperta
##   lids        -1..1  occhi sgranati / socchiusi (1 = chiusi)

enum Gaze { AHEAD, FOLLOW, SIDEWAYS, DOWN, WANDER }

const GAZE_NAMES := {
	Gaze.AHEAD: "davanti a sé", Gaze.FOLLOW: "ti segue con gli occhi", Gaze.SIDEWAYS: "ti guarda di sbieco",
	Gaze.DOWN: "guarda in basso", Gaze.WANDER: "lo sguardo gli vaga",
}
## Secondi reali in cui la faccia mostra quello che prova davvero, prima di ricomporsi
## (la micro-espressione di chi maschera).
const MICRO_SECONDS := 0.35
## Secondi reali per cui la faccia tiene la reazione (come la nuvoletta).
const HOLD_SECONDS := 3.0
## Sotto questa fiducia (asse del carattere) o stima verso il giocatore guarda di sbieco.
const SHIFTY_TRUST := 35.0
const SHIFTY_REGARD := -20.0
## Da questa curiosità segue il giocatore con gli occhi.
const CURIOUS := 70.0
## Sotto questo umore guarda in basso.
const LOW_MOOD := 30.0

const NEUTRAL := {"brow_lift": 0.0, "brow_angle": 0.0, "mouth_curve": 0.0, "mouth_open": 0.0, "lids": 0.0}
const REACTION_FACES := {
	Reaction.Kind.LIKE: {"brow_lift": 0.25, "brow_angle": 0.0, "mouth_curve": 0.9, "mouth_open": 0.1, "lids": 0.15},
	Reaction.Kind.ANGER: {"brow_lift": -0.3, "brow_angle": 1.0, "mouth_curve": -0.6, "mouth_open": 0.0, "lids": 0.35},
	Reaction.Kind.ALARM: {"brow_lift": 1.0, "brow_angle": -0.4, "mouth_curve": -0.2, "mouth_open": 0.7, "lids": -0.6},
	Reaction.Kind.PUZZLED: {"brow_lift": 0.6, "brow_angle": -0.2, "mouth_curve": -0.1, "mouth_open": 0.2, "lids": 0.0},
	Reaction.Kind.TRUST_UP: {"brow_lift": 0.2, "brow_angle": 0.0, "mouth_curve": 0.45, "mouth_open": 0.0, "lids": 0.0},
	Reaction.Kind.TRUST_DOWN: {"brow_lift": -0.2, "brow_angle": 0.5, "mouth_curve": -0.35, "mouth_open": 0.0, "lids": 0.45},
}


## La faccia di tutti i giorni: umore, carattere, ostilità verso il giocatore, sonno.
static func base(mind: NpcMind) -> Dictionary:
	var e := NEUTRAL.duplicate()
	var p := mind.personality
	e["mouth_curve"] = remap(clampf(mind.satisfaction, 20.0, 80.0), 20.0, 80.0, -0.7, 0.45)
	if mind.satisfaction < LOW_MOOD:
		e["brow_angle"] = -0.35  # sopracciglia tristi
	if p != null:
		if p.has_trait(&"caloroso"):
			e["mouth_curve"] = float(e["mouth_curve"]) + 0.35
		if p.has_trait(&"burbero"):
			e["brow_angle"] = float(e["brow_angle"]) + 0.45
			e["mouth_curve"] = float(e["mouth_curve"]) - 0.15
		if p.has_trait(&"ansioso"):
			e["brow_lift"] = float(e["brow_lift"]) + 0.4
			e["brow_angle"] = float(e["brow_angle"]) - 0.3
		if p.has_trait(&"stralunato"):
			e["brow_lift"] = float(e["brow_lift"]) + 0.3
			e["lids"] = -0.2
	match mind.hostility_toward(AgentState.PLAYER_ID):
		Hostility.Level.WARNING, Hostility.Level.HOSTILE, Hostility.Level.ATTACKING:
			e["brow_angle"] = maxf(float(e["brow_angle"]), 0.8)
			e["mouth_curve"] = minf(float(e["mouth_curve"]), -0.4)
		Hostility.Level.FLEEING:
			e = REACTION_FACES[Reaction.Kind.ALARM].duplicate()
	if eyes_shut(mind):
		e = NEUTRAL.duplicate()
		e["lids"] = 1.0
	return _clamped(e)


## Chi dorme o è a terra ha gli occhi chiusi e non fa facce.
static func eyes_shut(mind: NpcMind) -> bool:
	return mind.is_asleep() or mind.is_knocked_out()


## Quale reazione fa la faccia `age` secondi reali dopo `r`: chi maschera fa per un
## attimo quella vera (MICRO_SECONDS), poi quella che vuole mostrare; dopo
## HOLD_SECONDS torna la faccia di tutti i giorni (NONE).
static func reaction_on_face(r: Reaction, age: float) -> Reaction.Kind:
	if r == null or age >= HOLD_SECONDS:
		return Reaction.Kind.NONE
	if r.is_masked() and age < MICRO_SECONDS:
		return r.felt
	return r.shown


## L'espressione di adesso: la reazione sulla faccia, se c'è, copre quella di base.
static func expression(mind: NpcMind, age: float) -> Dictionary:
	var kind := reaction_on_face(mind.reaction, age)
	if kind == Reaction.Kind.NONE or eyes_shut(mind):
		return base(mind)
	return REACTION_FACES[kind].duplicate()


## Dove tende a guardare il giocatore (o chi gli sta davanti).
static func gaze(mind: NpcMind) -> Gaze:
	var p := mind.personality
	if eyes_shut(mind):
		return Gaze.AHEAD
	if mind.regard_for(AgentState.PLAYER_ID) <= SHIFTY_REGARD or mind.hostility_toward(AgentState.PLAYER_ID) == Hostility.Level.WARNING:
		return Gaze.SIDEWAYS
	if p != null and p.curiosity >= CURIOUS:
		return Gaze.FOLLOW
	if p != null and p.trust < SHIFTY_TRUST:
		return Gaze.SIDEWAYS
	if mind.satisfaction < LOW_MOOD:
		return Gaze.DOWN
	if p != null and (p.has_trait(&"stralunato") or p.has_trait(&"inquieto")):
		return Gaze.WANDER
	return Gaze.FOLLOW if p != null and p.curiosity >= 50.0 else Gaze.AHEAD


## Per F3: "faccia: sorride · ti guarda di sbieco".
static func describe(mind: NpcMind, age: float = 99.0) -> String:
	var e := expression(mind, age)
	var words: PackedStringArray = []
	if float(e["lids"]) >= 0.9:
		words.append("occhi chiusi")
	if float(e["brow_angle"]) >= 0.4:
		words.append("aggrottato")
	elif float(e["brow_angle"]) <= -0.25:
		words.append("preoccupato")
	if float(e["brow_lift"]) >= 0.5:
		words.append("sopracciglia alzate")
	if float(e["mouth_curve"]) >= 0.3:
		words.append("sorride")
	elif float(e["mouth_curve"]) <= -0.3:
		words.append("bocca in giù")
	if words.is_empty():
		words.append("neutro")
	return "%s · %s" % [", ".join(words), GAZE_NAMES[gaze(mind)]]


static func _clamped(e: Dictionary) -> Dictionary:
	for k: String in ["brow_lift", "brow_angle", "mouth_curve", "lids"]:
		e[k] = clampf(float(e[k]), -1.0, 1.0)
	e["mouth_open"] = clampf(float(e["mouth_open"]), 0.0, 1.0)
	return e
