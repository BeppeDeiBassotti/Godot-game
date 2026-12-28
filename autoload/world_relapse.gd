class_name WorldRelapse
extends RefCounted
## Aiutante di WorldState: la colla della ricaduta di chi aveva smesso di bere
## (sim/substances/relapse.gd). Dopo il tick di chi ha un passato guarda chi c'è intorno
## e fa passare ogni conseguenza dalle porte di sempre: i fatti da RumorBus.report, i
## soldi da Money.pay, le battute ad alta voce dal segnale armed_seen (NpcVoice), il
## registro da GameLog. Le regole stanno in Relapse; qui niente numeri.

## Per quante ore di gioco, da ogni controllo, chi è fuori non prova a rientrare (si
## rinnova a ogni tick finché resta fuori).
const KEPT_OUT_HOURS := 24.0

var _w: Node  # WorldState


func _init(world: Node) -> void:
	_w = world


## Una mente appena nata: chi ha un passato impara le azioni del bere (valgono solo
## quando ci ricasca) e del dormire fuori.
func teach(mind: NpcMind) -> void:
	for a in Relapse.actions(mind.npc_id):
		mind.actions.append(a)


## Dopo il tick di `mind` (WorldChecks.after_tick).
func check(mind: NpcMind) -> void:
	if not Relapse.is_recovering(mind.npc_id) or mind.vice.is_empty() or mind.is_dead():
		return
	_home(mind)
	var d := Relapse.info(mind.npc_id)
	var ctx: WorldContext = _w._context()
	var now := ctx.total_hours()
	var spouse: NpcMind = _w.minds.get(StringName(d["spouse"]))
	if spouse != null and spouse.is_dead():
		spouse = null
	if int(mind.vice.get("day", 0)) != ctx.day:
		_new_day(mind, spouse, ctx)
	if Relapse.survived(mind, ctx.day):
		_log("%s è stato soccorso in tempo: prova a smettere" % mind.first_name(), [mind.npc_id])
	if spouse != null and Relapse.should_take_back(mind, spouse, ctx.day):
		Relapse.take_back(mind)
		_home(mind)
		_say(spouse.npc_id, &"ricaduta_ripreso")
		_log("%s riprende %s in casa" % [spouse.first_name(), mind.first_name()], [mind.npc_id, spouse.npc_id])
	if Relapse.stage(mind) == Relapse.Stage.CLEAN:
		return
	var place: StringName = _w.npc_places.get(mind.npc_id, &"")
	var adults: Array[StringName] = []
	var child_here := false
	for other_id in ctx.people_at(place, mind.npc_id):
		var other: NpcMind = _w.minds.get(other_id)
		if other == null or other.is_asleep() or other.is_knocked_out():
			continue
		if other_id == StringName(d["child"]):
			child_here = true
		elif not Childhood.is_child(other):
			adults.append(other_id)
	var player_here: bool = place != &"" and _w.player_place == place
	_first_glass(mind, spouse, adults, place, ctx)
	_till(mind, spouse, ctx)
	var shows := SubstanceRules.signs(mind.agent.condition, now) >= SubstanceRules.Sign.TIPSY or _drinking_now(mind)
	if shows and child_here:
		_child(mind, StringName(d["child"]), place, ctx)
	if shows and spouse != null and adults.has(spouse.npc_id) and Relapse.stage(mind) >= Relapse.Stage.VISIBLE:
		_caught(mind, spouse, place, ctx)
	var listeners := adults.size() + (1 if player_here else 0)
	var secret_id := Relapse.blurt(mind, listeners, ctx.day, now)
	if secret_id != &"":
		_blurt(mind, secret_id, adults, player_here, place, now)
	elif Relapse.nasty_joke(mind, listeners, ctx.day, now):
		_say(mind.npc_id, &"ricaduta_battuta")
		_report_drinking(mind, adults, place)
	if Relapse.should_collapse(mind, now) and Relapse.collapse(mind, now):
		_log("%s crolla a terra: ha bevuto troppo, senza soccorso muore" % mind.first_name(), [mind.npc_id])
	if spouse != null and Relapse.should_throw_out(mind, spouse):
		mind.vice["home"] = String(mind.home_place)
		Relapse.throw_out(mind)
		_home(mind)
		_say(spouse.npc_id, &"ricaduta_cacciato")
		_log("%s butta %s fuori di casa" % [spouse.first_name(), mind.first_name()], [mind.npc_id, spouse.npc_id])


