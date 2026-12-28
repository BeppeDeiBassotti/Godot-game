class_name Relapse
extends RefCounted
## La ricaduta di chi aveva smesso (deciso dall'utente il 12/12/2026: solo Gigi, vino e
## grappa di Ernesto, niente droghe). Chi è in RECOVERING non beve da anni e a un
## bicchiere offerto dice di no, ma cede se è giù di morale, se chi offre gli sta a cuore
## o se glielo si chiede tante volte. Dal primo bicchiere il corpo si ricorda (la
## dipendenza riparte alta) e comincia la discesa a gradini:
##   1 HIDDEN   beve di nascosto;
##   2 VISIBLE  si vede: battute cattive, soldi presi dalla cassa, la moglie se ne accorge;
##   3 TALKS    da brillo gli scappa il suo segreto più grosso davanti a chi c'è;
##   4 HEAVY    passa alla grappa, perde il lavoro di fuori e racconta anche quello;
##   5 BOTTOM   la moglie lo butta fuori di casa e dorme per strada.
## Se ne esce: può convincerlo il giocatore, la moglie che lo sgrida ai primi gradini,
## e soprattutto il bambino: se lo vede bere, ai primi gradini smette da solo e per
## davvero, più giù crolla del tutto.
## Logica pura. Lo stato sta in NpcMind.vice (si salva con la mente); la colla è
## autoload/world_relapse.gd, le righe del dialogo in sim/dialogue/relapse_talk.gd.

enum Stage { CLEAN, HIDDEN, VISIBLE, TALKS, HEAVY, BOTTOM }
## Per F3 e per il registro della partita.
const STAGE_NAMES := {
	Stage.CLEAN: "pulito", Stage.HIDDEN: "beve di nascosto", Stage.VISIBLE: "si vede",
	Stage.TALKS: "parla troppo", Stage.HEAVY: "grappa", Stage.BOTTOM: "il fondo",
}

## Chi aveva smesso, e con cosa. "light"/"heavy": cosa beve ai primi gradini e da HEAVY;
## "den": dove beve; "street": dove dorme se lo buttano fuori; "spouse": chi lo butta
## fuori; "child": il bambino che lo può fermare; "secret": quello che gli scappa da
## brillo; "act": il lavoro di fuori che perde, e il segreto che ci sta dietro;
## "supplier": da chi compra la roba pesante.
const RECOVERING := {
	&"gigi": {
		"effect": SubstanceRules.ALCOHOL, "light": &"vino", "heavy": &"grappa",
		"den": &"osteria", "street": &"fermata", "spouse": &"rosa", "child": &"nino",
		"secret": &"padre_nino", "act": &"grande_luigini", "supplier": &"ernesto",
	},
}

## Il corpo si ricorda: al primo bicchiere la dipendenza riparte almeno da qui, e ogni
## dose conta DOSE_EXTRA volte in più di quella di chi non ha un passato.
const REMEMBERS := 45.0
const DOSE_EXTRA := 2.0
## Giorni in cui beve a un gradino prima di scendere al successivo.
const DAYS_TO_NEXT := {Stage.HIDDEN: 2, Stage.VISIBLE: 3, Stage.TALKS: 3}
## Dal gradino HEAVY, dopo questi giorni di grappa la moglie che lo sa lo butta fuori
## comunque; prima, se la stima di lei per lui scende sotto THROW_OUT_BELOW.
const HEAVY_PATIENCE := 3
const THROW_OUT_BELOW := 10.0
## Quanto perde ogni giorno presso la moglie che lo sa, finché beve (stima, fiducia).
const WEAR_AFFECTION := -3.0
const WEAR_TRUST := -4.0
## La prima volta che la moglie se ne accorge.
const CAUGHT_AFFECTION := -8.0
const CAUGHT_TRUST := -15.0
## Giorni senza bere dopo i quali è di nuovo pulito, e dopo i quali la moglie lo riprende.
const CLEAN_AFTER := 7
## Giorni di grappa sul fondo (fuori di casa) dopo i quali il corpo cede: crolla a terra
## moribondo, e senza soccorso muore (AgentCondition.collapse, CombatRules.DYING_HOURS).
const DEADLY_DAYS := 4
## Causa di morte di chi muore così (DeathRegistry).
const CAUSE_DRINK := &"alcol"
## Umore di chi è stato ripreso per i capelli.
const SURVIVED_MOOD := -10.0
const BACK_AFTER := 3
## Chi sta provando a smettere ci ricasca quando l'umore scende fin qui (e la voglia c'è).
const BREAK_MOOD := -10.0

