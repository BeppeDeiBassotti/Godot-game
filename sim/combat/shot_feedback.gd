class_name ShotFeedback
extends RefCounted
## Quando ti sparano, il giocatore deve capirlo subito: da che parte arriva il colpo,
## quanto è passato vicino, quanto è forte la botta. Qui solo i conti (geometria e
## intensità); il disegno sta in ui/shot_hud.gd, il fischio e il lampo in
## world/effects/shot_fx.gd. Niente nodi, niente casualità.

## Un proiettile che passa entro questi metri dalla testa si sente e si vede.
const NEAR_MISS_RADIUS := 3.5
## Sotto questa distanza (metri) è "a un pelo": più forte e con più effetti.
const CLOSE_CALL := 1.0
## Quanto resta a schermo l'indicatore di direzione (secondi).
const INDICATOR_SECONDS := 1.6
## Intensità minima di un colpo preso (anche un graffio si vede).
const MIN_HIT := 0.3


## L'angolo, in radianti, da dove arriva qualcosa: 0 = davanti, PI/2 = a destra, PI = dietro,
## -PI/2 = a sinistra. `forward` è dove guarda il giocatore, `to_source` va da lui alla fonte.
static func bearing(forward: Vector3, to_source: Vector3) -> float:
	var f := Vector3(forward.x, 0.0, forward.z)
	var s := Vector3(to_source.x, 0.0, to_source.z)
	if f.length() < 0.001 or s.length() < 0.001:
		return 0.0
	f = f.normalized()
	s = s.normalized()
	var right := f.cross(Vector3.UP)
	return atan2(s.dot(right), s.dot(f))


## Distanza di `p` dal tratto a→b (la traiettoria del proiettile).
static func miss_distance(a: Vector3, b: Vector3, p: Vector3) -> float:
	var ab := b - a
	var len2 := ab.length_squared()
	if len2 < 0.0001:
		return a.distance_to(p)
	var t := clampf((p - a).dot(ab) / len2, 0.0, 1.0)
	return (a + ab * t).distance_to(p)


## Quanto è stato vicino un proiettile che andava da `a` a `b`: 0 = non l'ha sentito
## (troppo lontano, partito alle spalle, o finito contro un muro prima di arrivare),
## 1 = a un pelo. Cresce piano dal bordo di NEAR_MISS_RADIUS.
static func closeness(a: Vector3, b: Vector3, p: Vector3) -> float:
	var ab := b - a
	var len2 := ab.length_squared()
	if len2 < 0.0001:
		return 0.0
	var t := (p - a).dot(ab) / len2
	if t < 0.0:
		return 0.0  # il giocatore sta dietro la canna
	if t > 1.0:
		# il proiettile si è fermato prima: conta solo se si è fermato lì accanto
		if b.distance_to(p) > CLOSE_CALL * 2.0:
			return 0.0
	var d := miss_distance(a, b, p)
	if d >= NEAR_MISS_RADIUS:
		return 0.0
	return clampf(1.0 - d / NEAR_MISS_RADIUS, 0.0, 1.0)


## Quanto è forte la botta di un colpo da `damage` su `max_health` (0..1).
static func hit_strength(damage: float, max_health: float) -> float:
	return clampf(damage / maxf(max_health, 1.0) * 2.5, MIN_HIT, 1.0)