## Il giorno nuovo: la moglie che lo sa lo stima un po' meno, lui scende o risale, e il
## sabato della grappa lo cacciano dal lavoro di fuori.
func _new_day(mind: NpcMind, spouse: NpcMind, ctx: WorldContext) -> void:
	if spouse != null:
		Relapse.wear(mind, spouse, ctx.day)
	for e in Relapse.daily(mind, ctx.day):
		match StringName(e["kind"]):
			Relapse.EVENT_DEEPER:
				_log("%s scende di un gradino: %s" % [mind.first_name(), Relapse.STAGE_NAMES[int(e["stage"])]], [mind.npc_id])
			Relapse.EVENT_GAVE_IN:
				_log("%s stava smettendo e ci ricasca" % mind.first_name(), [mind.npc_id])
			Relapse.EVENT_CLEAN:
				_log("%s è di nuovo pulito" % mind.first_name(), [mind.npc_id])
	if Relapse.sacked(mind, ctx.weekday()):
		_log("%s si presenta ubriaco al lavoro di fuori e lo cacciano" % mind.first_name(), [mind.npc_id])


## Chi c'era quando ha accettato il primo bicchiere dal giocatore sa che ha bevuto e
## chi è stato; se c'era la moglie, lo ha visto con i suoi occhi.
func _first_glass(mind: NpcMind, spouse: NpcMind, adults: Array[StringName], place: StringName, ctx: WorldContext) -> void:
	var by := Relapse.made_by(mind)
	if by == &"" or not Relapse.mark(mind, "detto_chi"):
		return
	_log("%s ha ripreso a bere (il primo bicchiere da: %s)" % [mind.first_name(), by], [mind.npc_id])
	var others: Array[StringName] = []
	for id in adults:
		if spouse == null or id != spouse.npc_id:
			others.append(id)
	_report_drinking(mind, others, place)
	_report_made(mind, others, place)
	if spouse != null and adults.has(spouse.npc_id):
		_caught(mind, spouse, place, ctx)


func _report_made(mind: NpcMind, witnesses: Array[StringName], place: StringName) -> void:
	var by := Relapse.made_by(mind)
	if by == &"":
		return
	for w in witnesses:
		var witness: NpcMind = _w.minds.get(w)
		if witness == null:
			continue
		var fact := RumorBus.make_fact(by, Relapse.VERB_MADE, mind.npc_id, place, Relapse.made_weight(witness, mind.npc_id))
		RumorBus.report(fact, [w] as Array[StringName])


func _report_drinking(mind: NpcMind, witnesses: Array[StringName], place: StringName) -> void:
	var fresh: Array[StringName] = []
	for w in witnesses:
		if Relapse.notice(mind, w):
			fresh.append(w)
	if fresh.is_empty():
		return
	RumorBus.report(RumorBus.make_fact(mind.npc_id, Relapse.VERB_DRINKS, &"", place, Relapse.DRINKS_WEIGHT), fresh)


## La moglie lo vede brillo (o le manca la cassa): la sfuriata, e viene a sapere da chi
## è partita.
func _caught(mind: NpcMind, spouse: NpcMind, place: StringName, ctx: WorldContext) -> void:
	if not Relapse.caught_by_spouse(mind, spouse, ctx.day, ctx.total_hours()):
		return
	_say(spouse.npc_id, &"ricaduta_moglie_scopre")
	RumorBus.report(RumorBus.make_fact(mind.npc_id, Relapse.VERB_DRINKS, &"", place, Relapse.DRINKS_WEIGHT), [spouse.npc_id] as Array[StringName])
	_report_made(mind, [spouse.npc_id] as Array[StringName], place)
	_log("%s si accorge che %s beve" % [spouse.first_name(), mind.first_name()], [mind.npc_id, spouse.npc_id])