## Quanto cede a un bicchiere offerto (0..1), da pulito.
const YIELD_BASE := 0.05
## Con l'umore a terra (−AgentState.MOOD_LIMIT) si aggiunge tutto questo.
const YIELD_MOOD := 0.35
## Con la stima per chi offre al massimo: non sa dire di no a nessuno, a un amico meno.
const YIELD_REGARD := 0.3
## Ogni volta che ha già detto di no lo consuma un po'.
const YIELD_WORN := 0.05
const YIELD_WORN_MAX := 0.2
## Il venerdì, dopo la sera delle carte (ha perso l'incasso).
const YIELD_AFTER_CARDS := 0.15
const CARDS_MORNING_AFTER := 4  # venerdì (lunedì = 0)
## Quando ha già ripreso, e quando sta provando a smettere.
const YIELD_DRINKING := 0.95
const YIELD_QUITTING := 0.3

## Dalla cassa della moglie, ogni giorno in cui beve, per gradino; da quanti euro spariti
## lei se ne accorge.
const TILL_PER_DAY := {Stage.VISIBLE: 5, Stage.TALKS: 8, Stage.HEAVY: 15}
const TILL_NOTICED := 20
## Quanto paga la bottiglia pesante a chi gliela vende, quando ha i soldi.
const HEAVY_PRICE := 6
## Il giorno in cui va al lavoro di fuori (sabato) e lo cacciano.
const ACT_WEEKDAY := 5
## Umore: cacciato dal lavoro di fuori, visto dal bambino, buttato fuori di casa.
const SACKED_MOOD := -20.0
const CHILD_MOOD := -25.0
const OUT_MOOD := -20.0

## I fatti che il paese giudica (gradi in Offense.GRADES).
const VERB_DRINKS := &"drinks_again"      ## lui: ha ripreso a bere
const VERB_MADE := &"made_relapse"        ## chi gli ha rimesso il bicchiere in mano
const DRINKS_WEIGHT := -10.0
## Quanto pesa per chi gli vuole bene sapere chi è stato: base, più la stima per lui.
const MADE_WEIGHT := -15.0
const MADE_PER_REGARD := -0.5

## Cosa è successo oggi (daily, e le funzioni qui sotto): per il registro e la colla.
const EVENT_DEEPER := &"scende"
const EVENT_GAVE_IN := &"ci_ricasca"
const EVENT_CLEAN := &"pulito"
## Come finisce quando il bambino lo vede.
const CHILD_QUITS := &"smette"
const CHILD_COLLAPSES := &"crolla"

