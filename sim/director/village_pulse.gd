class_name VillagePulse
extends RefCounted
## Il polso del paese: pochi numeri calcolati da quello che le menti hanno già dentro
## (stima, intenzioni, ostilità, case in guardia, ricordi brutti e freschi). Li legge
## il regista (DirectorLogic) per decidere se è il momento di far succedere qualcosa.
## Funzione pura: nessuno stato proprio, si ricalcola ogni ora.

## Punti di tensione per un rancore appena sotto la soglia, e quanti ne aggiunge al
## massimo un rancore profondo.
const GRUDGE_POINTS := 6.0
const DEEP_GRUDGE_POINTS := 8.0
## Di quanto deve scendere la stima sotto la soglia perché il rancore conti per intero.
const DEEP_GRUDGE := 40.0
## Un'intenzione che divide (sfuriata o maldicenza) tenuta da qualcuno.
const SPITE_POINTS := 5.0
## Per ogni grado di ostilità verso il giocatore.
const HOSTILITY_POINTS := 5.0
## Una casa tenuta chiusa a chiave per paura.
const CAUTIOUS_POINTS := 6.0
## Un brutto ricordo conta se pesa almeno così ed è più fresco di così (ore).
const SHOCK_WEIGHT := -30.0
const SHOCK_HOURS := 48.0
## Punti per il ricordo peggiore di ognuno, appena successo (cala con le ore).
const SHOCK_POINTS := 10.0
## Il paese per cui sono tarati i punti: con più abitanti ognuno pesa meno, così la
## tensione misura com'è il paese e non quanti ci abitano (0.7: da 5 a 14).
const REFERENCE_PEOPLE := 5
## Intenzioni che dividono.
const SPITEFUL: Array[StringName] = [Intention.TELL_OFF, Intention.BADMOUTH]

## 0 = pace assoluta, 100 = tutti contro tutti.
var tension := 0.0
## Stima media tra abitanti (il giocatore non conta).
var cohesion := 0.0
## Soddisfazione media.
var mood := 0.0
## Da cosa viene la tensione, per F3: voce -> punti.
var causes: Dictionary = {}


static func measure(minds: Dictionary, ctx: WorldContext) -> VillagePulse:
	var p := VillagePulse.new()
	var regard_sum := 0.0
	var pairs := 0
	var now := ctx.total_hours()
	for id: StringName in minds:
		var mind: NpcMind = minds[id]
		p.mood += mind.satisfaction
		# Quanto questa mente pesa già per ogni persona: lo stesso torto non si conta
		# tre volte (rancore, ostilità e fatto fresco sono facce della stessa cosa).
		var counted: Dictionary = {}
		for other: StringName in minds:
			if other == id:
				continue
			var regard := mind.regard_for(other)
			regard_sum += regard
			pairs += 1
			counted[other] = _grudge(regard)
			# un odio vecchio è lo sfondo del paese, non una crisi di oggi
			p._add("rancori", counted[other] * (Loathing.STANDING_TENSION if Loathing.dormant(mind, other) else 1.0))
		# Con il giocatore conta il più grave tra rancore e ostilità, non la somma.
		var grudge := _grudge(mind.regard_for(AgentState.PLAYER_ID))
		var hostile := float(mind.hostility_toward(AgentState.PLAYER_ID)) * HOSTILITY_POINTS
		if hostile > grudge:
			p._add("ostilità", hostile)
		else:
			p._add("rancori", grudge)
		counted[AgentState.PLAYER_ID] = maxf(grudge, hostile)
		for i in mind.intentions.held:
			if SPITEFUL.has(i.kind) and not Loathing.dormant(mind, i.toward):
				p._add("dispetti", SPITE_POINTS)
		if mind.household != null and mind.household.is_cautious():
			p._add("case in guardia", CAUTIOUS_POINTS)
		p._add("fatti freschi", _shock(mind, now, counted))
	if not minds.is_empty():
		p.mood /= float(minds.size())
		var share := minf(1.0, float(REFERENCE_PEOPLE) / float(minds.size()))
		p.tension *= share
		for cause: String in p.causes:
			p.causes[cause] = float(p.causes[cause]) * share
	if pairs > 0:
		p.cohesion = regard_sum / float(pairs)
	p.tension = minf(p.tension, 100.0)
	return p


## Punti di un rancore: niente sopra la soglia, poi cresce con la profondità.
static func _grudge(regard: float) -> float:
	if regard >= MindMemory.GRUDGE:
		return 0.0
	return GRUDGE_POINTS + DEEP_GRUDGE_POINTS * clampf((MindMemory.GRUDGE - regard) / DEEP_GRUDGE, 0.0, 1.0)


## Il ricordo brutto più fresco e pesante di questa mente (visto o sentito): un furto,
## uno scasso, una lite. Uno solo per testa, così un fatto con molti testimoni pesa
## per quanti ne ha scossi, non per quante volte è stato raccontato. Conta solo la
## parte che supera quello che la mente pesa già per chi l'ha fatto (`counted`).
static func _shock(mind: NpcMind, now: float, counted: Dictionary = {}) -> float:
	var worst := 0.0
	for m in mind.memory.memories:
		var age := now - m.game_time
		if m.emotional_weight > SHOCK_WEIGHT or age < 0.0 or age > SHOCK_HOURS:
			continue
		var points := SHOCK_POINTS * minf(absf(m.emotional_weight) / 60.0, 1.0) * (1.0 - age / SHOCK_HOURS)
		points -= float(counted.get(m.subject, 0.0))
		worst = maxf(worst, points)
	return worst


func _add(cause: String, points: float) -> void:
	if points <= 0.0:
		return
	tension += points
	causes[cause] = float(causes.get(cause, 0.0)) + points


## Le cause in ordine di peso, per F3: "rancori 14, fatti freschi 8".
func why() -> String:
	var names := causes.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return float(causes[a]) > float(causes[b]))
	var parts: PackedStringArray = []
	for n: String in names:
		parts.append("%s %.0f" % [n, float(causes[n])])
	return ", ".join(parts)
