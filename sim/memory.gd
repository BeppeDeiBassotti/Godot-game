class_name Memory
extends RefCounted
## Un fatto ricordato da un NPC: "chi ha fatto cosa, dove, quando".
## Le voci sono Memory passate di bocca in bocca con retold().

enum Source { SEEN, HEARD, DEDUCED }

var id: StringName
var subject: StringName          # chi
var verb: StringName             # cosa: &"took", &"lied_about", &"went_to"
var object: StringName           # cosa/chi è coinvolto
var place: StringName
var game_time: float = 0.0       # ore di gioco totali (vedi GameTime)
var source: Source = Source.SEEN
var heard_from: StringName = &""
## Chi ha messo in giro il fatto per primo (il testimone o chi l'ha inventato).
var origin: StringName = &""
var reliability: float = 1.0     # 0..1
var emotional_weight: float = 0.0  # -100..100
var salience: float = 1.0        # decade nel tempo
var is_true: bool = true         # nascosto agli NPC: serve a debug e storylet
var times_retold: int = 0
## Chi l'ha fatto ha già chiesto scusa per questo fatto (le scuse valgono una volta).
var apologized: bool = false


## Chiave che identifica "lo stesso fatto" a prescindere da chi lo racconta.
func key() -> String:
	return "%s|%s|%s" % [subject, verb, object]


## Copia del ricordo come la racconterebbe `by`, con deformazione casuale.
## `distortion` è la probabilità (0..1) che un dettaglio cambi.
func retold(by: StringName, distortion: float, rng: RandomNumberGenerator) -> Memory:
	var copy := Memory.new()
	copy.id = id
	copy.subject = subject
	copy.verb = verb
	copy.object = object
	copy.place = place
	copy.game_time = game_time
	copy.emotional_weight = emotional_weight
	copy.is_true = is_true
	copy.source = Source.HEARD
	copy.heard_from = by
	copy.origin = origin if origin != &"" else by
	copy.reliability = reliability * 0.8
	copy.salience = 1.0
	copy.times_retold = times_retold + 1
	if rng.randf() < distortion:
		# TODO(milestone 4): cambiare anche luogo/oggetto/colpevole, non solo esagerare.
		copy.emotional_weight = clampf(emotional_weight * 1.5, -100.0, 100.0)
	return copy


func _to_string() -> String:
	return "<Memory %s @%s rel=%.2f sal=%.2f>" % [key(), place, reliability, salience]