## Le battute, nella voce di chi le dice (per ora Gigi e Rosa). Dentro le varianti
## [[a|b]] niente <<Lei|tu>>: la sbarra le spezza.
const LINES := {
	&"offerta_ex_no": "[[No no no. Io verso, non bevo. Dal duemiladiciassette.|Per me la tonica col limone, che sembra un gin. A te cosa verso?|La sai quella dell'oste che non beve? Sono io. Non fa ridere, lo so.]]",
	&"offerta_ex_si": "[[Uno. Uno solo, per festeggiare. E alla Rosa non una parola.|Eh… a te non so dire di no. Uno, e poi basta.|Ma sì. Cosa vuoi che faccia, un bicchiere. Uno.]]",
	&"offerta_ex_ancora": "[[Versa, versa. Tanto ormai.|Questo sì che è un amico. Riempi.|Ai miei tempi si diceva: il primo non conta. Neanche il decimo.]]",
	&"offerta_ex_smette": "[[Non farmi questo, che sto provando a smettere.|Mettilo via. Mettilo via, ti prego.]]",
	&"offerta_ex_giurato": "No. Stavolta no. L'ho promesso a uno alto così.",
	&"ricaduta_battuta": "[[La sai quella dell'ostessa che conta i soldi due volte? Io sì. Ci dormo insieme.|Ai miei tempi la gente rideva. Adesso guardate tutti il mio bicchiere, e me lo contate.|La sai quella del paese dove nessuno ha niente da nascondere? Neanch'io. Non esiste.]]",
	&"ricaduta_scappa": "[[Uno solo. Per il bambino. Cioè… quale bambino, non c'è nessun bambino.|Il Nino ha le mie orecchie. L'avete visto? Le mie. Fatevi due conti.|Io un figlio ce l'ho, sapete? Sta a venti metri da qui e mi chiama «signor Gigi».]]",
	&"ricaduta_scappa_lavoro": "[[Il Grande Luigini! Applausi! L'hanno buttato fuori da un matrimonio, il Grande Luigini.|Non ho nessun fratello a Torino. Avevo un cilindro. Mi hanno tolto anche quello.]]",
	&"ricaduta_bambino_smette": "Nino… no. Non guardarmi così. Basta. Ho finito, guarda: lo butto via.",
	&"ricaduta_bambino_crolla": "Vai a casa, Nino. Vai dalla mamma. Il signor Gigi è solo stanco. Solo stanco.",
	&"ricaduta_moglie_scopre": "[[Luigi. Fammi sentire il fiato. Fammelo sentire!|Vent'anni ti ho messo a letto io. Vent'anni. Io non ricomincio.|Il prezzemolo. Ti sei mangiato il prezzemolo. Credi che non me lo ricordi?]]",
	&"ricaduta_cacciato": "Fuori. La chiave lasciala sul banco. Torni quando sei asciutto, se torni.",
	&"ricaduta_ripreso": "Entra, va'. Ma al primo bicchiere chiudo a chiave, e stavolta la chiave la butto nel torrente.",
	&"ricaduta_basta_si": "[[Hai ragione. Lo so che hai ragione. Da domani… no. Da adesso.|Va bene. Va bene, basta. Tienimi d'occhio, però. Da solo non mi fido.]]",
	&"ricaduta_basta_no": "[[Fatti un giro, va'. Che la predica me la fa già la Rosa.|La sai quella di quello che si faceva gli affari suoi? Campò cent'anni.]]",
	&"ricaduta_basta_colpa": "Tu? Proprio tu, che me l'hai messo in mano?",
	&"ricaduta_bambino_si": "…Chi te l'ha detto. No, non dirmelo. Se mi vede così… Basta. Basta, ho finito.",
	&"ricaduta_detto_moglie": "[[Lo sentivo. Dal prezzemolo, lo sentivo. Ci penso io.|Il Gigi? Di nuovo? …Grazie. Adesso ci penso io.]]",
}


static func is_recovering(id: StringName) -> bool:
	return RECOVERING.has(id)


static func info(id: StringName) -> Dictionary:
	return RECOVERING.get(id, {})


## Lo stato della ricaduta di `mind` (NpcMind.vice), creato pulito la prima volta.
static func state(mind: NpcMind) -> Dictionary:
	if mind.vice.is_empty():
		mind.vice = {"stage": Stage.CLEAN, "drink_days": 0, "last_day": 0, "day": 0, "by": "", "offers": 0,
			"quit_day": 0, "firm": false, "known": [], "out": false, "fired": [], "till": 0, "till_day": 0,
			"blurt_day": 0, "blurts": 0, "joke_day": 0}
	return mind.vice


## Il gradino a cui è (CLEAN per chi non ha un passato).
static func stage(mind: NpcMind) -> Stage:
	if mind == null or mind.vice.is_empty():
		return Stage.CLEAN
	return int(mind.vice.get("stage", Stage.CLEAN)) as Stage


## Sta provando a smettere.
static func is_quitting(mind: NpcMind) -> bool:
	return stage(mind) != Stage.CLEAN and int(mind.vice.get("quit_day", 0)) > 0


## Ha ripreso e adesso berrebbe (le sue azioni del bere valgono solo così).
static func wants_drink(mind: NpcMind) -> bool:
	return stage(mind) != Stage.CLEAN and not is_quitting(mind)


## È fuori di casa.
static func is_out(mind: NpcMind) -> bool:
	return bool(mind.vice.get("out", false))


## Chi gli ha rimesso il bicchiere in mano (&"" se ha fatto da solo o è pulito).
static func made_by(mind: NpcMind) -> StringName:
	return StringName(String(mind.vice.get("by", "")))


