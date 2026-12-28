class_name Offense
extends RefCounted
## Quanto è grave quello che uno ha fatto, per chi lo sa (regole pure). È la scala che
## tiene in proporzione le reazioni del paese: spostare la sedia di un altro è una
## stramberia, portarsela via una bravata, rubare è rubare, e solo chi ammazza una
## persona o una bestia si gioca la parola degli altri.
##
## - Il GRADO di un fatto viene dal verbo del ricordo (GRADES) e da chi lo guarda:
##   una bestia ammazzata è imperdonabile per il padrone e per chi gli vuole bene, una
##   brutta violenza per gli altri.
## - L'ETICHETTA è come lo chiamano: strambo, teppista, ladro, violento, assassino.
## - Chi sa di un fatto GRAVE non ci parla più (shuns): gli si rivolta contro, trema
##   o scappa, secondo il carattere (stance). Per tutto il resto c'è sempre una
##   possibilità di spiegarsi (ExplainTalk).
## - Più il fatto è grave e personale (a lui, in casa sua, ai suoi cari), più ha voglia
##   di dirlo in giro (spread_urge) e di convincere chi ha vicino (denounce).
## Vedi docs/sistemi/percezione_e_proprieta.md, "Gravità e reputazione".

enum Grade { NONE, ODD, NUISANCE, THEFT, VIOLENCE, GRAVE }
## Come sta davanti a uno che ha fatto una cosa grave.
enum Stance { NONE, AGGRESSIVE, TERRIFIED, FLEES }
## Come la prende chi si sente dire "quello è un ladro".
enum Verdict { CONVINCED, WARY, REJECTS }

## Verbi dei ricordi nuovi (gli altri esistono già).
const VERB_MOVED := &"moved_thing"      ## ha preso in mano / spostato roba d'altri
const VERB_TOOK_AWAY := &"took_away"    ## se l'è portata via (non ancora un furto)
const VERB_LOITERED := &"loitered"      ## si aggirava attorno a casa d'altri
const WEIGHT_MOVED := -6.0
const WEIGHT_TOOK_AWAY := -22.0
const WEIGHT_LOITERED := -8.0

