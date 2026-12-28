class_name Justice
extends RefCounted
## La legge di Pianvecchio (scheda 15, logica pura): da quello che l'appuntato sa di una
## persona fa il CASO (multa, arresto, ore di cella, cauzione) e sceglie chi inseguire
## per primo. L'appuntato non vede tutto: conta solo quello che sa la sua mente
## (ricordi visti, o sentiti dire in modo credibile), come per ogni abitante.
##
## - Chi ha fatto del male a una persona (minacce, botte, a terra, quasi ammazzata,
##   ammazzata) va in cella. Se la vittima è un bambino le ore raddoppiano.
## - Bravate, furti e bestie maltrattate si pagano con una multa; chi non ha i soldi
##   la sconta in cella.
## - I fatti di prima dell'ultima volta che ha pagato non contano più (LawBook.settled).
## Lo stato sta in LawBook; il giro (inseguire, multare, chiudere in cella) in
## autoload/world_law.gd. Vedi docs/sistemi/legge.md.

enum Sanction { NONE, FINE, ARREST }

## Posto di lavoro di chi fa rispettare la legge (il sindaco non arresta nessuno).
const OFFICER_PLACE := &"caserma"
## Il luogo della cella e la sua serratura.
const CELL_PLACE := &"cella"
const CELL_LOCK := &"cella"
const CELL_DOOR := &"cella_caserma"
## Verbi dei ricordi nuovi.
const VERB_ARRESTED := &"arrested"     ## l'appuntato (soggetto) ha arrestato (oggetto)
const VERB_FINED := &"fined"           ## l'appuntato ha multato
const VERB_ESCAPED := &"escaped_cell"  ## (soggetto) è scappato dalla cella
const VERB_TAMPERED := &"tampered_bars"  ## (soggetto) visto forzare le sbarre della finestrella
const VERB_BROKE_BARS := &"broke_bars"   ## (soggetto) le ha divelte ed è scappato di lì
const VERB_FORCING_NOISE := &"forcing_bars"  ## il rumore, chi lo sente non sa chi è
const WEIGHT_TAMPERED := -6.0
const WEIGHT_BROKE_BARS := -12.0
const WEIGHT_ARRESTED := -10.0
const WEIGHT_FINED := -4.0
const WEIGHT_ESCAPED := -15.0
## Ore di cella per ogni fatto contro una persona (o per l'evasione).
const ARREST_HOURS := {
	&"threatened": 3.0, &"blackmailed": 12.0, &"hit": 6.0, &"knocked_out": 10.0,
	&"nearly_killed": 24.0, &"killed": 72.0, &"escaped_cell": 6.0, &"shot_in_village": 24.0,
	# la finestrella della cella: visto forzarla, e divelta per scappare (sopra l'evasione)
	&"tampered_bars": 2.0, &"broke_bars": 4.0,
	# i segreti che sono reati (scheda 18): fabbricare droga, sostituzione di persona,
	# spaccio, e chi ha investito uno ed è scappato
	&"cooks_drugs": 24.0, &"impersonates": 12.0, &"deals": 12.0, &"ran_over": 48.0,
}
## Senza prove niente cella (regola dell'utente del 15/12/2026): un fatto da cella solo
## sentito dire (la parola della vittima, una voce) porta al colloquio e a una diffida,
## non all'arresto, a meno che confessi o sia colto a mentire (WorldLaw.confront). Fanno eccezione i fatti così gravi
## che basta il sospetto: un morto, uno quasi ammazzato, spari in paese.
const GRAVE_ON_SUSPICION: Array[StringName] = [&"killed", &"nearly_killed", &"shot_in_village", &"ran_over"]
## Fatti per cui non c'è cauzione.
const NO_BAIL: Array[StringName] = [&"nearly_killed", &"killed", &"ran_over", &"shot_in_village"]
## Più di così in cella non si sta in una volta.
const MAX_HOURS := 96.0
## Con un bambino come vittima le ore si moltiplicano (e niente cauzione).
const CHILD_FACTOR := 2.0
## Multe in euro, per grado (Offense.Grade) e per i fatti sulle bestie.
const FINES := {Offense.Grade.NUISANCE: 10, Offense.Grade.THEFT: 25}
const ANIMAL_FINES := {&"hurt_animal": 40, &"blew_up": 40, &"killed_animal": 80}
## Multe che dipendono dal fatto più che dal grado (i segreti che sono reati, scheda 18).
const VERB_FINES := {
	&"distills": 30, &"bigamy": 80, &"uses_drugs": 20, &"snoops": 25, &"swindles": 40,
	&"embezzled": 100, &"fakes_profession": 200,
}
## Cose che il paese giudica ma la legge no: l'appuntato alza le spalle.
const NOT_A_CRIME: Array[StringName] = [&"fathered", &"hides_kin", &"gambles", &"cheats_on", &"harmed", &"betrayed_secret", &"mocked", &"told_child", &"in_the_way", &"left_village", &"made_relapse"]
## Quanto vale un'ora di cella per chi non paga la multa.
const FINE_PER_HOUR := 10
## Cauzione: euro per ogni ora che resta.
const BAIL_PER_HOUR := 15
## Sospetti, non fatti: "in giro c'era lui quando è sparita la roba" non basta per una multa.
const SUSPICIONS: Array[StringName] = [&"missing_item"]
## Legittima difesa: un fatto così contro chi ti aveva attaccato per primo (al massimo
## SELF_DEFENSE_HOURS prima) non conta. Andare oltre (mandare a terra, ammazzare) conta.
const SELF_DEFENSE: Array[StringName] = [&"threatened", &"hit"]
const ATTACKS: Array[StringName] = [&"threatened", &"hit", &"knocked_out", &"nearly_killed"]
const SELF_DEFENSE_HOURS := 1.0
## Una voce sentita deve essere almeno così credibile per muoversi.
const MIN_RELIABILITY := 0.55
## A questa distanza (metri) dal colpevole lo ferma.
const REACH := 1.8
## Da questa distanza in poi lo chiama ad alta voce e corre.
const CALL_DISTANCE := 12.0
## Dopo queste ore di gioco senza raggiungerlo lascia perdere, e ci riprova dopo RETRY_HOURS.
const GIVE_UP_HOURS := 3.0
const RETRY_HOURS := 4.0