## `item_id` è proprio la cosa da cui `mind` si tiene lontano: decide questo file, non
## le regole normali di OfferTalk.
static func guards(mind: NpcMind, item_id: StringName) -> bool:
	if not is_recovering(mind.npc_id):
		return false
	var d: Dictionary = SubstanceRules.BY_ITEM.get(item_id, {})
	return not d.is_empty() and StringName(d["effect"]) == StringName(info(mind.npc_id)["effect"])


## Quanto cede oggi a un bicchiere offerto da `who` (0..1; 0 = ha giurato).
static func yield_chance(mind: NpcMind, who: StringName, weekday: int) -> float:
	var st := state(mind)
	if is_quitting(mind):
		return 0.0 if bool(st["firm"]) else YIELD_QUITTING + _mood_part(mind)
	if stage(mind) != Stage.CLEAN:
		return YIELD_DRINKING
	var v := YIELD_BASE + _mood_part(mind)
	v += YIELD_REGARD * clampf(mind.regard_for(who) / 100.0, -1.0, 1.0)
	v += minf(YIELD_WORN * float(int(st["offers"])), YIELD_WORN_MAX)
	if weekday == CARDS_MORNING_AFTER:
		v += YIELD_AFTER_CARDS
	return clampf(v, 0.0, 1.0)


## I motivi, a parole, sotto la riga "Offri…".
static func yield_factors(mind: NpcMind, who: StringName, weekday: int) -> PackedStringArray:
	var out := PackedStringArray()
	var st := state(mind)
	if is_quitting(mind):
		out.append("Ha giurato di smettere" if bool(st["firm"]) else "Sta provando a smettere")
	elif stage(mind) != Stage.CLEAN:
		out.append("Ha già ripreso a bere")
	else:
		out.append("Non beve da anni")
		if int(st["offers"]) > 0:
			out.append("Gliel'hai già offerto")
		if weekday == CARDS_MORNING_AFTER:
			out.append("Ieri sera ha perso a carte")
		if mind.regard_for(who) >= Persuasion.LIKES:
			out.append("A te non sa dire di no")
	if mind.agent.mood_bonus <= BREAK_MOOD:
		out.append("È giù di morale")
	return out


static func _mood_part(mind: NpcMind) -> float:
	return YIELD_MOOD * clampf(-mind.agent.mood_bonus / AgentState.MOOD_LIMIT, 0.0, 1.0)


## Ha detto di no a un bicchiere: la prossima volta gli costa di più.
static func refused(mind: NpcMind) -> void:
	var st := state(mind)
	st["offers"] = int(st["offers"]) + 1


## `mind` ha bevuto una dose di `item_id` (già presa: SubstanceRules.take): offerta da
## `by`, o di suo (&""). Vero se è la caduta: il primo bicchiere dopo gli anni puliti.
static func on_drink(mind: NpcMind, item_id: StringName, by: StringName, day: int) -> bool:
	if not guards(mind, item_id):
		return false
	var st := state(mind)
	var fell := stage(mind) == Stage.CLEAN
	if fell:
		st["stage"] = Stage.HIDDEN
		st["by"] = String(by)
		st["drink_days"] = 0
	st["quit_day"] = 0
	st["firm"] = false
	if int(st["last_day"]) != day:
		st["last_day"] = day
		st["drink_days"] = int(st["drink_days"]) + 1
		if stage(mind) == Stage.BOTTOM:
			st["bottom_days"] = int(st.get("bottom_days", 0)) + 1
	var cond := mind.agent.condition
	var effect := StringName(info(mind.npc_id)["effect"])
	var extra := float(Dependence.PER_DOSE.get(effect, 0.0)) * DOSE_EXTRA
	cond.dependence[effect] = minf(100.0, maxf(Dependence.level(cond, effect), REMEMBERS) + extra)
	return fell


## Una volta al giorno (`day` nuovo): scende di un gradino se ha bevuto abbastanza, ci
## ricasca se stava smettendo ed è a terra, torna pulito dopo abbastanza giorni asciutti.
## Restituisce cosa è successo: [{"kind": EVENT_…, "stage": gradino}].
static func daily(mind: NpcMind, day: int) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var st := state(mind)
	if int(st["day"]) == day:
		return events
	st["day"] = day
	var now_stage := stage(mind)
	if now_stage == Stage.CLEAN:
		return events
	if is_quitting(mind):
		# anche da fuori casa: pulito lo diventa lo stesso, che la moglie lo riprenda o no
		if day - int(st["last_day"]) > CLEAN_AFTER:
			_reset(st)
			events.append({"kind": EVENT_CLEAN, "stage": Stage.CLEAN})
		elif not bool(st["firm"]) and breaks(mind):
			st["quit_day"] = 0
			events.append({"kind": EVENT_GAVE_IN, "stage": now_stage})
	elif DAYS_TO_NEXT.has(now_stage) and int(st["drink_days"]) >= int(DAYS_TO_NEXT[now_stage]):
		st["stage"] = now_stage + 1
		st["drink_days"] = 0
		events.append({"kind": EVENT_DEEPER, "stage": now_stage + 1})
	return events


