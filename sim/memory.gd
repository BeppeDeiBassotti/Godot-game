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
## La cosa o la bestia di cui si tratta, quando l'oggetto del fatto è il suo padrone
## ("ha ammazzato Otto, il cane di Ottavio": object = ottavio, about = cane_ottavio).
var about: StringName = &""
var game_time: float = 0.0       # ore di gioco totali (vedi GameTime)
## Quando è successo la prima volta, se il fatto si è ripetuto (game_time tiene l'ultima);
## -1 = non si è ripetuto (vedi started()).
var first_time: float = -1.0
var source: Source = Source.SEEN
var heard_from: StringName = &""
## Quando l'ha saputo, se non c'era (una voce sentita ore dopo il fatto: game_time resta
## l'ora del fatto). -1 = l'ha saputo sul momento (vedi learned()).
var learned_time: float = -1.0
## Chi ha messo in giro il fatto per primo (il testimone o chi l'ha inventato).
var origin: StringName = &""
var reliability: float = 1.0     # 0..1
var emotional_weight: float = 0.0  # -100..100
var salience: float = 1.0        # decade nel tempo
var is_true: bool = true         # nascosto agli NPC: serve a debug e storylet
var times_retold: int = 0
## Quante volte è successo (scheda 24, A7): lo stesso fatto rifatto in un altro momento
## non fa un ricordo nuovo, fa salire questo conto (MemoryStore.add). Da HABIT_TIMES in su
## è un'abitudine ("ci salutiamo sempre") e dura di più.
var times: int = 1
## Chi l'ha fatto ha già chiesto scusa per questo fatto (le scuse valgono una volta).
var apologized: bool = false
## Cosa è cambiato rispetto a come è andata, passando di bocca in bocca
## (RumorDistortion.WEIGHT / PLACE / CULPRIT). Vuoto = raccontata com'era.
var distorted: Array[StringName] = []


## Chiave che identifica "lo stesso fatto" a prescindere da chi lo racconta.
func key() -> String:
	# due bestie dello stesso padrone sono due fatti diversi (Otto ammazzato non si fonde
	# con Ginevra ferita o ammazzata): la bestia entra nella chiave quando c'è
	if about != &"":
		return "%s|%s|%s|%s" % [subject, verb, object, about]
	return "%s|%s|%s" % [subject, verb, object]


## L'ora della prima volta (chi ha cominciato una rissa: Justice).
func started() -> float:
	return first_time if first_time >= 0.0 else game_time


## L'ora in cui chi ricorda l'ha saputo: quella del fatto, se non l'ha sentito dopo.
func learned() -> float:
	return learned_time if learned_time >= 0.0 else game_time


## Copia del ricordo come la racconterebbe `by`, con deformazione casuale.
## `distortion` è la probabilità (0..1) che un dettaglio cambi. `now`: l'ora in cui lo
## racconta (chi ascolta ricorda quando l'ha sentito, non solo quando è successo).
## Quanto pesa di più una voce esagerata, a ogni passaggio in cui scatta.
const EXAGGERATED := 1.5
## Chi l'ha appena raccontata ci ha messo del suo in questo passaggio (non si salva:
## serve solo a RumorDistortion.detail subito dopo retold()).
var just_distorted := false


func retold(by: StringName, distortion: float, rng: RandomNumberGenerator, now: float = -1.0) -> Memory:
	var copy := Memory.new()
	copy.id = id
	copy.subject = subject
	copy.verb = verb
	copy.object = object
	copy.place = place
	copy.about = about
	copy.game_time = game_time
	copy.first_time = first_time
	copy.emotional_weight = emotional_weight
	copy.is_true = is_true
	copy.source = Source.HEARD
	copy.heard_from = by
	copy.learned_time = now
	copy.origin = origin if origin != &"" else by
	copy.reliability = reliability * 0.8
	copy.salience = 1.0
	copy.times_retold = times_retold + 1
	copy.distorted = distorted.duplicate()
	if rng.randf() < distortion:
		# chi racconta esagera (fin dove, lo decide RumorDistortion.cap_weight); posto e
		# colpevole li cambia RumorDistortion
		copy.just_distorted = true
		copy.emotional_weight = clampf(emotional_weight * EXAGGERATED, -100.0, 100.0)
		if not copy.distorted.has(&"peso"):
			copy.distorted.append(&"peso")
	return copy


## Salvabile (R8): i nomi dei campi sono quelli della classe.
func to_dict() -> Dictionary:
	return {
		"id": String(id), "subject": String(subject), "verb": String(verb), "object": String(object),
		"place": String(place), "about": String(about), "game_time": game_time, "first_time": first_time, "source": Source.keys()[source],
		"heard_from": String(heard_from), "learned_time": learned_time, "origin": String(origin), "reliability": reliability,
		"emotional_weight": emotional_weight, "salience": salience, "is_true": is_true,
		"times_retold": times_retold, "times": times, "apologized": apologized, "distorted": SaveCodec.plain(distorted),
	}


static func from_dict(d: Dictionary) -> Memory:
	var m := Memory.new()
	m.id = StringName(d.get("id", ""))
	m.subject = StringName(d.get("subject", ""))
	m.verb = StringName(d.get("verb", ""))
	m.object = StringName(d.get("object", ""))
	m.place = StringName(d.get("place", ""))
	m.about = StringName(d.get("about", ""))
	m.game_time = float(d.get("game_time", 0.0))
	m.first_time = float(d.get("first_time", -1.0))
	m.source = Source.get(String(d.get("source", "SEEN")), Source.SEEN) as Source
	m.heard_from = StringName(d.get("heard_from", ""))
	m.learned_time = float(d.get("learned_time", -1.0))
	m.origin = StringName(d.get("origin", ""))
	m.reliability = float(d.get("reliability", 1.0))
	m.emotional_weight = float(d.get("emotional_weight", 0.0))
	m.salience = float(d.get("salience", 1.0))
	m.is_true = bool(d.get("is_true", true))
	m.times_retold = int(d.get("times_retold", 0))
	m.times = maxi(int(d.get("times", 1)), 1)
	m.apologized = bool(d.get("apologized", false))
	for tag: Variant in d.get("distorted", []):
		m.distorted.append(StringName(tag))
	return m


func _to_string() -> String:
	return "<Memory %s @%s rel=%.2f sal=%.2f>" % [key(), place, reliability, salience]
