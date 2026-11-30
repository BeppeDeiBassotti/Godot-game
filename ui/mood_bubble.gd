class_name MoodBubble
extends Sprite3D
## Nuvoletta sopra la testa di un NPC con una faccina che mostra l'umore
## (NpcMind.satisfaction). Disegnata da codice a pixel, colori spenti come
## chiede docs/STILE.md: fondo scuro semitrasparente, faccina nel tono dell'umore.
## Aggiunta da actors/npc/npc.gd sopra l'etichetta col nome.

## Soglie di soddisfazione (0..100) e livelli: 0 contento, 1 così così, 2 scontento, 3 arrabbiato.
const THRESHOLDS: Array[float] = [65.0, 40.0, 20.0]
const COLORS: Array[Color] = [
	Color(0.62, 0.78, 0.55),  # verde spento
	Color(0.85, 0.82, 0.74),  # crema del testo dell'interfaccia
	Color(0.86, 0.68, 0.38),  # ocra
	Color(0.80, 0.45, 0.40),  # rosso mattone
]
const NAMES: Array[String] = ["contento", "così così", "scontento", "arrabbiato"]
const W := 32
const H := 28

static var _textures: Array[ImageTexture] = []

var level := -1


func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	pixel_size = 0.006
	no_depth_test = false
	if _textures.is_empty():
		for i in COLORS.size():
			_textures.append(ImageTexture.create_from_image(_draw(i)))


## Livello d'umore (0..3) per una soddisfazione 0..100.
static func level_for(satisfaction: float) -> int:
	for i in THRESHOLDS.size():
		if satisfaction >= THRESHOLDS[i]:
			return i
	return THRESHOLDS.size()


func show_satisfaction(satisfaction: float) -> void:
	var l := level_for(satisfaction)
	if l != level:
		level = l
		texture = _textures[l]


static func _draw(l: int) -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var bg := Color(0.08, 0.09, 0.11, 0.78)
	var fg: Color = COLORS[l]
	# nuvoletta: ellisse con bordo, più due puntini che scendono verso la testa
	for y in H:
		for x in W:
			var d := pow((x + 0.5 - 16.0) / 14.5, 2) + pow((y + 0.5 - 11.0) / 10.5, 2)
			if d <= 1.0:
				img.set_pixel(x, y, fg if d > 0.8 else bg)
	for c: Array in [[9, 23, 2.2], [6, 26, 1.3]]:
		for y in H:
			for x in W:
				if Vector2(x + 0.5 - c[0], y + 0.5 - c[1]).length() <= c[2]:
					img.set_pixel(x, y, fg)
	# occhi
	for ex: int in [11, 20]:
		img.fill_rect(Rect2i(ex, 8, 2, 2), fg)
	if l == 3:  # sopracciglia aggrottate
		img.set_pixel(10, 6, fg); img.set_pixel(11, 7, fg); img.set_pixel(12, 7, fg)
		img.set_pixel(22, 6, fg); img.set_pixel(21, 7, fg); img.set_pixel(20, 7, fg)
	# bocca: in su, dritta o in giù
	var curve: float = [-2.0, 0.0, 1.5, 2.5][l]
	for x in range(10, 23):
		var k := pow((x - 16.0) / 6.0, 2)
		var y := int(round(15.0 + (curve * k if curve > 0.0 else curve * (1.0 - k) + 0.0)))
		if curve < 0.0:
			y = int(round(16.0 - 2.0 * (1.0 - k)))  # sorriso: angoli in alto
		img.set_pixel(x, y, fg)
	return img