## Chi sta smettendo ci ricasca: è a terra e il corpo la vuole ancora.
static func breaks(mind: NpcMind) -> bool:
	var effect := StringName(info(mind.npc_id)["effect"])
	return mind.agent.mood_bonus <= BREAK_MOOD and Dependence.is_hooked(mind.agent.condition, effect)


## Prova a smettere da oggi. `firm`: l'ha giurato (il bambino l'ha visto), non ci ricasca
## da solo e a un bicchiere offerto dice sempre di no.
static func quit(mind: NpcMind, day: int, firm := false) -> void:
	if stage(mind) == Stage.CLEAN:
		return
	var st := state(mind)
	st["quit_day"] = day
	st["firm"] = firm or bool(st["firm"])


static func _reset(st: Dictionary) -> void:
	st["stage"] = Stage.CLEAN
	st["quit_day"] = 0
	st["firm"] = false
	st["drink_days"] = 0
	st["offers"] = 0
	st["by"] = ""
	st["known"] = []
	st["fired"] = []
	st["till"] = 0
	st["bottom_days"] = 0
	st["collapsed"] = false


## `who` lo sa (l'ha visto, gliel'hanno detto).
static func knows(mind: NpcMind, who: StringName) -> bool:
	return (mind.vice.get("known", []) as Array).has(String(who))


## `who` se ne accorge adesso. Vero la prima volta.
static func notice(mind: NpcMind, who: StringName) -> bool:
	if stage(mind) == Stage.CLEAN or knows(mind, who):
		return false
	(state(mind)["known"] as Array).append(String(who))
	return true


## La moglie (o il marito) se ne accorge per la prima volta: gliela fa pagare, e ai
## primi gradini la sgridata basta a farlo provare a smettere. Vero se è la prima volta.
static func caught_by_spouse(mind: NpcMind, spouse: NpcMind, day: int, now: float) -> bool:
	if not notice(mind, spouse.npc_id):
		return false
	spouse.relationship_with(mind.npc_id).adjust_lasting(CAUGHT_AFFECTION, CAUGHT_TRUST)
	ReactionRules.react(spouse, Reaction.Kind.ANGER, mind.npc_id, now)
	if stage(mind) <= Stage.VISIBLE and wants_drink(mind):
		quit(mind, day)
	return true


## Ogni giorno in cui beve e la moglie lo sa, lei lo stima un po' meno.
static func wear(mind: NpcMind, spouse: NpcMind, day: int) -> void:
	if knows(mind, spouse.npc_id) and wants_drink(mind) and int(mind.vice.get("last_day", 0)) >= day - 1:
		spouse.relationship_with(mind.npc_id).adjust_lasting(WEAR_AFFECTION, WEAR_TRUST)


## La moglie lo butta fuori: lo sa, lui è alla grappa e non smette, e lei non ne può più
## (o non stanno più insieme: il segreto è uscito).
static func should_throw_out(mind: NpcMind, spouse: NpcMind) -> bool:
	if is_out(mind) or not wants_drink(mind) or spouse == null or spouse.is_dead():
		return false
	if Bonds.partner_of(spouse) != mind.npc_id and knows(mind, spouse.npc_id):
		return true
	if stage(mind) < Stage.HEAVY or not knows(mind, spouse.npc_id):
		return false
	return spouse.regard_for(mind.npc_id) < THROW_OUT_BELOW or int(mind.vice.get("drink_days", 0)) >= HEAVY_PATIENCE


## Buttato fuori: è il fondo.
static func throw_out(mind: NpcMind) -> void:
	var st := state(mind)
	st["stage"] = Stage.BOTTOM
	st["out"] = true
	mind.agent.add_mood(OUT_MOOD)