## Il bambino lo vede: smette per davvero o crolla (Relapse.child_saw). Il bambino lo
## racconta a casa come ogni cosa vista.
func _child(mind: NpcMind, child: StringName, place: StringName, ctx: WorldContext) -> void:
	var outcome := Relapse.child_saw(mind, ctx.day)
	if outcome == &"":
		return
	_say(mind.npc_id, &"ricaduta_bambino_smette" if outcome == Relapse.CHILD_QUITS else &"ricaduta_bambino_crolla")
	if Relapse.notice(mind, child):
		RumorBus.report(RumorBus.make_fact(mind.npc_id, Relapse.VERB_DRINKS, &"", place, Relapse.DRINKS_WEIGHT), [child] as Array[StringName])
	_log("%s lo vede bere: %s %s" % [child, mind.first_name(), "smette" if outcome == Relapse.CHILD_QUITS else "crolla"], [mind.npc_id, child])


## Gli scappa il segreto davanti a chi c'è: da adesso è un fatto che gira (e le
## conseguenze, quando lo sanno tutti, sono quelle di SecretAftermath).
func _blurt(mind: NpcMind, secret_id: StringName, adults: Array[StringName], player_here: bool, place: StringName, now: float) -> void:
	var secret: Secret = null
	for s in mind.secrets:
		if s.id == secret_id:
			secret = s
	var d := Relapse.info(mind.npc_id)
	_say(mind.npc_id, &"ricaduta_scappa_lavoro" if secret_id == StringName(d["act"]) else &"ricaduta_scappa")
	_report_drinking(mind, adults, place)
	if secret == null or not secret.has_fact():
		return
	if not adults.is_empty():
		var fact := secret.fact_memory(now)
		fact.id = StringName("%s_detto_%d" % [secret.id, int(now)])
		fact.source = Memory.Source.HEARD
		fact.heard_from = mind.npc_id
		fact.place = place
		RumorBus.report(fact, adults)
	if player_here and _w.player_knowledge != null:
		(_w.player_knowledge as PlayerKnowledge).find_clue(Clue.confessed_id(secret.id), now, SecretRules.HOW_TOLD)
	_log("%s da brillo si lascia scappare: %s" % [mind.first_name(), secret.title], [mind.npc_id])


## I soldi presi dalla cassa (che è la tasca di chi incassa: la moglie).
func _till(mind: NpcMind, spouse: NpcMind, ctx: WorldContext) -> void:
	if spouse == null:
		return
	var amount := mini(Relapse.till_take(mind, ctx.day), spouse.agent.money)
	if amount <= 0:
		return
	Money.pay(spouse.agent, mind.agent, amount)
	if Relapse.till_taken(mind, amount) and Relapse.mark(mind, "cassa"):
		_caught(mind, spouse, _w.npc_places.get(spouse.npc_id, &""), ctx)


## Chi è fuori di casa non ci abita più (niente letto, niente dispensa) e la sua "casa"
## è la strada; ripreso, torna tutto come prima. Si può chiamare quante volte si vuole:
## dopo un caricamento rimette le cose a posto.
func _home(mind: NpcMind) -> void:
	var saved := StringName(String(mind.vice.get("home", "")))
	if saved == &"":
		return
	var house: Household = _w.households.get(saved)
	# la casa e i letti di casa (il suo, quello della moglie): finché è fuori non ci prova
	# nemmeno (NpcMind.blocked_until)
	var shut: Array[StringName] = [saved, StringName("letto_%s" % mind.npc_id)]
	if house != null:
		for id in house.members:
			shut.append(StringName("letto_%s" % id))
	if Relapse.is_out(mind):
		if house != null and house.owner_id != mind.npc_id:
			house.members.erase(mind.npc_id)
		mind.home_place = StringName(Relapse.info(mind.npc_id)["street"])
		for place in shut:
			mind.blocked_until[place] = GameClock.time.total_hours + KEPT_OUT_HOURS
		return
	if house != null and not house.has_member(mind.npc_id):
		house.members.append(mind.npc_id)
	mind.home_place = saved
	for place in shut:
		mind.blocked_until.erase(place)
	mind.vice.erase("home")


func _drinking_now(mind: NpcMind) -> bool:
	return mind.current is RelapseAction and mind.current.consumes_item != &"" and mind.current_elapsed > 0.0


func _say(npc_id: StringName, situation: StringName) -> void:
	_w.armed_seen.emit(npc_id, situation, {})


func _log(text: String, who: Array[StringName]) -> void:
	GameLog.add(EventLog.Kind.EVENTO, text, who)
