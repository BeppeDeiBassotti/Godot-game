class_name AudioBirds
extends RefCounted
## Aiutante di Audio (autoload/audio.gd): gli uccelli posati sugli alberi intorno al
## giocatore. Ogni mezzo secondo chiede a BirdSong (sim/audio/bird_song.gd) dove sono
## posati e chi canta, e fa suonare `cinguettio` dalla chioma di quell'albero (o `frullo`
## quando uno stormo si alza perché qualcuno è arrivato troppo vicino).

const INTERVAL := 0.5
## Volume di un cinguettio e di un frullo (dB) e fin dove si sentono.
const SONG_DB := -10.0
const FLUSH_DB := -4.0
## Il bus dell'ambiente (Audio.BUS_AMBIENT): il cursore "Ambiente" regola anche gli uccelli.
const BUS := &"Ambiente"

var song := BirdSong.new()
## Alberi entro BirdSong.HEAR_RADIUS dall'ultimo controllo: li usa il coro di fondo.
var tree_count := 0
var _left := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()


func update(audio: Node, delta: float, day: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	var dt := INTERVAL - _left
	_left = INTERVAL
	var camera := audio.get_viewport().get_camera_3d()
	if camera == null or not camera.is_inside_tree():
		return
	var listener := camera.global_position
	var trees := TerrainZones.shared().trees_near(listener, BirdSong.HEAR_RADIUS)
	tree_count = trees.size()
	var people: Array[Vector3] = []
	for c in audio.get_tree().get_nodes_in_group(&"character"):
		var n := c as Node3D
		if n != null and n.global_position.distance_to(listener) < BirdSong.HEAR_RADIUS * 1.3:
			people.append(n.global_position)
	var out := song.update(listener, trees, people, day, dt, _rng)
	var up := Vector3.UP * BirdSong.PERCH_HEIGHT
	for p: Vector3 in out.flushed:
		audio.play_at(&"frullo", p + up, FLUSH_DB, BirdSong.HEAR_RADIUS, 0.1, BUS)
	for p: Vector3 in out.songs:
		audio.play_at(&"cinguettio", p + up, SONG_DB, BirdSong.HEAR_RADIUS, 0.12, BUS)