## Battute di ripiego (situazioni di frasario facoltative, stesso id). {chi} = il
## colpevole, {fatto}, {multa}, {ore}.
const LINES := {
	&"legge_diffida": "[[Prove non ne ho, e senza prove in cella non ci va nessuno. Ma la diffido: {fatto}, e se succede ancora ci rivediamo.|Per stavolta è la sua parola contro un'altra. La diffido, e lo metto a verbale. Righi dritto.]]",
	&"rissa_trattenuta": "[[<<Ringrazi|Ringrazia>> che c'è l'appuntato, <<sa|sai>>!|Con <<lei|te>> faccio i conti dopo, <<stia|stai>> tranquillo.|Fortuna <<sua|tua>> che c'è gente. Ma non finisce qui.]]",
	&"legge_alt": "[[Alt! <<Lei|Tu>>! Fermo dove <<sta|stai>>!|Ehi, <<Lei|tu>>! In nome della legge, fermo!|Fermo lì! Favorisca i documenti!]]",
	&"legge_multa": "[[Si dà atto che {fatto}. Sono {multa} di multa.|Favorisca i documenti. Per il fatto che {fatto}: {multa}, e ringrazi.|Verbale: {fatto}. La multa è di {multa}.]]",
	&"legge_multa_niente": "[[Non ha i soldi? Allora la multa la sconta in cella. Prego, mi segua.|Senza soldi si paga in un altro modo. Andiamo in caserma.]]",
	&"legge_arresto": "[[Lei è in arresto. {fatto}: in cella, {ore} ore.|In nome della legge, la dichiaro in arresto: {fatto}.|Si dà atto che {fatto}. Mi segua in caserma, senza storie.]]",
	&"legge_rilascio": "[[Può andare. E che non la riveda qui dentro.|Pena scontata. Fuori, e righi dritto.]]",
	&"legge_evaso": "[[È scappato dalla cella! Lo riprendo, parola mia!|Evaso! Qui! Sotto il mio naso!]]",
	&"legge_sbarre": "[[Ehi! Giù le mani da quelle sbarre!|Che fa là dentro? Le sbarre lasci stare, che le metto a verbale!|Lo sento, sa? Smetta subito con la finestra!]]",
}


