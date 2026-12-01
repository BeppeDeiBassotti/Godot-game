class_name CombatOverlay
extends Control
## Quello che si disegna sopra la vista quando si ha un'arma in mano (lo crea
## actors/player/hands.gd): il mirino a quattro tacche che si apre con la dispersione,
## il segno del colpo andato a segno, il cannocchiale del fucile da cecchino e i mirini
## meccanici (tacca e mirino delle armi da fuoco, il telaio del lanciamissili) quando si mira.
## Solo disegno: i numeri li passa chi lo usa.

## Secondi in cui resta il segno del colpo a segno.
const HIT_SECONDS := 0.18
const TICK := 7.0
const COLOR := Color(0.95, 0.93, 0.85, 0.85)
const SHADOW := Color(0, 0, 0, 0.55)
const HIT_COLOR := Color(1.0, 1.0, 1.0)
const DOWN_COLOR := Color(0.9, 0.25, 0.2)

## Apertura del mirino in pixel dal centro; < 0 = niente tacche (mani vuote, arma bianca).
var gap := -1.0
## Guardando nel cannocchiale.
var scoped := false
## Mirino mentre si mira senza cannocchiale: SIGHT_NONE, SIGHT_IRON (tacca e mirino del
## modello, qui solo il puntino) o SIGHT_TUBE (il telaio del lanciamissili).
var sight := SIGHT_NONE
## Carica di un colpo con un'arma bianca (0..1), < 0 = non sta caricando: un arco attorno
## al centro che si chiude man mano.
var charge := -1.0
const SIGHT_NONE := 0
const SIGHT_IRON := 1
const SIGHT_TUBE := 2
var _hit_left := 0.0
var _hit_down := false


func _ready() -> void:
	# anche le misure: con il solo set_anchors_preset il controllo resta grande 0×0 e il
	# centro finisce nell'angolo in alto a sinistra (cannocchiale spostato, mirino invisibile)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Un colpo è andato a segno (rosso se l'ha lasciato a terra).
func hit_marker(down := false) -> void:
	_hit_left = HIT_SECONDS
	_hit_down = down
	queue_redraw()


func _process(delta: float) -> void:
	if _hit_left > 0.0:
		_hit_left = maxf(0.0, _hit_left - delta)
		queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	if scoped:
		_draw_scope(c)
	elif sight == SIGHT_IRON:
		_draw_iron(c)
	elif sight == SIGHT_TUBE:
		_draw_tube(c)
	elif gap >= 0.0:
		var g := gap + 3.0
		for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var a := c + d * g
			var b := c + d * (g + TICK)
			draw_line(a + Vector2.ONE, b + Vector2.ONE, SHADOW, 2.0)
			draw_line(a, b, COLOR, 2.0)
	if charge >= 0.0:
		var full := charge >= 0.999
		draw_arc(c, 14.0, -PI / 2.0, -PI / 2.0 + TAU * maxf(charge, 0.02), 32, SHADOW, 4.0)
		draw_arc(c, 14.0, -PI / 2.0, -PI / 2.0 + TAU * maxf(charge, 0.02), 32, DOWN_COLOR if full else COLOR, 2.0)
	if _hit_left > 0.0:
		var k := 5.0 + 4.0 * (_hit_left / HIT_SECONDS)
		var col := DOWN_COLOR if _hit_down else HIT_COLOR
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + d * 4.0, c + d * (4.0 + k), col, 2.0)


