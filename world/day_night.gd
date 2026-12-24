extends DirectionalLight3D
## Ruota il sole in base all'ora di GameClock e dà al cielo, alla nebbia e alla luce
## l'atmosfera del momento: giornata serena, velata o nebbiosa (scelta per giorno,
## sempre uguale a parità di giorno) e notte blu con le luci diegetiche in primo piano.
## Vedi docs/STILE.md, sezione "Luce, nebbia e cielo".

@export var day_energy := 1.35
@export var night_energy := 0.16

## Il meteo del giorno lo decide Weather.for_day() (sim/world/weather.gd).
## Valori per meteo: cima del cielo, orizzonte, colore e densità della nebbia, luce
## ambiente (quanta e di che colore), moltiplicatore del sole, colore del sole.
## Di giorno il sole è caldo e l'ambiente (le ombre) freddo ma tenue: il contrasto
## caldo/freddo tiene leggibili pelle, intonaci e legno, che prima l'azzurro del cielo
## schiacciava tutti nello stesso grigio-blu (docs/STILE.md, sezione 5).
const WEATHER := {
	Weather.Kind.SERENO: {
		"top": Color(0.22, 0.5, 0.88), "horizon": Color(0.72, 0.86, 0.96),
		"fog": Color(0.78, 0.87, 0.96), "density": 0.0012, "ambient": 0.62,
		"ambient_color": Color(0.8, 0.84, 0.92), "sun": 1.04, "sun_color": Color(1.0, 0.94, 0.82),
	},
	Weather.Kind.VELATO: {
		"top": Color(0.50, 0.57, 0.64), "horizon": Color(0.72, 0.75, 0.77),
		"fog": Color(0.66, 0.71, 0.76), "density": 0.005, "ambient": 0.5,
		"ambient_color": Color(0.64, 0.66, 0.7), "sun": 0.85, "sun_color": Color(0.98, 0.93, 0.86),
	},
	Weather.Kind.NEBBIOSO: {
		"top": Color(0.62, 0.65, 0.68), "horizon": Color(0.70, 0.72, 0.74),
		"fog": Color(0.70, 0.72, 0.74), "density": 0.012, "ambient": 0.55,
		"ambient_color": Color(0.66, 0.68, 0.7), "sun": 0.55, "sun_color": Color(0.94, 0.92, 0.9),
	},
}
const NIGHT_TOP := Color(0.05, 0.07, 0.13)
const NIGHT_HORIZON := Color(0.14, 0.18, 0.27)
const NIGHT_FOG := Color(0.20, 0.24, 0.34)
const NIGHT_FOG_DENSITY := 0.010
const NIGHT_AMBIENT := 0.42
## Di notte l'ambiente viene tutto dal cielo, come prima della luce nuova (all'utente
## piaceva di più: più calda); questo colore conta solo nel crepuscolo.
const NIGHT_AMBIENT_COLOR := Color(0.46, 0.56, 0.86)
## Quanta luce ambiente viene dal cielo (il resto è il colore "ambient_color"): tutta
## dal cielo azzurro tingeva di blu ogni ombra.
const SKY_AMBIENT_SHARE := 0.25
## Esposizione: di giorno un filo sotto 1 (il lastricato chiaro al sole non si brucia),
## di notte più alta, perché il tonemap AgX schiaccia gli scuri e i lampioni sparivano.
const DAY_EXPOSURE := 1.0
const NIGHT_EXPOSURE := 1.35
## Saturazione: di notte più alta, così la luce gialla di finestre e lampioni resta calda
## (AgX la sbiadisce).
const DAY_SATURATION := 1.28
const NIGHT_SATURATION := 1.4
## Al tramonto anche le ombre si scaldano: di questo colore, fino a questa parte.
const DUSK_AMBIENT := Color(0.98, 0.7, 0.6)
const DUSK_AMBIENT_SHARE := 0.6
const DUSK_HORIZON := Color(0.86, 0.56, 0.40)
## La luna: luce fredda e debole (night_energy), sempre dall'alto.
const MOON_COLOR := Color(0.62, 0.72, 1.0)
## Il "cielo sotto l'orizzonte" che dà luce ambiente da sotto: di notte si spegne, se no
## gli oggetti sembrano illuminati dal basso.
const NIGHT_GROUND := Color(0.03, 0.035, 0.05)

## Il giro del sole, basso come d'autunno in montagna: da sud-est a sud-ovest, dove la valle
## è aperta (a est e a ovest i versanti salgono a 40° e terrebbero la piazza in ombra tutto
## il giorno). Gradi da sud all'alba e al tramonto, e altezza a mezzogiorno.
const SUN_SWEEP := 40.0
const SUN_NOON := 52.0
## Sotto 1 il sole sale in fretta al mattino e scende in fretta la sera: il paese è al sole
## all'incirca dalle 8 alle 16.
const SUN_RISE_CURVE := 0.7
## Tra queste altezze del sole (seno) l'atmosfera va da notte a giorno: a -0,4 sono circa le
## 19:30, così dopo il tramonto resta un'ora e mezza di crepuscolo.
const ATM_NIGHT := -0.4
const ATM_DAY := 0.32

## Dentro una stanza con la lampada accesa l'ambiente è questo: senza, chi dà le spalle alla
## lampada è una sagoma nera. Lo chiede world/luci_stanze.gd con `lamp_glow` (0 o 1).
const LAMP_AMBIENT_COLOR := Color(1.0, 0.8, 0.62)
const LAMP_AMBIENT := 0.32
const LAMP_FADE_SECONDS := 0.4
var lamp_glow := 0.0
var _lamp_now := 0.0
## [energia, colore, quota dal cielo] dell'ambiente di quest'ora, prima della lampada.
var _ambient: Array = [0.4, Color.WHITE, 1.0]