## Chi mena `target` si trattiene (regole dell'utente del 15/12/2026): nessuno picchia
## chi è in cella, attraverso le sbarre; e mentre l'appuntato gli contesta un fatto
## (LawBook.hearing aperto e senza risposta) chi ce l'ha con lui aspetta, non lo mena
## sotto gli occhi della legge. L'appuntato stesso non si trattiene.
static func holds_back(fighter: StringName, target: StringName, book: LawBook, officer_id: StringName) -> bool:
	if book == null or fighter == officer_id or target == &"":
		return false
	if book.is_jailed(target):
		return true
	var h := book.hearing
	return not h.is_empty() and h.get("culprit", &"") == target and h.get("officer", &"") == officer_id \
			and String(h.get("outcome", "")) == ""


## Chi fa rispettare la legge adesso: il primo vivo che lavora in caserma, o &"".
static func officer(minds: Dictionary) -> StringName:
	for id: StringName in minds:
		var m: NpcMind = minds[id]
		if not m.is_dead() and (m.workplaces.has(OFFICER_PLACE) or m.workplaces.has(String(OFFICER_PLACE))):
			return id
	return &""


## `mind` ci crede abbastanza per muoversi: l'ha visto, o la voce è credibile.
static func credible(m: Memory) -> bool:
	return m.source != Memory.Source.HEARD or m.reliability >= MIN_RELIABILITY


## La multa per un fatto (0 = non è cosa da multa): per le bestie, per i segreti che
## sono reati, per le ordinanze in vigore, e per gli altri dal grado.
static func fine_for(verb: StringName, ordinance_fines: Dictionary = {}) -> int:
	if NOT_A_CRIME.has(verb):
		return 0
	if ANIMAL_FINES.has(verb):
		return int(ANIMAL_FINES[verb])
	if VERB_FINES.has(verb):
		return int(VERB_FINES[verb])
	return int(ordinance_fines.get(verb, FINES.get(Offense.GRADES.get(verb, Offense.Grade.NONE), 0)))


## I fatti di `culprit` che l'appuntato (`mind`) sa e non ha ancora fatto pagare
## (dopo l'ora `since`). Niente sospetti e niente legittima difesa. `ordinance_fines`:
## verbo -> euro per le ordinanze in vigore (OrdinanceBook.fines(), scheda 17).
static func open_facts(mind: NpcMind, culprit: StringName, since: float, ordinance_fines: Dictionary = {}) -> Array[Memory]:
	var out: Array[Memory] = []
	for m: Memory in mind.memory.about(culprit):
		if m.game_time <= since or m.salience < Offense.MIN_SALIENCE or not credible(m) or m.verb in SUSPICIONS:
			continue
		if m.verb in SELF_DEFENSE and self_defense(mind, m):
			continue
		if ARREST_HOURS.has(m.verb) or fine_for(m.verb, ordinance_fines) > 0:
			out.append(m)
	return out


## Vero se `mind` sa che la vittima di `m` aveva attaccato per prima chi ha fatto `m`
## (poco prima, e la prima volta prima della sua): allora si è difeso.
static func self_defense(mind: NpcMind, m: Memory) -> bool:
	for verb: StringName in ATTACKS:
		var first := mind.memory.find_by_key("%s|%s|%s" % [m.object, verb, m.subject])
		if first == null or not credible(first):
			continue
		var gap := m.started() - first.started()
		if gap > 0.0 and gap <= SELF_DEFENSE_HOURS:
			return true
	return false


