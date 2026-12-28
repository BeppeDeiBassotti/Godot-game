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
## Il tappeto di fili corti: zolle per lato di un quadrato (griglia mossa: prato pieno in modo
## uniforme).
const CARPET_SIDE := 17
## I ciuffi più alti e i fiori sopra il tappeto: posti per lato di un quadrato.
const TUFT_SIDE := 9
## I ciuffi si raccolgono a gruppetti: quanti centri per quadrato e quanto li attirano (0–1).
const CLUMPS := 9
const CLUMP_PULL := 0.5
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


## Il verde di un prato come lo mostra il gioco, dal colore della tavolozza: gli stessi conti di
## `world/nature/terreno_cartoon.gdshader` (se cambi uno, cambia l'altro). I fili d'erba partono
## da questo colore, così si fondono col terreno sotto. Colore lineare, da dare a uno shader.
static func ground_color(palette: Color) -> Color:
	var c := palette.srgb_to_linear()
	var h := c.h
	var s := c.s
	var v := c.v
	if h > 0.12 and h < 0.5 and s > 0.12:
		h = lerpf(h, 0.25, 0.6)
		s = clampf(s * 1.55, 0.0, 0.85)
		v = clampf(v * 1.45 + 0.04, 0.0, 0.8)
	return Color.from_hsv(h, s, v)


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


## Le zolle del tappeto d'erba di un quadrato, in ordine sparso: { x, z, scale, stretch, yaw }.
static func carpet(tile: Vector2i) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(tile.x, tile.y, 2027))
	var step := TILE / CARPET_SIDE
	var corner := Vector2(tile) * TILE
	var out: Array[Dictionary] = []
	for gx in CARPET_SIDE:
		for gz in CARPET_SIDE:
			out.append({
				"x": corner.x + (gx + rng.randf()) * step,
				"z": corner.y + (gz + rng.randf()) * step,
				"scale": rng.randf_range(0.85, 1.2),
				"stretch": rng.randf_range(0.7, 1.1),
				"yaw": rng.randf() * TAU,
			})
	_shuffle(out, rng)
	return out


## I ciuffi e i fiori candidati di un quadrato, in ordine sparso: ognuno è
## { x, z, scale, stretch, yaw, flower } (flower = è un fiore, non un ciuffo).
static func candidates(tile: Vector2i) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(tile.x, tile.y, 2026))
	var step := TILE / TUFT_SIDE
	# i fiori crescono a chiazze: ogni zona ha la sua abbondanza
	var bloom := noise(floori(tile.x / 2.0), floori(tile.y / 2.0), 7)
	var flower_share := 0.035 + 0.28 * bloom * bloom
	var corner := Vector2(tile) * TILE
	var clumps: Array[Vector2] = []
	for i in CLUMPS:
		clumps.append(corner + Vector2(rng.randf(), rng.randf()) * TILE)
	var out: Array[Dictionary] = []
	for gx in TUFT_SIDE:
		for gz in TUFT_SIDE:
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
	_shuffle(out, rng)
	return out


## Ordine sparso: togliere gli ultimi dirada il quadrato in modo uniforme.
static func _shuffle(list: Array[Dictionary], rng: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := list[i]
		list[i] = list[j]
		list[j] = tmp


static func _nearest(points: Array[Vector2], to: Vector2) -> Vector2:
	var best := points[0]
	for p in points:
		if p.distance_squared_to(to) < best.distance_squared_to(to):
			best = p
	return best


## Quale dei quattro ciuffi (per forma e altezza, e delle quattro zolle) usa un quadrato.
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
