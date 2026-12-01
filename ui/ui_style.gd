class_name UiStyle
extends RefCounted
## Colori e pezzi comuni dell'interfaccia di gioco (HUD, inventario, vista 3D,
## suggerimenti), secondo la sezione 6 di docs/STILE.md: fondo scuro
## semitrasparente, testo crema, giallo solo per evidenziare.

const TEXT := Color(0.85, 0.82, 0.74)
const TEXT_DIM := Color(0.6, 0.58, 0.5)
const HIGHLIGHT := Color(1.0, 0.85, 0.45)
const WARNING := Color(0.79, 0.54, 0.42)
const PANEL := Color(0.07, 0.08, 0.09, 0.84)
const CELL := Color(0.16, 0.16, 0.18, 0.88)
const EDGE := Color(0.85, 0.82, 0.74, 0.14)
const HEALTH := Color(0.72, 0.35, 0.29)
const STAMINA := Color(0.82, 0.74, 0.46)
const WEAR := Color(0.56, 0.69, 0.48)
const WEIGHT := Color(0.66, 0.61, 0.45)


## Il riquadro dei pannelli: fondo scuro, bordo sottile, angoli appena smussati.
static func panel_box(margin := 14.0, color := PANEL) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = EDGE
	s.set_border_width_all(1)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(margin)
	return s


## Un'etichetta con dimensione e colore.
static func label(text: String, size := 14, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## Il disegno di un tasto ("E", "Tab", "1"): bordo crema su fondo scuro.
static func keycap(text: String, size := 12) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0.45)
	s.border_color = TEXT
	s.set_border_width_all(1)
	s.set_corner_radius_all(4)
	s.content_margin_left = 6
	s.content_margin_right = 6
	s.content_margin_top = 0
	s.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", s)
	var l := label(text, size, TEXT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


## Una riga "tasto + cosa fa", per i suggerimenti e i piè di pagina.
static func key_hint(key: String, text: String, size := 12) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(keycap(key, size))
	row.add_child(label(text, size, TEXT_DIM))
	return row


## Una barra sottile (salute, peso, usura).
static func bar(color: Color, height := 5.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, height)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	bg.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(3)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fill)
	return b