## Il grado di ogni fatto, a ricordo vivo.
const GRADES := {
	&"moved_thing": Grade.ODD, &"loitered": Grade.ODD, &"opened_window": Grade.ODD,
	&"snooped_room": Grade.ODD, &"entered_forbidden": Grade.NUISANCE,  # le stanze di casa (RoomRules)
	&"peed_in_public": Grade.ODD, &"foraged_unlicensed": Grade.ODD,  # ordinanze (scheda 17)
	&"took_away": Grade.NUISANCE, &"entered_home": Grade.NUISANCE, &"climbed_window": Grade.NUISANCE,
	&"picked_lock": Grade.NUISANCE, &"rang_bell": Grade.NUISANCE, &"carries_item_of": Grade.NUISANCE, &"escaped_cell": Grade.NUISANCE,
	&"tampered_bars": Grade.NUISANCE, &"forcing_bars": Grade.ODD, &"broke_bars": Grade.THEFT,  # la finestrella della cella
	&"left_unpaid": Grade.NUISANCE,  # debiti non pagati (DebtRules)
	&"drinks_again": Grade.ODD, &"made_relapse": Grade.NUISANCE,  # la ricaduta di chi aveva smesso (Relapse)
	&"stole_from": Grade.THEFT, &"stole": Grade.THEFT, &"missing_item": Grade.THEFT, &"forced_lock": Grade.THEFT,
	&"hit": Grade.VIOLENCE, &"knocked_out": Grade.VIOLENCE, &"threatened": Grade.VIOLENCE,
	# a parole, senza un'arma in mano (PressTalk): una prepotenza, non una minaccia vera
	&"intimidated": Grade.NUISANCE,
	# le leve sui segreti (SecretTalk): ricattare, e non tenere la bocca chiusa dopo averlo promesso
	&"blackmailed": Grade.VIOLENCE, &"betrayed_secret": Grade.NUISANCE,
	# le scene scritte a mano (scheda 19)
	&"mocked": Grade.ODD, &"in_the_way": Grade.NUISANCE, &"padded_bills": Grade.NUISANCE,
	&"told_child": Grade.VIOLENCE, &"preyed_on_sick": Grade.VIOLENCE,
	&"hurt_animal": Grade.VIOLENCE, &"blew_up": Grade.VIOLENCE,
	&"shot_in_village": Grade.GRAVE,  # scheda 24: sparare in paese, visto
	&"nearly_killed": Grade.GRAVE, &"killed": Grade.GRAVE, &"killed_animal": Grade.GRAVE,
	# le famiglie di verbi dei segreti (scheda 18, sezione 2): il grado sta qui, non nel segreto
	&"odd_habit": Grade.ODD, &"lied_about_self": Grade.ODD, &"served_time": Grade.ODD,
	&"cheats_on": Grade.NUISANCE, &"fathered": Grade.NUISANCE, &"hides_kin": Grade.NUISANCE,
	&"gambles": Grade.NUISANCE, &"uses_drugs": Grade.NUISANCE, &"distills": Grade.NUISANCE, &"bigamy": Grade.NUISANCE,
	&"snoops": Grade.THEFT, &"embezzled": Grade.THEFT, &"cooks_drugs": Grade.THEFT, &"swindles": Grade.THEFT,
	&"impersonates": Grade.THEFT, &"fakes_profession": Grade.THEFT, &"deals": Grade.THEFT,
	&"harmed": Grade.VIOLENCE, &"ran_over": Grade.GRAVE,
}
## Come lo chiamano, per grado (nelle battute: "quello è {etichetta}").
const LABELS := {
	Grade.ODD: "un tipo strambo", Grade.NUISANCE: "un teppista", Grade.THEFT: "un ladro",
	Grade.VIOLENCE: "un violento", Grade.GRAVE: "un assassino",
}
## Etichette che dipendono dal fatto più che dal grado.
const VERB_LABELS := {&"snooped_room": "un ficcanaso", &"shot_in_village": "quello che ha sparato in paese", &"left_unpaid": "uno che non paga i debiti", &"drinks_again": "uno che ha ripreso a bere", &"made_relapse": "uno che fa bere chi aveva smesso", &"threatened": "un molestatore", &"blackmailed": "un ricattatore", &"preyed_on_sick": "uno sciacallo", &"told_child": "uno senza cuore", &"mocked": "uno che prende in giro i vecchi", &"padded_bills": "una che gonfia i conti", &"betrayed_secret": "uno che non tiene la bocca chiusa", &"escaped_cell": "un evaso", &"killed_animal": "uno che ammazza le bestie", &"hurt_animal": "uno che fa male alle bestie",
	&"peed_in_public": "uno che la fa per strada", &"foraged_unlicensed": "uno che va a funghi senza patentino",
	&"odd_habit": "un tipo strambo", &"lied_about_self": "un contaballe", &"served_time": "uno che è stato dentro",
	&"cheats_on": "uno che ha l'amante", &"fathered": "uno con un figlio nascosto", &"hides_kin": "uno che rinnega i suoi",
	&"gambles": "uno col vizio del gioco", &"uses_drugs": "uno che si droga", &"distills": "uno che fa la grappa di nascosto",
	&"bigamy": "un bigamo", &"snoops": "un ficcanaso", &"embezzled": "uno con le mani nella cassa",
	&"cooks_drugs": "uno che fabbrica la droga", &"swindles": "un imbroglione", &"impersonates": "un impostore",
	&"fakes_profession": "un impostore", &"deals": "uno spacciatore", &"ran_over": "un pirata della strada"}
