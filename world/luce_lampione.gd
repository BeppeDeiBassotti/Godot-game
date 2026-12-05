extends OmniLight3D
## La luce di un lampione della piazza: si accende al crepuscolo e si spegne all'alba,
## con una piccola dissolvenza. Messa da tools/modelli/genera_paese.py.
## Segue la stessa idea del sole (world/day_night.gd): di notte la luce diegetica
## (finestre, lampioni) è la protagonista (vedi docs/STILE.md).

## Energia a piena accensione.
const FULL_ENERGY := 2.2
## Ore di gioco (0..24) in cui è spenta del tutto / accesa del tutto.
const OFF_FROM_HOUR := 7.0
const OFF_UNTIL_HOUR := 17.0
const FADE_HOURS := 1.0


func _process(_delta: float) -> void:
	var h := GameClock.time.hour()
	var k := 0.0
	if h < OFF_FROM_HOUR - FADE_HOURS or h > OFF_UNTIL_HOUR + FADE_HOURS:
		k = 1.0
	elif h < OFF_FROM_HOUR:
		k = (OFF_FROM_HOUR - h) / FADE_HOURS
	elif h > OFF_UNTIL_HOUR:
		k = (h - OFF_UNTIL_HOUR) / FADE_HOURS
	light_energy = FULL_ENERGY * k
	visible = k > 0.01
