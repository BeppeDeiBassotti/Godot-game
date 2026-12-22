class_name AlarmNote
extends RefCounted
## Quello che UN abitante sa di un'emergenza (Alarm), e la parte che si è preso. Chi ha
## visto sa tutto; chi ha sentito il colpo sa solo "hanno sparato, là"; chi l'ha saputo da
## un grido sa quello che gridava l'altro, compreso cosa l'altro stava andando a fare:
## è così che si mettono d'accordo senza che nessuno li comandi.

enum Source { SAW, HEARD, TOLD }
const SOURCE_NAMES := {Source.SAW: "ha visto", Source.HEARD: "ha sentito", Source.TOLD: "gliel'hanno gridato"}
## Non sa con cosa.
const UNKNOWN_THREAT := -1

var source: Source = Source.HEARD
## Chi pensa sia stato (&"" = non lo sa), a chi, con cosa (ArmedRules.Threat o UNKNOWN_THREAT).
var culprit: StringName = &""
var victim: StringName = &""
var threat: int = UNKNOWN_THREAT
## Da chi l'ha saputo (solo TOLD).
var told_by: StringName = &""
## Quanti colpi ha contato.
var shots: int = 0
## La parte che si è preso (AlarmRules.Role) e quando.
var role: int = 0
var role_hour: float = -1.0
## Ore di gioco a cui decide / grida (-1 = niente in sospeso).
var decide_at: float = -1.0
var shout_at: float = -1.0
var shouts: int = 0
## Chi ha sentito dire che sta andando dall'autorità, e quando l'ha sentito.
var warner: StringName = &""
var warner_hour: float = -1.0
## Sa che l'autorità è stata avvertita.
var knows_warned := false
## È già andato a vedere.
var checked := false
## Chi ha trovato sul posto senza prove (gli ha chiesto conto).
var asked: StringName = &""
## Ha già avuto la sua risposta (AlarmTalk).
var answered := false
## Chi crede che non c'entri (gli ha creduto lui, o l'ha sentito gridare da chi gli ha creduto).
var cleared: StringName = &""
## L'hanno minacciato perché stia zitto: non grida, non va dall'autorità.
var silenced := false
## Le ha prese e ha risposto con le mani: i conti li ha regolati da sé (non denuncia, a
## meno che non le abbia prese di brutto).
var fought := false
## Il giocatore l'ha già fermato mentre correva dall'autorità (AlarmTalk): una volta sola.
var stopped := false
## Ha già interrogato chi ha colto sul fatto (AlarmTalk, "perché l'hai fatto?"): una volta sola.
var questioned := false
## È andato ad affrontare il colpevole e l'ha trovato, addosso o a distanza (AlarmBook.confronted): in
## quella rissa mena a mani nude (AlarmRules.bare_handed), non è roba sua.
var confronted := false


func knows_who() -> bool:
	return culprit != &""


func to_dict() -> Dictionary:
	return {
		"source": Source.keys()[source], "culprit": String(culprit), "victim": String(victim), "threat": threat,
		"told_by": String(told_by), "shots": shots, "role": AlarmRules.Role.keys()[role], "role_hour": role_hour,
		"decide_at": decide_at, "shout_at": shout_at, "shouts": shouts, "warner": String(warner),
		"warner_hour": warner_hour, "knows_warned": knows_warned, "checked": checked, "asked": String(asked), "answered": answered, "cleared": String(cleared), "silenced": silenced, "fought": fought, "stopped": stopped, "questioned": questioned, "confronted": confronted,
	}


static func from_dict(d: Dictionary) -> AlarmNote:
	var n := AlarmNote.new()
	n.source = maxi(Source.keys().find(String(d.get("source", "HEARD"))), 0) as Source
	n.culprit = StringName(d.get("culprit", ""))
	n.victim = StringName(d.get("victim", ""))
	n.threat = int(d.get("threat", UNKNOWN_THREAT))
	n.told_by = StringName(d.get("told_by", ""))
	n.shots = int(d.get("shots", 0))
	n.role = maxi(AlarmRules.Role.keys().find(String(d.get("role", "NONE"))), 0)
	n.role_hour = float(d.get("role_hour", -1.0))
	n.decide_at = float(d.get("decide_at", -1.0))
	n.shout_at = float(d.get("shout_at", -1.0))
	n.shouts = int(d.get("shouts", 0))
	n.warner = StringName(d.get("warner", ""))
	n.warner_hour = float(d.get("warner_hour", -1.0))
	n.knows_warned = bool(d.get("knows_warned", false))
	n.checked = bool(d.get("checked", false))
	n.questioned = bool(d.get("questioned", false))
	n.asked = StringName(d.get("asked", ""))
	n.answered = bool(d.get("answered", false))
	n.cleared = StringName(d.get("cleared", ""))
	n.silenced = bool(d.get("silenced", false))
	n.fought = bool(d.get("fought", false))
	n.stopped = bool(d.get("stopped", false))
	n.confronted = bool(d.get("confronted", false))
	return n