## Nomi a schermo (F3).
const NAMES := {
	Grade.NONE: "niente", Grade.ODD: "stramberia", Grade.NUISANCE: "bravata", Grade.THEFT: "furto",
	Grade.VIOLENCE: "violenza", Grade.GRAVE: "fatto grave",
}
## Sotto questa salienza un fatto non conta più per come lo trattano.
const MIN_SALIENCE := 0.15
## Una cosa sentita dire conta solo se è abbastanza credibile.
const MIN_RELIABILITY := 0.4
## Stima da cui uno è "dei suoi": quello che fanno a lui è come fatto a me.
const DEAR := 30.0
## Voglia di dirlo in giro per grado (0..1), prima di quanto è personale.
const URGE := {Grade.NONE: 0.0, Grade.ODD: 0.05, Grade.NUISANCE: 0.25, Grade.THEFT: 0.45, Grade.VIOLENCE: 0.6, Grade.GRAVE: 1.0}
## Quanto conta di più se l'ha fatto a me (o in casa mia), e ancora di più ai miei cari.
const PERSONAL := 1.6
const TO_MY_DEAR := 2.0
## Da questa voglia in su lo dice a chi ha vicino appena vede il colpevole (denounce).
const DENOUNCE_AT := 0.3
## Sotto questa impulsività chi ha paura resta impietrito invece di scappare.
const FREEZE_IMPULSIVITY := 40.0
## Quanto crede chi ascolta (vedi belief()): da qui in su è convinto, sotto REJECT non ci crede.
const CONVINCED_AT := 0.6
const REJECT_BELOW := 0.3
## Uno che non conosce non ha motivo di difenderlo.
const STRANGER_BONUS := 0.15
## Cosa resta a chi si lascia convincere, e a chi resta nel dubbio.
const CONVINCED_AFFECTION := -8.0
const CONVINCED_TRUST := -15.0
const WARY_SUSPICION := 15.0
const REJECTED_RELIABILITY := 0.3

## Battute di ripiego (situazioni di frasario facoltative, stesso id). Segnaposto:
## {chi} = a chi lo dice, {etichetta}, {fatto} (il fatto raccontato), {oggetto}, {padrone}.
const LINES := {
	&"denuncia": "{chi}! [[Occhio a quello lì|Guarda che quello lì non è a posto|Sta' alla larga da quel forestiero]]: è {etichetta}. {fatto}.",
	&"denuncia_crede": "[[Davvero? Me lo sentivo, guarda.|Ma pensa te. E io che gli sorridevo.|Ah sì? Allora è meglio che gli stia lontano.]]",
	&"denuncia_dubbio": "[[Mah... a me sembrava a posto. Ci farò caso.|Sarà. Comunque tengo gli occhi aperti.]]",
	&"denuncia_non_crede": "[[Ma va', {chi}. Lo conosco: non è il tipo.|Secondo me ti sbagli, {chi}.]]",
	&"grave_aggressivo": "[[Assassino! Stammi lontano, o ti spacco la testa!|Hai un bel coraggio a farti vedere! Via di qui!]]",
	&"grave_terrore": "[[N-non... non mi <<faccia|fare>> niente. Per favore.|Io non ho visto niente. Niente. Mi <<lasci|lascia>> stare...]]",
	&"grave_fuga": "[[Aiuto! È lui! È quello che ammazza la gente!|Via! Via! Aiuto!]]",
	&"roba_posa": "[[Ehi, teppista! <<Rimetta|Rimetti>> {oggetto} dov'era!|<<L'ho vista|Ti ho visto>>: {oggetto} non è roba <<sua|tua>>!|Ehi! {oggetto} è di {padrone}. <<Metta giù|Metti giù>>.]]",
	&"roba_posa_mia": "[[Ehi! {oggetto} è roba mia: <<rimetta|rimetti>> tutto dov'era.|Giù le mani dalla mia roba!]]",
	&"roba_riporta": "[[Ehi! Dove <<va|vai>> con {oggetto}? È roba di {padrone}: <<torni|torna>> indietro!|<<L'ho vista|Ti ho visto>>! <<Riporti|Riporta>> subito {oggetto} a {padrone}!]]",
	&"roba_riporta_mia": "[[Ehi! Dove <<va|vai>> con {oggetto}? <<Torni|Torna>> qui, subito!|È roba mia! <<Torni|Torna>> indietro e <<rimetta|rimetti>> {oggetto} dov'era!]]",
	&"roba_tornata": "[[Ecco. Così va meglio.|Ecco. E che non succeda più.]]",
	&"furto_altrui_sospetto": "[[<<L'ho vista|Ti ho visto>>. Quella non è roba <<sua|tua>>.|Mh. Io certe cose le vedo.]]",
	&"furto_altrui_avvertimento": "[[Ehi, teppista! <<Rimetta|Rimetti>> a posto la roba di {padrone}!|<<L'ho vista|Ti ho visto>>: non è roba <<sua|tua>>! <<Riporti|Riporta>> tutto a {padrone}!]]",
	&"furto_altrui_ostile": "[[Ladro! <<L'ho vista|Ti ho visto>> rubare a {padrone}!|Al ladro! Ha rubato a {padrone}!]]",
}


