@tool
class_name Scritta
extends MeshInstance3D
## Una scritta in rilievo su un cartello o un'insegna: lettere piene, col loro spessore,
## illuminate come il legno e la pietra attorno. Al posto dei Label3D, che sembrano testo
## appiccicato sopra. Il testo, il carattere e il colore si cambiano nell'Ispettore.
##
## Il davanti guarda +Z e l'origine è il centro della scritta, sulla superficie della tavola.

## I caratteri (assets/font/, tutti a licenza libera): uno per mano, non uno per cartello.
const LETTERINGS := {
	&"intaglio": {"font": "Acme-Regular.ttf"},  # scavato nel legno: paese e segnavia
	&"pennello": {"font": "PermanentMarker-Regular.ttf"},  # vernice data in fretta: divieti, arena
	&"osteria": {"font": "Almendra-Bold.ttf"},
	&"bottega": {"font": "Lobster-Regular.ttf"},
	&"lapide": {"font": "Cinzel.ttf", "weight": 800},  # scolpito nella pietra: municipio
	&"smalto": {"font": "Oswald.ttf", "weight": 600},  # targhe di metallo: carabinieri, fermata
}
const DIR := "res://assets/font/"
const FONT_SIZE := 32
## Ogni quanti punti spezzare le curve: alto = lettere sfaccettate e leggere.
const CURVE_STEP := 4.0
## Oltre questa distanza non si legge più niente: non si disegna.
const VISIBLE_RANGE := 45.0

static var _fonts := {}

@export_multiline var text := "":
	set(value):
		text = value
		_rebuild()
@export var lettering: StringName = &"intaglio":
	set(value):
		lettering = value
		_rebuild()
## Altezza delle maiuscole, in metri.
@export_range(0.02, 1.0, 0.005) var height := 0.15:
	set(value):
		height = value
		_rebuild()
## Se non è zero, la scritta si rimpicciolisce per stare in questa larghezza (metri).
@export var max_width := 0.0:
	set(value):
		max_width = value
		_rebuild()
@export var color := Color(0.9, 0.84, 0.69):
	set(value):
		color = value
		_rebuild()
## Quanto sporgono le lettere, in metri.
@export_range(0.002, 0.1, 0.001) var relief := 0.012:
	set(value):
		relief = value
		_rebuild()


## Una scritta nuova da codice (i cartelli costruiti a runtime).
static func make(words: String, hand: StringName, tall: float, tint: Color, wide := 0.0) -> Scritta:
	var out := Scritta.new()
	out.text = words
	out.lettering = hand
	out.height = tall
	out.color = tint
	out.max_width = wide
	return out


func _ready() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = VISIBLE_RANGE
	_rebuild()


static func _font(hand: StringName) -> Font:
	if _fonts.has(hand):
		return _fonts[hand]
	var data: Dictionary = LETTERINGS.get(hand, LETTERINGS[&"intaglio"])
	var font: Font = load(DIR + String(data["font"]))
	if data.has("weight"):
		var bold := FontVariation.new()
		bold.base_font = font
		bold.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): int(data["weight"])}
		font = bold
	_fonts[hand] = font
	return font


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if text.strip_edges().is_empty():
		mesh = null
		return
	var font := _font(lettering)
	var letters := TextMesh.new()
	letters.font = font
	letters.font_size = FONT_SIZE
	letters.curve_step = CURVE_STEP
	letters.text = text
	letters.line_spacing = -FONT_SIZE * 0.12
	# le maiuscole sono alte circa 0,7 volte il carattere
	letters.pixel_size = height / (FONT_SIZE * 0.7)
	letters.depth = relief * 2.0  # la mesh è centrata: metà resta dentro la tavola
	var wide := letters.get_aabb().size.x
	if max_width > 0.0 and wide > max_width:
		letters.pixel_size *= max_width / wide
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.9
	letters.material = paint
	mesh = letters
