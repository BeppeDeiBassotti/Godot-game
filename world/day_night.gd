extends DirectionalLight3D
## Ruota il sole in base all'ora di GameClock e dà al cielo, alla nebbia e alla luce
## l'atmosfera del momento: giornata serena, velata o nebbiosa (scelta per giorno,
## sempre uguale a parità di giorno) e notte blu con le luci diegetiche in primo piano.
## Vedi docs/STILE.md, sezione "Luce, nebbia e cielo".

@export var day_energy := 1.35
@export var night_energy := 0.05

## Il meteo del giorno lo decide Weather.for_day() (sim/world/weather.gd).
## Valori per meteo: cima del cielo, orizzonte, colore e densità della nebbia, luce
## ambiente (quanta e di che colore), moltiplicatore del sole, colore del sole.
## Di giorno il sole è caldo e l'ambiente (le ombre) freddo ma tenue: il contrasto
## caldo/freddo tiene leggibili pelle, intonaci e legno, che prima l'azzurro del cielo
## schiacciava tutti nello stesso grigio-blu (docs/STILE.md, sezione 5).
const WEATHER := {
	Weather.Kind.SERENO: {
		"top": Color(0.26, 0.48, 0.82), "horizon": Color(0.72, 0.82, 0.90),
		"fog": Color(0.70, 0.78, 0.86), "density": 0.0008, "ambient": 0.38,
		"ambient_color": Color(0.66, 0.68, 0.74), "sun": 1.2, "sun_color": Color(1.0, 0.88, 0.72),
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
const NIGHT_AMBIENT := 0.25
## Di notte l'ambiente viene tutto dal cielo, come prima della luce nuova (all'utente
## piaceva di più: più calda); questo colore conta solo nel crepuscolo.
const NIGHT_AMBIENT_COLOR := Color(0.46, 0.56, 0.86)
## Quanta luce ambiente viene dal cielo (il resto è il colore "ambient_color"): tutta
## dal cielo azzurro tingeva di blu ogni ombra.
const SKY_AMBIENT_SHARE := 0.3
## Esposizione: di giorno un filo sotto 1 (il lastricato chiaro al sole non si brucia),
## di notte più alta, perché il tonemap AgX schiaccia gli scuri e i lampioni sparivano.
const DAY_EXPOSURE := 0.92
const NIGHT_EXPOSURE := 1.35
## Saturazione: di notte più alta, così la luce gialla di finestre e lampioni resta calda
## (AgX la sbiadisce).
const DAY_SATURATION := 1.12
const NIGHT_SATURATION := 1.4
const DUSK_HORIZON := Color(0.86, 0.56, 0.40)
## La luna: luce fredda e debole (night_energy), sempre dall'alto.
const MOON_COLOR := Color(0.62, 0.72, 1.0)
## Il "cielo sotto l'orizzonte" che dà luce ambiente da sotto: di notte si spegne, se no
## gli oggetti sembrano illuminati dal basso.
const NIGHT_GROUND := Color(0.03, 0.035, 0.05)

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


func _process(_delta: float) -> void:
	var h := GameClock.time.hour()
	# 6:00 alba (orizzonte est), 12:00 zenit, 18:00 tramonto.
	var angle := (h - 6.0) / 24.0 * TAU
	var height := sin(angle)
	# di notte la luce è la luna, dalla parte opposta e sempre dall'alto: prima il sole
	# sotto l'orizzonte continuava a illuminare tutto da sotto in su
	var sky_angle := angle if height >= 0.0 else angle + PI
	rotation = Vector3(-sky_angle, deg_to_rad(-30.0), 0.0)
	var day := clampf(height * 2.0, 0.0, 1.0)
	var w: Dictionary = WEATHER[Weather.for_day(GameClock.time.day())]
	light_energy = lerpf(night_energy, day_energy * float(w["sun"]), day)
	if height >= 0.0:
		light_color = (w["sun_color"] as Color).lerp(Color(1.0, 0.72, 0.5), clampf(1.0 - absf(height) * 3.0, 0.0, 1.0) * day)
	else:
		light_color = MOON_COLOR
	if _env == null:
		return
	var now := GameClock.time.total_hours
	if absf(now - _last_atmosphere_hour) < ATMOSPHERE_STEP_HOURS:
		return
	_last_atmosphere_hour = now
	# L'atmosfera cambia più piano della luce diretta: il crepuscolo dura un po'.
	var atm := smoothstep(-0.12, 0.4, height)
	var dusk := clampf(1.0 - absf(height - 0.05) * 4.0, 0.0, 1.0)
	_env.fog_light_color = NIGHT_FOG.lerp(w["fog"], atm)
	_env.fog_density = lerpf(NIGHT_FOG_DENSITY, float(w["density"]), atm)
	_env.ambient_light_energy = lerpf(NIGHT_AMBIENT, float(w["ambient"]), atm)
	_env.ambient_light_color = NIGHT_AMBIENT_COLOR.lerp(w["ambient_color"], atm)
	_env.ambient_light_sky_contribution = lerpf(1.0, SKY_AMBIENT_SHARE, atm)
	_env.tonemap_exposure = lerpf(NIGHT_EXPOSURE, DAY_EXPOSURE, atm)
	_env.adjustment_saturation = lerpf(NIGHT_SATURATION, DAY_SATURATION, atm)
	if _sky != null:
		_sky.sky_top_color = NIGHT_TOP.lerp(w["top"], atm)
		var hor: Color = NIGHT_HORIZON.lerp(w["horizon"], atm)
		hor = hor.lerp(DUSK_HORIZON, dusk * 0.5)
		_sky.sky_horizon_color = hor
		_sky.ground_horizon_color = hor.lerp(NIGHT_GROUND, 1.0 - atm)
		_sky.ground_bottom_color = NIGHT_GROUND.lerp(_day_ground, atm)
