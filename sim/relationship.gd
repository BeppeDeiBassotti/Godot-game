class_name Relationship
extends RefCounted
## Cosa pensa un NPC di un altro personaggio (giocatore compreso).
## Asimmetrica: Rosa->Ernesto è diversa da Ernesto->Rosa.

## Punti di sospetto persi per ora di gioco.
const SUSPICION_DECAY_PER_HOUR := 2.0

var affection: float = 0.0   # -100..100: mi piace / non mi piace
var trust: float = 0.0       # -100..100: credo a quello che dice
## 0..100: quanto sospetta di questo personaggio (domande troppo vicine ai
## suoi segreti, bugie scoperte). Scende da solo col tempo.
var suspicion: float = 0.0
var tags: Array[StringName] = []  # &"owes_me_a_favor", &"lied_to_me", &"knows_my_secret"
var baseline_affection: float = 0.0
var baseline_trust: float = 0.0
## Ostilità a gradi (Hostility.Level) e ore che mancano prima che scenda di un grado.
var hostility: int = 0
var hostility_hours_left: float = 0.0
## Quante volte ti ha scoperto a rubargli qualcosa.
var thefts_seen: int = 0
## Quante volte ti ha trovato in casa sua senza permesso (VisitRules).
var intrusions: int = 0
## 0..100: quanto questa persona gli piace in un altro senso (Bonds). Cresce con le
## chiacchiere e le serate insieme, secondo l'intesa.
var attraction: float = 0.0
## 0..1: l'intesa che sente con questa persona, tirata a sorte la prima volta (-1 = mai).
var chemistry: float = -1.0
## Serate passate insieme da quando gli piace (Bonds).
var evenings: int = 0


static func create(start_affection: float, start_trust: float) -> Relationship:
	var r := Relationship.new()
	r.affection = start_affection
	r.trust = start_trust
	r.baseline_affection = start_affection
	r.baseline_trust = start_trust
	return r


func adjust(d_affection: float, d_trust: float) -> void:
	affection = clampf(affection + d_affection, -100.0, 100.0)
	trust = clampf(trust + d_trust, -100.0, 100.0)


## Come adjust(), ma lascia il segno: anche i valori di base si spostano di
## metà del cambiamento, così il ritorno lento non cancella tutto. Per le cose
## che contano (confidenze, insulti, bugie scoperte).
func adjust_lasting(d_affection: float, d_trust: float) -> void:
	adjust(d_affection, d_trust)
	baseline_affection = clampf(baseline_affection + d_affection * 0.5, -100.0, 100.0)
	baseline_trust = clampf(baseline_trust + d_trust * 0.5, -100.0, 100.0)


## Un gesto gentile: l'affetto sale di `d_affection` e la base di quella parte
## (`lasting`, 0..1), così non torna tutto indietro in poche ore (Warmth).
func warm(d_affection: float, lasting: float) -> void:
	adjust(d_affection, 0.0)
	baseline_affection = clampf(baseline_affection + d_affection * lasting, -100.0, 100.0)


## Lento ritorno verso i valori di base se non succede niente.
func drift_to_baseline(delta_hours: float, rate_per_hour: float = 0.5) -> void:
	affection = move_toward(affection, baseline_affection, rate_per_hour * delta_hours)
	trust = move_toward(trust, baseline_trust, rate_per_hour * delta_hours)
	suspicion = move_toward(suspicion, 0.0, SUSPICION_DECAY_PER_HOUR * delta_hours)


func add_suspicion(amount: float) -> void:
	suspicion = clampf(suspicion + amount, 0.0, 100.0)


func has_tag(tag: StringName) -> bool:
	return tag in tags


func add_tag(tag: StringName) -> void:
	if not has_tag(tag):
		tags.append(tag)


## Per il salvataggio (l'ostilità per nome, vedi Hostility.Level).
func to_dict() -> Dictionary:
	return {"affection": affection, "trust": trust, "suspicion": suspicion, "tags": tags.duplicate(),
		"baseline_affection": baseline_affection, "baseline_trust": baseline_trust,
		"hostility": Hostility.Level.keys()[hostility] if hostility >= 0 and hostility < Hostility.Level.size() else "NONE",
		"hostility_hours_left": hostility_hours_left, "thefts_seen": thefts_seen, "intrusions": intrusions,
		"attraction": attraction, "chemistry": chemistry, "evenings": evenings}


static func from_dict(d: Dictionary) -> Relationship:
	var r := Relationship.new()
	r.affection = float(d.get("affection", 0.0))
	r.trust = float(d.get("trust", 0.0))
	r.suspicion = float(d.get("suspicion", 0.0))
	r.tags = SaveCodec.names(d.get("tags", []))
	r.baseline_affection = float(d.get("baseline_affection", r.affection))
	r.baseline_trust = float(d.get("baseline_trust", r.trust))
	r.hostility = maxi(0, Hostility.Level.keys().find(String(d.get("hostility", "NONE"))))
	r.hostility_hours_left = float(d.get("hostility_hours_left", 0.0))
	r.thefts_seen = int(d.get("thefts_seen", 0))
	r.intrusions = int(d.get("intrusions", 0))
	r.attraction = float(d.get("attraction", 0.0))
	r.chemistry = float(d.get("chemistry", -1.0))
	r.evenings = int(d.get("evenings", 0))
	return r