## Il grado di `m` visto da `mind` (una bestia ammazzata è GRAVE solo per il padrone e
## per chi gli vuole bene; per gli altri è una violenza).
static func grade_for(mind: NpcMind, m: Memory) -> Grade:
	var g: Grade = GRADES.get(m.verb, Grade.NONE)
	if m.verb == &"killed_animal" and not is_personal(mind, m):
		return Grade.VIOLENCE
	return g


## `mind` ci crede: l'ha visto, o gliel'hanno detto in modo credibile.
static func believes(m: Memory) -> bool:
	return m.source != Memory.Source.HEARD or m.reliability >= MIN_RELIABILITY


## I fatti di `other` che `mind` sa e che contano ancora, dal più grave.
static func known(mind: NpcMind, other: StringName) -> Array[Memory]:
	var out: Array[Memory] = []
	for m: Memory in mind.memory.about(other):
		# un segreto che custodisce da anni non è una novità da giudicare (SecretRules.keeps)
		if GRADES.has(m.verb) and m.salience >= MIN_SALIENCE and believes(m) and not SecretRules.keeps(mind, m):
			out.append(m)
	out.sort_custom(func(a: Memory, b: Memory) -> bool:
		var ga := grade_for(mind, a)
		var gb := grade_for(mind, b)
		return ga > gb if ga != gb else absf(a.emotional_weight) * a.salience > absf(b.emotional_weight) * b.salience)
	return out


## Il fatto più grave che `mind` sa di `other`, o null.
static func worst(mind: NpcMind, other: StringName) -> Memory:
	var all := known(mind, other)
	return all[0] if not all.is_empty() else null


static func grade(mind: NpcMind, other: StringName) -> Grade:
	var m := worst(mind, other)
	return grade_for(mind, m) if m != null else Grade.NONE


## Come `mind` chiama `other` ("un ladro"), o "" se non ha niente da dire.
static func label(mind: NpcMind, other: StringName) -> String:
	var m := worst(mind, other)
	return label_of(mind, m) if m != null else ""


static func label_of(mind: NpcMind, m: Memory) -> String:
	if VERB_LABELS.has(m.verb):
		return VERB_LABELS[m.verb]
	return LABELS.get(grade_for(mind, m), "")


## Il fatto `m` tocca `mind` di persona: fatto a lui, in casa sua, o a uno dei suoi
## (famiglia, o qualcuno che stima da DEAR in su).
static func is_personal(mind: NpcMind, m: Memory) -> bool:
	return m.object == mind.npc_id or (m.place != &"" and m.place == mind.home_place) or is_dear(mind, m.object)


static func is_dear(mind: NpcMind, other: StringName) -> bool:
	if other == &"" or other == mind.npc_id:
		return false
	return mind.family.has(other) or mind.family.has(String(other)) or mind.affection_for(other) >= DEAR


## Quanto `mind` ha voglia di dire in giro il fatto `m` (0..1): cresce con la gravità e
## con quanto è personale (in casa mia < rubato a me < fatto del male ai miei), e cala
## man mano che il ricordo sbiadisce.
static func spread_urge(mind: NpcMind, m: Memory) -> float:
	if m == null or not GRADES.has(m.verb) or not believes(m) or SecretRules.keeps(mind, m):
		return 0.0  # un segreto suo, o che custodisce, non lo va a dire in giro
	var u := float(URGE[grade_for(mind, m)])
	if is_dear(mind, m.object):
		u *= TO_MY_DEAR
	elif m.object == mind.npc_id or (m.place != &"" and m.place == mind.home_place):
		u *= PERSONAL
	return clampf(u * m.salience * CharacterTraits.gossip_factor(mind.personality), 0.0, 1.0)