## La moglie lo riprende: è asciutto da BACK_AFTER giorni e stanno ancora insieme.
static func should_take_back(mind: NpcMind, spouse: NpcMind, day: int) -> bool:
	if not is_out(mind) or wants_drink(mind) or spouse == null or spouse.is_dead():
		return false
	return day - int(mind.vice.get("last_day", 0)) >= BACK_AFTER and Bonds.partner_of(spouse) == mind.npc_id


## Ripreso in casa: resta uno che sta smettendo, e lo sanno.
static func take_back(mind: NpcMind) -> void:
	var st := state(mind)
	st["out"] = false
	if stage(mind) != Stage.CLEAN:
		st["stage"] = Stage.VISIBLE
	st["drink_days"] = 0


## Sul fondo da DEADLY_DAYS giorni di bevute, e ha bevuto anche adesso: il corpo cede.
static func should_collapse(mind: NpcMind, now: float) -> bool:
	if stage(mind) != Stage.BOTTOM or not wants_drink(mind) or int(mind.vice.get("bottom_days", 0)) < DEADLY_DAYS:
		return false
	var cond := mind.agent.condition
	return not cond.is_dying() and not cond.is_dead() and SubstanceRules.signs(cond, now) >= SubstanceRules.Sign.TIPSY


## Crolla a terra moribondo: chi lo trova in tempo lo può soccorrere, se no muore di
## CAUSE_DRINK. False se non è successo.
static func collapse(mind: NpcMind, now: float) -> bool:
	if not mind.agent.condition.collapse(now, CAUSE_DRINK):
		return false
	var st := state(mind)
	st["collapsed"] = true
	st["bottom_days"] = 0
	return true


## L'hanno soccorso in tempo dopo il crollo: da oggi prova a smettere (non è un
## giuramento: se resta a terra di morale ci può ricascare). True una volta sola.
static func survived(mind: NpcMind, day: int) -> bool:
	var cond := mind.agent.condition
	if not bool(mind.vice.get("collapsed", false)) or cond.is_dying() or cond.is_dead():
		return false
	mind.vice["collapsed"] = false
	quit(mind, day)
	mind.agent.add_mood(SURVIVED_MOOD)
	return true


## Il bambino lo vede bere (una volta sola): ai primi gradini smette per davvero
## (CHILD_QUITS), dalla grappa in giù crolla (CHILD_COLLAPSES). &"" se è già successo.
static func child_saw(mind: NpcMind, day: int) -> StringName:
	if not wants_drink(mind) or not _fire(mind, "bambino"):
		return &""
	mind.agent.add_mood(CHILD_MOOD)
	if stage(mind) <= Stage.TALKS:
		quit(mind, day, true)
		return CHILD_QUITS
	var st := state(mind)
	st["drink_days"] = int(st["drink_days"]) + HEAVY_PATIENCE
	return CHILD_COLLAPSES


## Da brillo, con qualcuno davanti, gli scappa un segreto (una volta al giorno): l'id
## del segreto, o &"". Da HEAVY, dopo che l'hanno cacciato dal lavoro di fuori, alterna
## con quello.
static func blurt(mind: NpcMind, listeners: int, day: int, now: float) -> StringName:
	if stage(mind) < Stage.TALKS or listeners <= 0 or mind.is_asleep() or mind.is_knocked_out():
		return &""
	var st := state(mind)
	if int(st.get("blurt_day", 0)) == day or SubstanceRules.signs(mind.agent.condition, now) < SubstanceRules.Sign.TIPSY:
		return &""
	st["blurt_day"] = day
	st["blurts"] = int(st.get("blurts", 0)) + 1
	var d := info(mind.npc_id)
	if has_fired(mind, "cacciato_lavoro") and int(st["blurts"]) % 2 == 0:
		return StringName(d["act"])
	return StringName(d["secret"])


## Una battuta cattiva al giorno, da brillo, da quando si vede.
static func nasty_joke(mind: NpcMind, listeners: int, day: int, now: float) -> bool:
	if stage(mind) < Stage.VISIBLE or listeners <= 0 or mind.is_asleep() or mind.is_knocked_out():
		return false
	var st := state(mind)
	if int(st.get("joke_day", 0)) == day or SubstanceRules.signs(mind.agent.condition, now) < SubstanceRules.Sign.TIPSY:
		return false
	st["joke_day"] = day
	return true


