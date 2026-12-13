class_name Medicine
extends RefCounted
## Il medico che cura (scheda 14, N6; logica pura). Chi fa il medico lo dice il suo posto
## di lavoro (NpcDefinition.workplaces, ruolo "medico"): un mestiere nuovo che cura è una
## riga lì, non codice. Al lettino dell'ambulatorio (world/lettino.gd) il giocatore si fa
## visitare se il medico è lì, sveglio e in piedi: paga la visita e il medico gli toglie
## gli avvelenamenti (lavanda gastrica), lo rimette in sesto e, se è a terra moribondo,
## lo salva. Nei soccorsi il medico è il primo che va (Mortality.will_to_rescue).

## Il ruolo di chi cura, in NpcDefinition.workplaces.
const ROLE := "medico"
## Quanto costa una visita (euro, al medico con Money.pay).
const FEE := 15
## Salute che rende una visita, e il minimo con cui ti rimanda a casa.
const HEAL := 30.0
const AT_LEAST := 40.0
## Esiti di treat().
const CURED := &"curato"         ## aveva qualcosa e gliel'ha tolto
const PATCHED := &"rimesso"      ## niente avvelenamenti, ma la salute era bassa
const HEALTHY := &"sano"         ## non aveva niente: la visita la paga lo stesso
## Il ricordo che lascia nel paziente (e il fatto che gira): il medico l'ha curato.
const VERB := &"cured"
const WEIGHT := 18.0


## `mind` fa il medico in `place`.
static func is_doctor_at(mind: NpcMind, place: StringName) -> bool:
	return mind != null and String(mind.workplaces.get(place, "")) == ROLE


## `mind` fa il medico da qualche parte.
static func is_doctor(mind: NpcMind) -> bool:
	return mind != null and mind.workplaces.values().has(ROLE)


## Chi, tra `minds`, può visitare adesso in `place`: fa il medico lì, ci è (`places`:
## id -> luogo) ed è sveglio e in piedi. &"" = nessuno.
static func doctor_in(minds: Dictionary, places: Dictionary, place: StringName) -> StringName:
	for id: StringName in minds:
		var mind: NpcMind = minds[id]
		if is_doctor_at(mind, place) and places.get(id, &"") == place and not mind.is_asleep() and not mind.is_knocked_out():
			return id
	return &""


## La visita: toglie i malesseri in corso o in arrivo, medica le ferite (Wounds.treat),
## rende salute, ferma il morire.
## Restituisce CURED, PATCHED o HEALTHY.
static func treat(cond: AgentCondition, now: float) -> StringName:
	if cond == null or cond.is_dead():
		return HEALTHY
	cond.update(now)
	var had := not cond.effects.is_empty() or cond.is_dying()
	had = cond.wounds.treat() or had  # fascia, steccatura: ogni ferita torna un graffio
	cond.effects.clear()
	if cond.is_dying():
		cond.dying_since = -1.0
		cond.dying_by = &""
	if had:
		cond.health = clampf(cond.health + HEAL, AT_LEAST, 100.0)
		return CURED
	if cond.health < 100.0 - HEAL:
		cond.health = clampf(cond.health + HEAL, AT_LEAST, 100.0)
		return PATCHED
	return HEALTHY