## Il fatto di `other` che `mind` ha più voglia di raccontare a `listener`, se la voglia
## arriva a `at_least` e lui non lo sa già; altrimenti null.
static func to_tell(mind: NpcMind, listener: NpcMind, other: StringName, at_least: float = DENOUNCE_AT) -> Memory:
	var best: Memory = null
	var best_urge := at_least
	for m: Memory in known(mind, other):
		if listener.memory.knows(m.key()):
			continue
		var u := spread_urge(mind, m)
		if u >= best_urge:
			best_urge = u
			best = m
	return best


## --- Chi ha fatto una cosa grave ---------------------------------------------

## `mind` non rivolge più la parola a `other`: sa che ha ammazzato qualcuno (o una
## bestia sua o dei suoi), o che ci è andato vicino.
static func shuns(mind: NpcMind, other: StringName) -> bool:
	return grade(mind, other) == Grade.GRAVE


## Come gli sta davanti: chi ha fegato gli si rivolta contro, chi è posato resta
## impietrito e trema, gli altri scappano. I bambini scappano sempre.
static func stance(mind: NpcMind, other: StringName) -> Stance:
	if not shuns(mind, other):
		return Stance.NONE
	if Childhood.is_child(mind):
		return Stance.FLEES
	var p := mind.personality if mind.personality != null else Personality.new()
	var m := worst(mind, other)
	# chi ha sparato in paese ha una pistola: fa paura come chi ti punta un'arma (scheda 24:
	# tutti a casa terrorizzati, lo affronta solo chi ha fegato e magari un'arma sua)
	var gun := m != null and m.verb == &"shot_in_village"
	var c := Assault.courage(p, mind.regard_for(other), mind.agent.condition.health, gun, Assault.is_armed(mind))
	# gli ha toccato i suoi: la rabbia vince sulla paura
	if m != null and is_personal(mind, m):
		c += 12.0
	if c >= Assault.FIGHT_AT:
		return Stance.AGGRESSIVE
	return Stance.TERRIFIED if p.impulsivity < FREEZE_IMPULSIVITY else Stance.FLEES


static func stance_situation(s: Stance) -> StringName:
	match s:
		Stance.AGGRESSIVE: return &"grave_aggressivo"
		Stance.TERRIFIED: return &"grave_terrore"
		Stance.FLEES: return &"grave_fuga"
	return &""


## --- Convincere chi si ha vicino -----------------------------------------------

## Quanto `listener` crede a `accuser` che gli parla male di `about` (0..1): conta la
## stima e la fiducia per chi parla, quanto conosce e stima l'accusato, e il carattere.
static func belief(listener: NpcMind, accuser_id: StringName, about: StringName) -> float:
	var b := 0.45 + listener.regard_for(accuser_id) / 120.0 + listener.trust_for(accuser_id) / 200.0
	b -= maxf(listener.regard_for(about), 0.0) / 60.0
	if is_stranger(listener, about):
		b += STRANGER_BONUS
	b -= CharacterTraits.doubt(listener.personality)
	return clampf(b, 0.0, 1.0)


## `listener` non conosce `about`: nessun rapporto, o uno ancora tiepido.
static func is_stranger(listener: NpcMind, about: StringName) -> bool:
	var rel: Relationship = listener.relationships.get(about)
	return rel == null or (absf(rel.affection) < 5.0 and absf(rel.trust) < 5.0)


## `accuser` dice a `listener` il fatto `m` (su m.subject). Tocca la mente di chi
## ascolta: se si convince si fida meno e sta in guardia; se resta nel dubbio gli viene
## un sospetto; se non ci crede il fatto gli resta come una diceria poco credibile.
## Restituisce {"verdict": Verdict, "heard": Memory (il ricordo nato in chi ascolta)}.
static func denounce(accuser: NpcMind, listener: NpcMind, m: Memory, rng: RandomNumberGenerator) -> Dictionary:
	var about := m.subject
	var b := belief(listener, accuser.npc_id, about)
	var verdict := Verdict.WARY
	if b >= CONVINCED_AT:
		verdict = Verdict.CONVINCED
	elif b < REJECT_BELOW and not is_stranger(listener, about):
		# di uno che non conosce un sospetto le viene comunque: non ha motivo di difenderlo
		verdict = Verdict.REJECTS
	var heard := m.retold(accuser.npc_id, 0.0, rng, listener._now)
	var rel := listener.relationship_with(about)
	match verdict:
		Verdict.CONVINCED:
			heard.reliability = maxf(heard.reliability, 0.75)
			var g := grade_for(accuser, m)
			var scale := float(g) / float(Grade.THEFT)
			rel.adjust(CONVINCED_AFFECTION * scale, CONVINCED_TRUST * scale)
			if g >= Grade.THEFT:
				rel.add_tag(&"suspected_thief" if g == Grade.THEFT else Assault.TAG)
			if g >= Grade.NUISANCE:
				Hostility.raise(rel, Hostility.Level.WARNING if g >= Grade.VIOLENCE else Hostility.Level.SUSPICIOUS)
		Verdict.WARY:
			heard.reliability = clampf(heard.reliability, MIN_RELIABILITY, 0.6)
			rel.add_suspicion(WARY_SUSPICION)
		Verdict.REJECTS:
			heard.reliability = minf(heard.reliability, REJECTED_RELIABILITY)
			# chi parla male di uno che stimo ci rimette lui
			listener.relationship_with(accuser.npc_id).adjust(-2.0, -3.0)
	listener.memory.add(heard)
	return {"verdict": verdict, "heard": heard}