## Il caso contro `culprit` per quello che `mind` sa dopo `since`. `ages`: id -> età
## (per sapere se la vittima è un bambino). Restituisce
## {sanction, hours, fine, bail (euro per ora, 0 = niente cauzione), worst: Memory,
## proven: c'è una prova per la cella (proves), senza la quale c'è solo la diffida}.
static func case_for(mind: NpcMind, culprit: StringName, since: float, ages: Dictionary, ordinance_fines: Dictionary = {}) -> Dictionary:
	var hours := 0.0
	var fine := 0
	var bail := true
	var worst: Memory = null
	var worst_score := 0.0
	var proven := false
	for m: Memory in open_facts(mind, culprit, since, ordinance_fines):
		var score := 0.0
		if ARREST_HOURS.has(m.verb):
			proven = proven or proves(m)
			var h: float = ARREST_HOURS[m.verb]
			if Childhood.is_child_age(int(ages.get(m.object, 0))):
				h *= CHILD_FACTOR
				bail = false
			if m.verb in NO_BAIL:
				bail = false
			hours += h
			score = 1000.0 + h
		else:
			var f := fine_for(m.verb, ordinance_fines)
			fine += f
			score = float(f)
		if score > worst_score:
			worst_score = score
			worst = m
	var sanction := Sanction.ARREST if hours > 0.0 else (Sanction.FINE if fine > 0 else Sanction.NONE)
	return {
		"sanction": sanction, "hours": minf(hours, MAX_HOURS), "fine": fine,
		"bail": BAIL_PER_HOUR if bail else 0, "worst": worst, "proven": proven,
	}


## Questo ricordo basta per mettere uno in cella: l'ha visto (o capito dai fatti)
## chi indaga, oppure è un fatto così grave che basta il sospetto (GRAVE_ON_SUSPICION).
static func proves(m: Memory) -> bool:
	return m != null and (m.source != Memory.Source.HEARD or GRAVE_ON_SUSPICION.has(m.verb))


## Chi inseguire per primo tra quelli di cui `mind` sa qualcosa: il caso più pesante
## (prima gli arresti, poi le multe più alte). Mai sé stesso, i bambini, i morti, chi è
## già in cella (`book`), chi ha appena seminato l'appuntato. `alive`: id -> true per chi si può fermare (giocatore e
## abitanti vivi). &"" = nessuno.
static func next_culprit(mind: NpcMind, book: LawBook, alive: Dictionary, ages: Dictionary, now: float, ordinance_fines: Dictionary = {}) -> StringName:
	var best := &""
	var best_score := 0.0
	var seen := {}
	for m: Memory in mind.memory.memories:
		var who := m.subject
		if seen.has(who) or who == mind.npc_id or not alive.has(who) or book.is_jailed(who):
			continue
		seen[who] = true
		if Childhood.is_child_age(int(ages.get(who, 0))) or book.waiting(who, now):
			continue
		var c := case_for(mind, who, book.settled_until(who), ages, ordinance_fines)
		var score: float = float(c["hours"]) * 100.0 + float(c["fine"])
		if c["sanction"] != Sanction.NONE and score > best_score:
			best_score = score
			best = who
	return best


## La cauzione per uscire adesso: ore che restano × euro per ora (0 = non si può).
static func bail_now(per_hour: int, hours_left: float) -> int:
	if per_hour <= 0 or hours_left <= 0.0:
		return 0
	return maxi(per_hour, int(ceilf(hours_left)) * per_hour)


## Ore di cella per chi non può pagare `fine` euro.
static func hours_for_fine(fine: int) -> float:
	return ceilf(float(fine) / float(FINE_PER_HOUR))
