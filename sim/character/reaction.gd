class_name Reaction
extends RefCounted
## Come l'ha presa un abitante dopo un'interazione: cosa PROVA e cosa MOSTRA (di
## solito la stessa cosa; chi maschera o chi è ferito nell'orgoglio mostra altro).
## La tiene la mente (`mind.reaction`); il corpo la disegna nella nuvoletta (cosa
## mostra) e sulla faccia (per un attimo cosa prova, poi cosa mostra). Le regole che
## la ricavano sono in ReactionRules. Salvabile (to_dict / from_dict).

enum Kind { NONE, LIKE, ANGER, ALARM, PUZZLED, TRUST_UP, TRUST_DOWN }

## Per F3 e per la nuvoletta.
const NAMES := {
	Kind.NONE: "niente", Kind.LIKE: "piacere", Kind.ANGER: "rabbia", Kind.ALARM: "allarme",
	Kind.PUZZLED: "perplesso", Kind.TRUST_UP: "si fida di più", Kind.TRUST_DOWN: "si fida di meno",
}

var felt: Kind = Kind.NONE
var shown: Kind = Kind.NONE
## Verso chi (di solito il giocatore).
var toward: StringName = &""
## Ora di gioco (totale) della reazione.
var at := 0.0
## Cresce a ogni reazione nuova: il corpo capisce così che deve mostrarla.
var serial := 0


## Vero se la faccia tradisce qualcosa: mostra altro da quello che prova.
func is_masked() -> bool:
	return felt != shown


func describe() -> String:
	if felt == shown:
		return NAMES[felt]
	return "%s (mostra: %s)" % [NAMES[felt], NAMES[shown]]


func to_dict() -> Dictionary:
	return {"felt": Kind.keys()[felt], "shown": Kind.keys()[shown], "toward": String(toward), "at": at, "serial": serial}


static func from_dict(d: Dictionary) -> Reaction:
	var r := Reaction.new()
	r.felt = Kind.get(String(d.get("felt", "NONE")), Kind.NONE) as Kind
	r.shown = Kind.get(String(d.get("shown", "NONE")), Kind.NONE) as Kind
	r.toward = StringName(d.get("toward", ""))
	r.at = float(d.get("at", 0.0))
	r.serial = int(d.get("serial", 0))
	return r
