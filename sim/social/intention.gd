class_name Intention
extends RefCounted
## Un'intenzione sociale: qualcosa che un NPC vuole da una persona precisa ("fare pace
## con Rosa"), con il suo perché. Dati semplici e salvabili; quando nasce, quanto è
## forte e quando si spegne lo decide SocialIntentions. Un'intenzione non comanda il
## corpo: fa nascere un obiettivo o pesa una scelta. Vedi docs/schede/08_intenzioni_sociali.md.

## I tipi (StringName, così si scrivono anche nei .tres: GoalDefinition.intention).
const THANK := &"thank"            ## ringraziare, ricambiare un bene ricevuto
const BE_WITH := &"be_with"        ## stare un po' insieme a qualcuno che stima
const MAKE_PEACE := &"make_peace"  ## ricucire con qualcuno a cui teneva
const HELP := &"help"              ## dare una mano a chi è fermo con qualcosa
const TELL_OFF := &"tell_off"      ## andare a dirglielo in faccia
const BADMOUTH := &"badmouth"      ## parlarne male con gli altri
const AVOID := &"avoid"            ## tenersi alla larga
const COURT := &"court"            ## cercarlo perché gli piace: lo invita, spera
const SPITE := &"spite"            ## fargli un dispetto: portargli via qualcosa di nascosto

## Come si legge in F3: "vuole: fare pace con Rosa".
const LABELS := {
	THANK: "ringraziare %s",
	BE_WITH: "stare un po' con %s",
	MAKE_PEACE: "fare pace con %s",
	HELP: "dare una mano a %s",
	TELL_OFF: "dirne quattro a %s",
	BADMOUTH: "parlare male di %s",
	AVOID: "stare alla larga da %s",
	SPITE: "fare un dispetto a %s",
	COURT: "farsi avanti con %s",
}

var kind: StringName
## Verso chi (id di un NPC o del giocatore).
var toward: StringName
## 0..100: quanto ci tiene adesso. Sotto SocialIntentions.MIN_STRENGTH si spegne.
var strength: float = 0.0
## La chiave (Memory.key()) del ricordo che la spiega, o "" se viene solo dal rapporto.
var reason: String = ""
var born_day: int = 0


func label(names: Dictionary = {}) -> String:
	return String(LABELS.get(kind, "%s")) % MemoryText.name_of(toward, names)


func to_dict() -> Dictionary:
	return {"kind": kind, "toward": toward, "strength": strength, "reason": reason, "born_day": born_day}


static func from_dict(d: Dictionary) -> Intention:
	var i := Intention.new()
	i.kind = StringName(d.get("kind", ""))
	i.toward = StringName(d.get("toward", ""))
	i.strength = float(d.get("strength", 0.0))
	i.reason = String(d.get("reason", ""))
	i.born_day = int(d.get("born_day", 0))
	return i
