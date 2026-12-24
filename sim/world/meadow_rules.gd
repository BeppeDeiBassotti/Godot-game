class_name MeadowRules
extends RefCounted
## Le regole pure del prato: dove nasce un ciuffo d'erba, quanti se ne vedono a ogni distanza,
## che fiori ha una chiazza. Il prato è diviso in quadrati di TILE metri che nascono attorno a
## chi guarda; ogni quadrato dà sempre gli stessi ciuffi (dipendono solo dalle sue coordinate),
## quindi tornando in un posto si ritrova lo stesso prato. Il corpo è in `world/nature/prato.gd`.

## Lato di un quadrato d'erba (metri).
const TILE := 8.0
## Fino a qui (dal centro del quadrato) i ciuffi sono quelli rifiniti, poi quelli leggeri.
const NEAR := 12.0
## Oltre questa distanza l'erba non si disegna.
const END := 32.0
## Da qui in poi i ciuffi leggeri si diradano, fino a MIN_KEEP a END.
const THIN_FROM := 13.0
const MIN_KEEP := 0.18
## Ciuffi per lato di un quadrato (griglia mossa: prato pieno in modo uniforme).
const PER_SIDE := 12
## I ciuffi si raccolgono a gruppetti: quanti centri per quadrato e quanto li attirano (0–1).
## Tra un gruppo e l'altro resta terreno libero.
const CLUMPS := 16
const CLUMP_PULL := 0.45
## Lato dei quadrati di sassi e cespugli sparsi (metri) e quanti tentativi per quadrato.
const BIG_TILE := 32.0
const BIG_TRIES := 88
## Raggio a terra di sassi e cespugli sparsi (per scala 1): l'erba gli gira attorno.
const BIG_RADIUS: Array[float] = [0.62, 1.1, 0.4, 0.75]
const BIG_WEIGHTS: Array[float] = [0.3, 0.1, 0.35, 0.25]
const FLOWER_COLORS: Array[Color] = [Color(1.0, 0.85, 0.2), Color(0.98, 0.96, 0.9), Color(0.65, 0.4, 0.95), Color(0.95, 0.3, 0.25)]


## Il colore del terreno è prato? (verde: non roccia, ghiaia, terra battuta, greto)
static func is_meadow_color(c: Color) -> bool:
	return c.h > 0.14 and c.h < 0.5 and c.s > 0.16


## Parte dei ciuffi leggeri di un quadrato da disegnare, dalla distanza del suo centro.
static func keep_fraction(distance: float) -> float:
	var t := clampf(inverse_lerp(END, THIN_FROM, distance), 0.0, 1.0)
	return lerpf(MIN_KEEP, 1.0, t)


## Un numero tra 0 e 1 che dipende solo dalle coordinate (e dal sale).
static func noise(x: int, z: int, salt: int) -> float:
	return float(absi(hash(Vector3i(x, z, salt))) % 10000) / 10000.0


static func tile_of(pos: Vector3) -> Vector2i:
	return Vector2i(floori(pos.x / TILE), floori(pos.z / TILE))


static func tile_center(tile: Vector2i) -> Vector2:
	return Vector2((tile.x + 0.5) * TILE, (tile.y + 0.5) * TILE)


## I ciuffi candidati di un quadrato, in ordine sparso: ognuno è
## { x, z, scale, stretch, yaw, flower } (flower = è un fiore, non un ciuffo).
static func candidates(tile: Vector2i) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(tile.x, tile.y, 2026))
	var step := TILE / PER_SIDE
	# i fiori crescono a chiazze: ogni zona ha la sua abbondanza
	var bloom := noise(floori(tile.x / 2.0), floori(tile.y / 2.0), 7)
	var flower_share := 0.02 + 0.16 * bloom * bloom
	var corner := Vector2(tile) * TILE
	var clumps: Array[Vector2] = []
	for i in CLUMPS:
		clumps.append(corner + Vector2(rng.randf(), rng.randf()) * TILE)
	var out: Array[Dictionary] = []
	for gx in PER_SIDE:
		for gz in PER_SIDE:
			var at := corner + Vector2(gx + rng.randf(), gz + rng.randf()) * step
			at = at.lerp(_nearest(clumps, at), CLUMP_PULL)
			out.append({
				"x": at.x,
				"z": at.y,
				"scale": lerpf(0.65, 1.3, pow(rng.randf(), 1.3)),
				"stretch": rng.randf_range(0.85, 1.2),
				"yaw": rng.randf() * TAU,
				"flower": rng.randf() < flower_share,
			})
	# ordine sparso: togliere gli ultimi dirada il quadrato in modo uniforme
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := out[i]
		out[i] = out[j]
		out[j] = tmp
	return out


static func _nearest(points: Array[Vector2], to: Vector2) -> Vector2:
	var best := points[0]
	for p in points:
		if p.distance_squared_to(to) < best.distance_squared_to(to):
			best = p
	return best


## Quale dei quattro ciuffi (per forma e altezza) usa un quadrato.
static func tuft_variant(tile: Vector2i) -> int:
	return int(noise(tile.x, tile.y, 3) * 4.0) % 4


## Di che colore sono i fiori di un quadrato (indice in FLOWER_COLORS): chiazze larghe.
static func flower_kind(tile: Vector2i) -> int:
	return int(noise(floori(tile.x / 3.0), floori(tile.y / 3.0), 11) * 4.0) % 4


## Sassi e cespugli candidati di un quadrato grande: { x, z, kind, scale, yaw }
## (kind: 0 sasso, 1 sasso grande, 2 sassolino, 3 cespuglio).
static func big_candidates(tile: Vector2i) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(tile.x, tile.y, 1974))
	var out: Array[Dictionary] = []
	for i in BIG_TRIES:
		var pick := rng.randf()
		var kind := 0
		while kind < BIG_WEIGHTS.size() - 1 and pick > BIG_WEIGHTS[kind]:
			pick -= BIG_WEIGHTS[kind]
			kind += 1
		out.append({
			"x": (tile.x + rng.randf()) * BIG_TILE,
			"z": (tile.y + rng.randf()) * BIG_TILE,
			"kind": kind,
			"scale": rng.randf_range(0.8, 1.3),
			"yaw": rng.randf() * TAU,
		})
	return out
