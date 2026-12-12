class_name Glance
extends RefCounted
## A chi dà un'occhiata un abitante tra quelli che ha intorno (scheda 25, R2): chi gli
## passa davanti, chi gli arriva vicino, e prima di tutti chi è a terra. Solo regole:
## il corpo (actors/npc/npc_glance.gd) misura distanze e angoli ogni mezzo secondo e
## chiede qui chi guardare, per quanto, e se gli scappa un cenno di saluto.
## Secondi veri: è un fatto del corpo, come il riflesso (Reflex).

enum Kind { NONE, PASSERBY, DOWN }

## Fin dove guarda chi passa, e fin dove nota uno a terra (metri).
const PASS_RANGE := 6.0
const DOWN_RANGE := 12.0
## Chi gli arriva così vicino lo nota anche se sta fermo.
const NEAR_RANGE := 2.5
## Sopra questa velocità (m/s) uno sta passando.
const MOVING := 0.6
## Non riguarda la stessa persona prima di questi secondi; uno a terra una volta al minuto.
const AGAIN_SECONDS := 8.0
const DOWN_AGAIN_SECONDS := 60.0
## Se stavolta non ha alzato gli occhi (o c'era un muro in mezzo), ci riprova dopo questi secondi.
const RETRY_SECONDS := 2.0
## Stima da cui a chi passa fa un cenno, e ogni quanti secondi al massimo alla stessa persona.
const GREET_REGARD := 15.0
const GREET_AGAIN_SECONDS := 300.0


## Sceglie chi guardare. `others` = [{id, distance, angle (gradi dallo sguardo), speed,
## down}], `seen` = id -> secondi dall'ultima occhiata. Restituisce {} oppure
## {id, kind}. Chi è a terra viene prima di tutti; poi il più vicino che passa.
static func choose(others: Array, seen: Dictionary, curiosity: float, sociability: float, rng: RandomNumberGenerator) -> Dictionary:
	var best := {}
	var best_d := INF
	for o: Dictionary in others:
		var d: float = o["distance"]
		if absf(float(o["angle"])) > PerceptionRules.PERIPHERAL_HALF_ANGLE:
			continue
		var since: float = seen.get(o["id"], INF)
		if bool(o["down"]):
			if d <= DOWN_RANGE and since >= DOWN_AGAIN_SECONDS:
				return {"id": o["id"], "kind": Kind.DOWN}
			continue
		if since < AGAIN_SECONDS:
			continue
		var passing := d <= PASS_RANGE and float(o["speed"]) > MOVING
		if (passing or d <= NEAR_RANGE) and d < best_d:
			best_d = d
			best = {"id": o["id"], "kind": Kind.PASSERBY}
	if best.is_empty():
		return {}
	# non tutti alzano gli occhi per tutti: i curiosi e i socievoli quasi sempre
	var chance := lerpf(0.45, 0.95, clampf((curiosity + sociability) / 200.0, 0.0, 1.0))
	return best if rng.randf() < chance else {"id": best["id"], "kind": Kind.NONE}


## Per quanti secondi lo segue con gli occhi.
static func hold(kind: Kind, rng: RandomNumberGenerator) -> float:
	return rng.randf_range(2.5, 4.0) if kind == Kind.DOWN else rng.randf_range(1.0, 2.2)


## Gli fa un cenno di saluto? Solo a chi stima, non troppo spesso, e non sempre.
static func greets(regard: float, seconds_since_greeting: float, sociability: float, rng: RandomNumberGenerator) -> bool:
	if regard < GREET_REGARD or seconds_since_greeting < GREET_AGAIN_SECONDS:
		return false
	return rng.randf() < lerpf(0.35, 0.9, clampf(sociability / 100.0, 0.0, 1.0))
