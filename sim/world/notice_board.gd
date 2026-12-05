class_name NoticeBoard
extends RefCounted
## Cosa c'è appeso alle bacheche del paese (logica pura). Due bacheche:
##   &"ordinanze" (davanti al municipio): le ordinanze del sindaco in vigore con la multa,
##     e gli orari degli uffici;
##   &"paese" (in piazza): gli appuntamenti della settimana, chi cerca qualcosa (gli
##     obiettivi degli abitanti fermi per un oggetto che manca: un lavoretto per il
##     giocatore, vedi Livelihood.pay_for_errand) e gli avvisi.
## Il corpo è world/bacheca_ordinanze.gd, la finestra ui/notice_screen.gd.

const ORDINANCES := &"ordinanze"
const VILLAGE := &"paese"
const TITLES := {ORDINANCES: "Ordinanze del sindaco", VILLAGE: "Bacheca di Pianvecchio"}

## Gli appuntamenti fissi della settimana: [giorni (0 = lunedì), ora, cosa e dove].
## Seguono gli impegni degli abitanti in tools/build_npcs.gd.
const WEEKLY := [
	[[0, 1, 2, 3, 4, 5], 7.0, "Messa del mattino in chiesa"],
	[[0, 1, 2, 3, 4, 5], 8.5, "Scuola, con la maestra"],
	[[0, 1, 2, 3, 4, 5], 14.5, "Passa la corriera alla fermata"],
	[[0, 1, 2, 3, 4, 5, 6], 19.0, "Campana della sera"],
	[[3], 21.0, "Carte all'osteria Al Cervo"],
	[[6], 10.0, "Messa della domenica"],
]
## Avvisi di stagione: [stagione, testo].
const SEASONAL := [
	[&"autunno", "Il sabato mattina d'autunno, castagnata in piazza. Portate le castagne!"],
	[&"inverno", "Chi ha legna in più la porti a chi è rimasto senza. — Don Livio"],
]
## Avvisi fissi.
const NOTICES: Array[String] = [
	"Osteria Al Cervo, dalle 7 a mezzanotte: si mangia, si beve, si fa la spesa al bancone.",
	"Bottega della Pina, dalle 7:30 alle 19:30.",
	"Ambulatorio del dottore, dalle 8 alle 19.",
	"Oltre il cartello NON PROSEGUIRE, nel bosco a nord-ovest, di notte non ci si va. Uomo avvisato...",
	"Le ordinanze del sindaco sono alla bacheca davanti al municipio.",
]
## Gli uffici, per la bacheca del municipio.
const OFFICES: Array[String] = [
	"Municipio: dalle 8 alle 19.",
	"Caserma dei carabinieri: dalle 7 alle 21. Per le urgenze bussare di sopra.",
	"Ambulatorio: dalle 8 alle 19.",
]
## Al massimo quanti "cerca" appesi.
const MAX_WANTED := 5


## I fogli della bacheca `kind`, ognuno {"title": String, "rows": Array[String]}.
## `posted` = le ordinanze in vigore, `minds` = gli abitanti vivi (id -> NpcMind).
static func sheets(kind: StringName, posted: Array[OrdinanceDefinition], day: int, minds: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if kind == ORDINANCES:
		out.append({"title": "In vigore", "rows": ordinance_rows(posted)})
		out.append({"title": "Uffici", "rows": OFFICES.duplicate()})
		return out
	out.append({"title": "Questa settimana", "rows": weekly_rows(day)})
	var wanted := wanted_rows(minds)
	if not wanted.is_empty():
		out.append({"title": "Si cerca", "rows": wanted})
	out.append({"title": "Avvisi", "rows": notices(GameTime.season_of_day(day))})
	return out


static func ordinance_rows(posted: Array[OrdinanceDefinition]) -> Array[String]:
	var rows: Array[String] = []
	for def in posted:
		rows.append("%s (multa %s)" % [def.title, Money.text(def.fine)] if def.fine > 0 else def.title)
	if rows.is_empty():
		rows.append("Per adesso nessuna ordinanza.")
	return rows


## Gli appuntamenti dei prossimi sette giorni a partire da oggi, in ordine.
static func weekly_rows(day: int) -> Array[String]:
	var rows: Array[String] = []
	var today := GameTime.weekday_of(day)
	for offset in 7:
		var wd := (today + offset) % 7
		var when := "Oggi" if offset == 0 else ("Domani" if offset == 1 else GameTime.WEEKDAYS[wd].capitalize())
		var items: Array[String] = []
		for w: Array in WEEKLY:
			if (w[0] as Array).has(wd):
				items.append("%s alle %s" % [String(w[2]), _clock(float(w[1]))])
		# i giorni feriali si somigliano: se non c'è niente di speciale si dice una volta sola
		if offset > 1 and wd < 5 and wd != 3:
			continue
		rows.append("%s: %s." % [when, "; ".join(items)])
	return rows


## Chi cerca qualcosa per un suo obiettivo: "Ernesto cerca legna (3)". I riservati
## i loro guai non li appendono in piazza (GoalTalk.is_reserved).
static func wanted_rows(minds: Dictionary) -> Array[String]:
	var rows: Array[String] = []
	var ids: Array = minds.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for id: StringName in ids:
		var mind: NpcMind = minds[id]
		if mind == null or mind.is_dead() or GoalTalk.is_reserved(mind):
			continue
		for g in mind.goals.open_goals():
			var step := mind.goals.current_step(g)
			if step == null or step.needs_item == &"":
				continue
			var missing := maxi(step.needs_count - mind.agent.inventory.count(step.needs_item), 0)
			if missing > 0:
				rows.append("%s cerca %s%s: chi ne ha, si faccia avanti." % [mind.first_name(), MemoryText.pretty(step.needs_item), " (%d)" % missing if missing > 1 else ""])
				break
		if rows.size() >= MAX_WANTED:
			break
	return rows


static func notices(season: StringName) -> Array[String]:
	var rows: Array[String] = []
	for s: Array in SEASONAL:
		if s[0] == season:
			rows.append(String(s[1]))
	rows.append_array(NOTICES)
	return rows


static func _clock(hour: float) -> String:
	return "%d:%02d" % [int(hour), int(roundf(fmod(hour, 1.0) * 60.0))]