static func verdict_situation(v: Verdict) -> StringName:
	match v:
		Verdict.CONVINCED: return &"denuncia_crede"
		Verdict.REJECTS: return &"denuncia_non_crede"
	return &"denuncia_dubbio"


## --- Roba d'altri presa in mano ------------------------------------------------

## `witness` vede `taker_id` con in mano una cosa di `owner_id`, ancora vicino al suo
## posto: una stramberia. Nessuna ostilità, solo un rimprovero; al terzo in un giorno
## comincia a tenerlo d'occhio.
static func on_meddling(witness: NpcMind, taker_id: StringName) -> void:
	var rel := witness.relationship_with(taker_id)
	rel.add_suspicion(4.0)
	witness.awareness_of(taker_id).alert(1.0)


## `witness` vede `taker_id` portarsi via una cosa di `owner_id`: non è ancora un furto
## (può riportarla), ma lo avverte. Il padrone se la prende di più.
static func on_carried_off(witness: NpcMind, taker_id: StringName, owner_id: StringName) -> Hostility.Level:
	var rel := witness.relationship_with(taker_id)
	var owns := owner_id == witness.npc_id
	rel.adjust(-6.0 if owns else -3.0, -10.0 if owns else -6.0)
	witness.awareness_of(taker_id).alert(1.0)
	var level := Hostility.Level.WARNING if owns or is_dear(witness, owner_id) else Hostility.Level.SUSPICIOUS
	Hostility.raise(rel, level)
	return level


## L'ha rimessa a posto: chi era solo in allarme per quello si calma.
static func on_returned(witness: NpcMind, taker_id: StringName) -> void:
	var rel: Relationship = witness.relationships.get(taker_id)
	if rel == null or rel.has_tag(&"thief"):
		return
	if Hostility.rank(rel.hostility as Hostility.Level) <= Hostility.rank(Hostility.Level.WARNING) and rel.hostility != Hostility.Level.FLEEING:
		rel.hostility = Hostility.Level.NONE
		rel.hostility_hours_left = 0.0
	for m: Memory in witness.memory.about(taker_id):
		if m.verb == VERB_TOOK_AWAY or m.verb == VERB_MOVED:
			m.salience *= 0.3
	witness.memory.version += 1


## La roba che ha visto rubare era sua (o di casa sua)? Decide le battute: "ridammelo"
## lo dice il padrone, gli altri "mettilo a posto, non è tuo".
static func wronged_me(mind: NpcMind, other: StringName) -> bool:
	for m: Memory in mind.memory.about(other):
		if GRADES.has(m.verb) and (m.object == mind.npc_id or (m.place != &"" and m.place == mind.home_place)):
			return true
	return false


## Di chi era la roba, nel furto più recente di `other` che `mind` ricorda (&"" = non sa).
static func victim_of_theft(mind: NpcMind, other: StringName) -> StringName:
	var best: Memory = null
	for m: Memory in mind.memory.about(other):
		if m.verb in [&"stole_from", VERB_TOOK_AWAY, VERB_MOVED, &"carries_item_of"] and (best == null or m.game_time > best.game_time):
			best = m
	return best.object if best != null else &""