func _draw_scope(c: Vector2) -> void:
	var r := minf(size.x, size.y) * 0.46
	var black := Color(0, 0, 0)
	# tutto nero fuori dal cerchio del cannocchiale
	draw_rect(Rect2(0, 0, c.x - r, size.y), black)
	draw_rect(Rect2(c.x + r, 0, size.x - c.x - r, size.y), black)
	var steps := 48
	for i in steps:
		var a0 := TAU * i / steps
		var a1 := TAU * (i + 1) / steps
		var p0 := c + Vector2(cos(a0), sin(a0)) * r
		var p1 := c + Vector2(cos(a1), sin(a1)) * r
		var far0 := c + Vector2(cos(a0), sin(a0)) * r * 3.0
		var far1 := c + Vector2(cos(a1), sin(a1)) * r * 3.0
		draw_colored_polygon(PackedVector2Array([p0, far0, far1, p1]), black)
	draw_arc(c, r, 0.0, TAU, 64, Color(0.05, 0.05, 0.05), 6.0)
	var line := Color(0.05, 0.05, 0.05, 0.9)
	draw_line(c + Vector2(-r, 0), c + Vector2(-8, 0), line, 2.0)
	draw_line(c + Vector2(8, 0), c + Vector2(r, 0), line, 2.0)
	draw_line(c + Vector2(0, -r), c + Vector2(0, -8), line, 2.0)
	draw_line(c + Vector2(0, 8), c + Vector2(0, r), line, 2.0)
	for i in range(1, 5):
		draw_line(c + Vector2(-4, i * r / 10.0), c + Vector2(4, i * r / 10.0), line, 1.0)
	draw_circle(c, 1.5, Color(0.8, 0.1, 0.1))


## Mirando con tacca e mirino (quelli veri li ha il modello dell'arma, al centro della
## vista): solo un puntino che dice dove va il colpo.
## Il mirino meccanico delle armi da fuoco senza cannocchiale: la tacca di mira dietro
## (una piastra con l'intaglio a U) e il mirino davanti (un'asticella con le due
## orecchie di protezione), allineati in modo che la punta dell'asticella sia il centro.
func _draw_iron(c: Vector2) -> void:
	var dark := Color(0.07, 0.07, 0.07, 0.92)
	var edge := Color(0.35, 0.33, 0.3, 0.9)
	var s := minf(size.x, size.y) / 720.0
	# mirino davanti: asticella e orecchie
	var post := 3.5 * s
	draw_rect(Rect2(c.x - post, c.y, post * 2.0, 45.0 * s), dark)
	for side: float in [-1.0, 1.0]:
		var x := c.x + side * 24.0 * s
		draw_rect(Rect2(x - 2.5 * s, c.y - 8.0 * s, 5.0 * s, 53.0 * s), dark)
	draw_rect(Rect2(c.x - 26.5 * s, c.y + 34.0 * s, 53.0 * s, 11.0 * s), dark)
	# tacca di mira dietro: piastra larga con l'intaglio a U, più vicina all'occhio
	var notch := 13.0 * s
	var top := c.y + 4.0 * s
	var bottom := c.y + 70.0 * s
	var half := 120.0 * s
	draw_rect(Rect2(c.x - half, top, half - notch, bottom - top), dark)
	draw_rect(Rect2(c.x + notch, top, half - notch, bottom - top), dark)
	draw_rect(Rect2(c.x - notch, c.y + 30.0 * s, notch * 2.0, bottom - c.y - 30.0 * s), dark)
	draw_arc(Vector2(c.x, c.y + 30.0 * s), notch, 0.0, PI, 12, dark, 2.0)
	draw_line(Vector2(c.x - half, top), Vector2(c.x - notch, top), edge, 1.5)
	draw_line(Vector2(c.x + notch, top), Vector2(c.x + half, top), edge, 1.5)
	# un puntino chiaro sulla punta, per vederla anche contro il buio
	draw_circle(c, 1.8 * maxf(s, 1.0), COLOR)


## Il mirino meccanico del lanciamissili: un telaio quadrato con la croce e le tacche
## della distanza sotto (il tubo si sposta di lato e non copre la vista).
func _draw_tube(c: Vector2) -> void:
	var dark := Color(0.08, 0.08, 0.08, 0.85)
	var s := minf(size.x, size.y) / 720.0
	var r := 70.0 * s
	draw_rect(Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), dark, false, 3.0)
	draw_line(c + Vector2(-r, 0), c + Vector2(-10, 0), dark, 2.0)
	draw_line(c + Vector2(10, 0), c + Vector2(r, 0), dark, 2.0)
	draw_line(c + Vector2(0, -r), c + Vector2(0, -10), dark, 2.0)
	for i in range(1, 4):
		var y := c.y + i * r / 4.0
		var half := (14.0 - i * 3.0) * s
		draw_line(Vector2(c.x - half, y), Vector2(c.x + half, y), dark, 2.0)
	draw_arc(c, 4.0, 0.0, TAU, 16, COLOR, 1.5)
