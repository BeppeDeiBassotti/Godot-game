class_name BlastRules
extends RefCounted
## Le esplosioni (razzo, granata), logica pura: quanto fanno male, quanto spingono e
## quanto fanno tremare la vista a una certa distanza. I numeri dell'arma (raggio,
## danno al centro) stanno nel suo WeaponData; il corpo (world/combat/esplosione.gd)
## cerca chi c'è nel raggio e passa ogni colpo da take_hit (R6).

## Frazione del raggio in cui il danno è pieno.
const CORE := 0.25
## Al bordo del raggio resta questa frazione del danno.
const EDGE := 0.15
## Spinta (m/s) data a un personaggio al centro dell'esplosione.
const PUSH := 11.0
## Spinta (impulso) data agli oggetti fisici al centro.
const IMPULSE := 9.0
## Si sente tremare la vista fino a questo multiplo del raggio.
const SHAKE_RANGE := 5.0


## Quanto resta dell'effetto a `distance` metri: 1 nel nucleo, poi giù fino a EDGE
## al bordo, 0 fuori.
static func falloff(distance: float, radius: float) -> float:
	if radius <= 0.0 or distance >= radius:
		return 0.0
	var k := clampf((distance - radius * CORE) / (radius * (1.0 - CORE)), 0.0, 1.0)
	return lerpf(1.0, EDGE, k)


static func damage_at(distance: float, radius: float, max_damage: float) -> float:
	return max_damage * falloff(distance, radius)


static func push_at(distance: float, radius: float) -> float:
	return PUSH * falloff(distance, radius)


## Tremolio della vista (0..1) per chi sta a `distance` metri.
static func shake_at(distance: float, radius: float) -> float:
	if radius <= 0.0:
		return 0.0
	return clampf(1.0 - distance / (radius * SHAKE_RANGE), 0.0, 1.0)