## Il sabato del lavoro di fuori, da quando è alla grappa: lo cacciano (una volta sola).
static func sacked(mind: NpcMind, weekday: int) -> bool:
	if stage(mind) < Stage.HEAVY or weekday != ACT_WEEKDAY or not wants_drink(mind):
		return false
	if not _fire(mind, "cacciato_lavoro"):
		return false
	mind.agent.add_mood(SACKED_MOOD)
	return true


## Quanti euro prende oggi dalla cassa (0 = niente, o già presi oggi).
static func till_take(mind: NpcMind, day: int) -> int:
	if not wants_drink(mind) or is_out(mind):
		return 0
	var st := state(mind)
	if int(st.get("till_day", 0)) == day or int(st["last_day"]) != day:
		return 0
	st["till_day"] = day
	return int(TILL_PER_DAY.get(stage(mind), 0))


## Ha preso `amount` euro: vero quando il buco è abbastanza grande da notarlo.
static func till_taken(mind: NpcMind, amount: int) -> bool:
	var st := state(mind)
	st["till"] = int(st["till"]) + amount
	return int(st["till"]) >= TILL_NOTICED


## Quanto pesa per `witness` sapere chi l'ha fatto ricadere.
static func made_weight(witness: NpcMind, fallen: StringName) -> float:
	return MADE_WEIGHT + MADE_PER_REGARD * maxf(witness.regard_for(fallen), 0.0)


static func has_fired(mind: NpcMind, what: String) -> bool:
	return (mind.vice.get("fired", []) as Array).has(what)


static func _fire(mind: NpcMind, what: String) -> bool:
	if has_fired(mind, what):
		return false
	(state(mind)["fired"] as Array).append(what)
	return true


## Segna una cosa fatta una volta sola dalla colla (es. "detto_chi": chi c'era al primo
## bicchiere l'ha già saputo). Vero la prima volta.
static func mark(mind: NpcMind, what: String) -> bool:
	return _fire(mind, what)


## Le azioni del bere e del dormire fuori di `npc_id` (vuoto per chi non ha un passato):
## la colla le aggiunge alla mente quando nasce. Valgono solo dal gradino giusto.
static func actions(npc_id: StringName) -> Array[NpcAction]:
	var out: Array[NpcAction] = []
	if not is_recovering(npc_id):
		return out
	var d := info(npc_id)
	out.append(RelapseAction.drink(&"bere_di_nascosto", "Bere di nascosto, in cantina", StringName(d["den"]), StringName(d["light"]), 1,
		Stage.HIDDEN, Stage.HIDDEN, [[9.0, 18.0]]))
	out.append(RelapseAction.drink(&"bere_al_banco", "Bere dietro il banco", StringName(d["den"]), StringName(d["light"]), 2,
		Stage.VISIBLE, Stage.TALKS, [[11.0, 23.5]]))
	var heavy := RelapseAction.drink(&"bere_grappa", "Bere la grappa dalla bottiglia", &"", StringName(d["heavy"]), 1,
		Stage.HEAVY, Stage.BOTTOM, [[9.0, 23.5]])
	heavy.pay_to = StringName(d["supplier"])
	heavy.price = HEAVY_PRICE
	out.append(heavy)
	out.append(RelapseAction.sleep_out(StringName(d["street"])))
	return out


## Per F3: "ricaduta: gradino 2 (si vede), beve da 3 giorni, lo sa: rosa".
static func describe(mind: NpcMind) -> String:
	if not is_recovering(mind.npc_id):
		return ""
	var st := state(mind)
	var now_stage := stage(mind)
	if now_stage == Stage.CLEAN:
		return "pulito (bicchieri rifiutati: %d)" % int(st["offers"])
	var parts := PackedStringArray(["gradino %d (%s)" % [now_stage, STAGE_NAMES[now_stage]]])
	if is_quitting(mind):
		parts.append("sta smettendo%s" % (" (giurato)" if bool(st["firm"]) else ""))
	else:
		parts.append("giorni a questo gradino: %d" % int(st["drink_days"]))
	if is_out(mind):
		parts.append("fuori di casa")
	if not (st["known"] as Array).is_empty():
		parts.append("lo sa: %s" % ", ".join(PackedStringArray(st["known"] as Array)))
	if String(st["by"]) != "":
		parts.append("per colpa di: %s" % String(st["by"]))
	return ", ".join(parts)