var _env: Environment
var _sky: ProceduralSkyMaterial
var _day_ground := Color(0.25, 0.27, 0.26)
## Ora (in ore di gioco) dell'ultimo aggiornamento di cielo e nebbia.
var _last_atmosphere_hour: float = -1000.0

## Cielo e nebbia si aggiornano al massimo una volta per minuto di gioco
## (circa un secondo reale): cambiare il cielo fa ricalcolare la luce
## del cielo alla scheda video, farlo a ogni fotogramma pesa.
const ATMOSPHERE_STEP_HOURS := 1.0 / 60.0


func _ready() -> void:
	add_to_group(&"sole")
	var we := get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we == null or we.environment == null:
		return
	# Copie: le risorse della scena non vanno modificate.
	_env = we.environment.duplicate()
	we.environment = _env
	CornerShade.apply(_env, CornerShade.is_enabled())
	if _env.sky != null and _env.sky.sky_material is ProceduralSkyMaterial:
		_env.sky = _env.sky.duplicate()
		_sky = _env.sky.sky_material.duplicate() as ProceduralSkyMaterial
		_env.sky.sky_material = _sky
		_day_ground = _sky.ground_bottom_color


## Verso dove va la luce quando il sole è all'angolo `angle` del suo giro (0 = alba).
static func light_basis(angle: float) -> Basis:
	var high := deg_to_rad(SUN_NOON) * pow(maxf(sin(angle), 0.0), SUN_RISE_CURVE)
	var side := deg_to_rad(SUN_SWEEP) * cos(angle)
	var to_sun := Vector3(sin(side) * cos(high), sin(high), cos(side) * cos(high))
	return Basis.looking_at(-to_sun)


func _process(delta: float) -> void:
	var h := GameClock.time.hour()
	# 6:00 alba (orizzonte est), 12:00 zenit, 18:00 tramonto.
	var angle := (h - 6.0) / 24.0 * TAU
	var height := sin(angle)
	# di notte la luce è la luna, dalla parte opposta e sempre dall'alto: prima il sole
	# sotto l'orizzonte continuava a illuminare tutto da sotto in su
	var sky_angle := angle if height >= 0.0 else angle + PI
	basis = light_basis(sky_angle)
	var day := clampf(height * 2.0, 0.0, 1.0)
	var w: Dictionary = WEATHER[Weather.for_day(GameClock.time.day())]
	# al tramonto la luna entra piano: le due luci si passano il posto senza salti
	var moon := night_energy * smoothstep(0.0, 0.35, -height)
	light_energy = maxf(moon, day_energy * float(w["sun"]) * day)
	if height >= 0.0:
		light_color = (w["sun_color"] as Color).lerp(Color(1.0, 0.72, 0.5), clampf(1.0 - absf(height) * 3.0, 0.0, 1.0) * day)
	else:
		light_color = MOON_COLOR
	if _env == null:
		return
	if not is_equal_approx(_lamp_now, lamp_glow):
		_lamp_now = move_toward(_lamp_now, lamp_glow, delta / LAMP_FADE_SECONDS)
		_apply_ambient()
	var now := GameClock.time.total_hours
	if absf(now - _last_atmosphere_hour) < ATMOSPHERE_STEP_HOURS:
		return
	_last_atmosphere_hour = now
	# L'atmosfera cambia più piano della luce diretta: il crepuscolo dura un po'.
	var atm := smoothstep(ATM_NIGHT, ATM_DAY, height)
	var dusk := clampf(1.0 - absf(height + 0.02) * 3.2, 0.0, 1.0)
	_env.fog_light_color = NIGHT_FOG.lerp(w["fog"], atm)
	_env.fog_density = lerpf(NIGHT_FOG_DENSITY, float(w["density"]), atm)
	_ambient = [lerpf(NIGHT_AMBIENT, float(w["ambient"]), atm), NIGHT_AMBIENT_COLOR.lerp(w["ambient_color"], atm).lerp(DUSK_AMBIENT, dusk * DUSK_AMBIENT_SHARE),
		lerpf(1.0, SKY_AMBIENT_SHARE, atm)]
	_apply_ambient()
	_env.tonemap_exposure = lerpf(NIGHT_EXPOSURE, DAY_EXPOSURE, atm)
	_env.adjustment_saturation = lerpf(NIGHT_SATURATION, DAY_SATURATION, atm)
	if _sky != null:
		_sky.sky_top_color = NIGHT_TOP.lerp(w["top"], atm)
		var hor: Color = NIGHT_HORIZON.lerp(w["horizon"], atm)
		hor = hor.lerp(DUSK_HORIZON, dusk * 0.7)
		_sky.sky_horizon_color = hor
		_sky.ground_horizon_color = hor.lerp(NIGHT_GROUND, 1.0 - atm)
		_sky.ground_bottom_color = NIGHT_GROUND.lerp(_day_ground, atm)


## L'ambiente dell'ora, con sopra quello della lampada quando è più forte (di notte).
func _apply_ambient() -> void:
	var k := _lamp_now if float(_ambient[0]) < LAMP_AMBIENT or float(_ambient[2]) > 0.5 else 0.0
	_env.ambient_light_energy = lerpf(_ambient[0], LAMP_AMBIENT, k)
	_env.ambient_light_color = (_ambient[1] as Color).lerp(LAMP_AMBIENT_COLOR, k)
	_env.ambient_light_sky_contribution = lerpf(_ambient[2], 0.0, k)
