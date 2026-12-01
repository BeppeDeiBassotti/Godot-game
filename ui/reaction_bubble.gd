class_name ReactionBubble
extends Sprite3D
## Nuvoletta sopra la testa di un NPC che mostra per qualche secondo come ha preso
## l'ultima interazione (NpcMind.reaction): cuore, fulmine, punto esclamativo, punto
## di domanda, freccia della fiducia in su o in giù. Mostra quello che l'NPC VUOLE far
## vedere (Reaction.shown): chi mente sorride qui, la faccia lo tradisce (CharacterFace).
## Sostituisce la vecchia faccina dell'umore: l'umore ora si legge dalla faccia.
## Disegnata da codice a pixel, colori spenti come chiede docs/STILE.md.

## Dove sta rispetto all'osso della testa: appena sopra i capelli (la testa è alta 0,32 m).
const ABOVE_HEAD := Vector3(0, 0.46, 0)
## Metri per pixel: 32 px = 0,18 m, poco meno della testa (0,22 m).
const PIXEL_SIZE := 0.0055
## Secondi reali per cui resta visibile.
const SHOW_SECONDS := 3.0
## Secondi del piccolo "pop" iniziale.
const POP_SECONDS := 0.18
const W := 32
const H := 28
const BG := Color(0.08, 0.09, 0.11, 0.78)
const COLORS := {
	Reaction.Kind.LIKE: Color(0.80, 0.45, 0.40),       # rosso mattone
	Reaction.Kind.ANGER: Color(0.86, 0.68, 0.38),      # ocra
	Reaction.Kind.ALARM: Color(1.0, 0.85, 0.45),       # l'evidenziazione dell'interfaccia
	Reaction.Kind.PUZZLED: Color(0.85, 0.82, 0.74),    # crema del testo
	Reaction.Kind.TRUST_UP: Color(0.62, 0.78, 0.55),   # verde spento
	Reaction.Kind.TRUST_DOWN: Color(0.80, 0.45, 0.40),
}

static var _textures: Dictionary = {}

var _serial := 0
var _left := 0.0


func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	pixel_size = PIXEL_SIZE
	visible = false
	if _textures.is_empty():
		for k: Reaction.Kind in COLORS:
			_textures[k] = ImageTexture.create_from_image(draw(k))


## Da chiamare a ogni frame con la reazione della mente: se è nuova la mostra.
func follow(r: Reaction, delta: float) -> void:
	if r != null and r.serial != _serial:
		_serial = r.serial
		if _textures.has(r.shown):
			texture = _textures[r.shown]
			_left = SHOW_SECONDS
	_left = maxf(_left - delta, 0.0)
	visible = _left > 0.0
	var age := SHOW_SECONDS - _left
	scale = Vector3.ONE * (lerpf(0.4, 1.0, age / POP_SECONDS) if age < POP_SECONDS else 1.0)


## Disegna la nuvoletta con l'icona della reazione (pubblica per i test e le anteprime).
static func draw(kind: Reaction.Kind) -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var fg: Color = COLORS.get(kind, COLORS[Reaction.Kind.PUZZLED])
	for y in H:
		for x in W:
			var d := pow((x + 0.5 - 16.0) / 14.5, 2) + pow((y + 0.5 - 11.0) / 10.5, 2)
			if d <= 1.0:
				img.set_pixel(x, y, fg if d > 0.8 else BG)
	for c: Array in [[9, 23, 2.2], [6, 26, 1.3]]:
		_disc(img, c[0], c[1], c[2], fg)
	match kind:
		Reaction.Kind.LIKE:
			_disc(img, 13.0, 8.5, 3.0, fg)
			_disc(img, 19.0, 8.5, 3.0, fg)
			for y in range(9, 17):
				var half := 6.0 * (1.0 - float(y - 9) / 8.0)
				for x in W:
					if absf(x + 0.5 - 16.0) <= half:
						img.set_pixel(x, y, fg)
		Reaction.Kind.ANGER:
			_line(img, Vector2(19, 3), Vector2(13, 11), fg)
			_line(img, Vector2(13, 11), Vector2(19, 11), fg)
			_line(img, Vector2(19, 11), Vector2(13, 19), fg)
		Reaction.Kind.ALARM:
			img.fill_rect(Rect2i(15, 4, 3, 10), fg)
			img.fill_rect(Rect2i(15, 16, 3, 3), fg)
		Reaction.Kind.PUZZLED:
			for a in range(200, 450, 10):
				var p := Vector2(16, 8) + Vector2.from_angle(deg_to_rad(a)) * 4.0
				img.fill_rect(Rect2i(int(p.x), int(p.y), 2, 2), fg)
			img.fill_rect(Rect2i(15, 12, 2, 3), fg)
			img.fill_rect(Rect2i(15, 16, 2, 2), fg)
		Reaction.Kind.TRUST_UP, Reaction.Kind.TRUST_DOWN:
			var up := kind == Reaction.Kind.TRUST_UP
			img.fill_rect(Rect2i(15, 7 if up else 4, 3, 11), fg)
			for i in 6:
				var y := (4 + i) if up else (18 - i)
				img.fill_rect(Rect2i(16 - i, y, 1 + 2 * i, 1), fg)
	return img


static func _disc(img: Image, cx: float, cy: float, r: float, c: Color) -> void:
	for y in img.get_height():
		for x in img.get_width():
			if Vector2(x + 0.5 - cx, y + 0.5 - cy).length() <= r:
				img.set_pixel(x, y, c)


static func _line(img: Image, a: Vector2, b: Vector2, c: Color) -> void:
	var steps := int(a.distance_to(b) * 2.0) + 1
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		img.fill_rect(Rect2i(int(p.x) - 1, int(p.y), 2, 2), c)
