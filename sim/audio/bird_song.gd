class_name BirdSong
extends RefCounted
## Gli uccelli stanno sugli alberi, non addosso al giocatore.
## Logica pura: sceglie gli alberi dove sono posati gli uccelli che si sentono
## (i "posatoi"), decide quando ognuno canta e fa volare via quelli che hanno qualcuno
## troppo vicino. L'autoload Audio fa suonare `cinguettio` dai posatoi e `frullo`
## quando uno stormo si alza; il coro di fondo (amb_uccelli) si sente solo quanto
## è fitto il bosco lì intorno (`bed_amount`).
## Lo stato è solo audio, rinasce da sé: non si salva.

## Fin dove si sentono gli uccelli posati (m).
const HEAR_RADIUS := 45.0
## Se qualcuno arriva più vicino di così all'albero, lo stormo si alza e se ne va.
const SHY_RADIUS := 8.0
## Un nuovo posatoio non si sceglie più vicino di così a chi ascolta: gli uccelli
## non si posano vicino alle persone.
const SETTLE_MIN := 14.0
## Quanti alberi abitati al massimo intorno a chi ascolta.
const MAX_PERCHES := 4
## Un albero ogni quanti dentro HEAR_RADIUS ha uno stormo (pochi alberi = pochi uccelli).
const TREES_PER_PERCH := 10
## Secondi in cui l'albero appena lasciato resta vuoto.
const FLED_COOLDOWN := 45.0
## Altezza della chioma, dove sono posati (m sopra la base dell'albero).
const PERCH_HEIGHT := 4.5
## Alberi entro HEAR_RADIUS per il coro di fondo al massimo.
const BED_TREES := 90.0
## Coro di fondo: quasi niente senza alberi, mai fortissimo nel bosco (il grosso
## lo fanno i posatoi, che hanno un posto preciso).
const BED_MIN := 0.04
const BED_MAX := 0.4

## Posizioni (base dell'albero) dove sono posati gli uccelli adesso.
var perches: Array[Vector3] = []
## Secondi al prossimo canto, uno per posatoio.
var _next_song: Array[float] = []
## Alberi lasciati da poco: posizione -> secondi in cui restano vuoti.
var _fled: Dictionary = {}


## Quanto coro di fondo (0..1) con `tree_count` alberi entro HEAR_RADIUS.
static func bed_amount(tree_count: int) -> float:
	return lerpf(BED_MIN, BED_MAX, clampf(float(tree_count) / BED_TREES, 0.0, 1.0))


## Quanti posatoi con `tree_count` alberi intorno e `day` (0 notte .. 1 giorno).
static func wanted_perches(tree_count: int, day: float) -> int:
	if day <= 0.05:
		return 0
	var n := int(ceil(float(tree_count) / TREES_PER_PERCH * day))
	return clampi(n, 0, MAX_PERCHES)


## Fa passare `dt` secondi. `listener` = chi ascolta (il giocatore), `trees` = gli alberi
## entro HEAR_RADIUS come li dà TerrainZones.trees_near(), `disturbers` = chi può
## spaventarli (il giocatore e gli abitanti), `day` = 0 notte .. 1 giorno.
## Restituisce {"flushed": posatoi lasciati di colpo (frullo d'ali),
## "songs": posatoi che cantano adesso}.
func update(listener: Vector3, trees: Array[Dictionary], disturbers: Array[Vector3], day: float,
		dt: float, rng: RandomNumberGenerator) -> Dictionary:
	var flushed: Array[Vector3] = []
	var songs: Array[Vector3] = []
	for key: Vector3 in _fled.keys():
		_fled[key] = float(_fled[key]) - dt
		if float(_fled[key]) <= 0.0:
			_fled.erase(key)
	var wanted := wanted_perches(trees.size(), day)
	# chi se ne va: spaventato da qualcuno vicino, troppo lontano per sentirlo, o è notte
	var i := perches.size() - 1
	while i >= 0:
		var p := perches[i]
		var scared := _near_anyone(p, disturbers, SHY_RADIUS)
		if scared or _flat_distance(p, listener) > HEAR_RADIUS * 1.2 or i >= wanted:
			if scared:
				flushed.append(p)
				_fled[p] = FLED_COOLDOWN
			perches.remove_at(i)
			_next_song.remove_at(i)
		i -= 1
	# chi arriva: su un albero non troppo vicino a nessuno
	if perches.size() < wanted:
		var free: Array[Vector3] = []
		for t: Dictionary in trees:
			var pos: Vector3 = t.position
			if float(t.get("distance", _flat_distance(pos, listener))) < SETTLE_MIN:
				continue
			if perches.has(pos) or _fled.has(pos) or _near_anyone(pos, disturbers, SETTLE_MIN):
				continue
			free.append(pos)
		while perches.size() < wanted and not free.is_empty():
			var k := rng.randi_range(0, free.size() - 1)
			perches.append(free[k])
			_next_song.append(rng.randf_range(0.5, 4.0))
			free.remove_at(k)
	# chi canta
	for j in perches.size():
		_next_song[j] -= dt
		if _next_song[j] <= 0.0:
			songs.append(perches[j])
			_next_song[j] = rng.randf_range(1.5, 6.0) / maxf(day, 0.3)
	return {"flushed": flushed, "songs": songs}


static func _near_anyone(pos: Vector3, people: Array[Vector3], radius: float) -> bool:
	for q in people:
		if _flat_distance(pos, q) < radius:
			return true
	return false


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
