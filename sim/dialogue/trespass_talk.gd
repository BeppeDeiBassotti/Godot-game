class_name TrespassTalk
extends RefCounted
## "Cosa ci fai qui?" (aiutante di DialogueSession come ThresholdTalk): chi trova il
## giocatore in una stanza di casa sua dove non deve stare (RoomRules), o fermo da un
## pezzo nel suo cortile (YardRules), lo ferma e gli chiede conto. Il giocatore può
## scusarsi e andarsene, inventarsi una scusa adatta al posto (percentuale di Persuasion),
## dire che cercava lui, chiedere di restare (percentuale), rispondere male o far finta
## di niente (la riga apposta, o Esc: CallOut.walked_off).
##
## La risposta non chiude la faccenda: decide quanto tempo ha per andarsene prima di
## passare per intruso (settle()). Chi si scusa ha tutto il tempo di trovare la porta, chi
## fa il furbo quasi niente. Vedi docs/schede/20_case_e_stanze.md, H3.

enum Move { SORRY, EXCUSE, SEEK, STAY, DEFY, IGNORE }

const ROOM := &"room"
const YARD := &"yard"

const LABELS := {
	Move.SORRY: "<<Ha|Hai>> ragione, <<scusi|scusa>>. Me ne vado subito.",
	Move.SEEK: "Cercavo proprio <<lei|te>>.",
	Move.STAY: "Posso restare un momento?",
	Move.DEFY: "Sto dove mi pare.",
	Move.IGNORE: "[Fai finta di niente]",
}
## Le scuse, secondo il posto (RoomInfo.kind): la seconda della lista se gliene ha già
## raccontata una. Chi non è in elenco usa EXCUSES_ANYWHERE.
const EXCUSES := {
	&"camera": ["Cercavo il bagno, ho sbagliato porta.", "Mi era sembrato di sentire qualcuno che si lamentava."],
	&"bagno": ["Mi scappava, non ce la facevo più.", "Volevo solo sciacquarmi le mani."],
	&"cucina": ["Ho sentito odore di bruciato e volevo controllare.", "Volevo solo un bicchiere d'acqua."],
	&"cantina": ["Ho sentito un rumore qui sotto, pensavo ai topi.", "Credevo fosse la porta per uscire."],
	&"retrobottega": ["Al banco non rispondeva nessuno.", "Credevo fosse l'uscita sul retro."],
	&"ufficio": ["Mi hanno detto di aspettare qui.", "Cercavo il bagno, ho sbagliato porta."],
}
const EXCUSES_ANYWHERE: Array = ["La porta era aperta, pensavo fosse successo qualcosa.", "Mi era sembrato di sentire chiamare."]
const EXCUSES_YARD: Array = ["Mi è caduta una moneta qui per terra.", "Ho visto scappare di qua una gallina."]
## Stanze che si somigliano: usano le scuse di un'altra.
const LIKE := {&"guardaroba": &"camera", &"camera_oscura": &"retrobottega", &"latrina": &"bagno", &"tinello": &"cucina",
	&"dispensa": &"cucina", &"soffitta": &"cantina", &"ripostiglio": &"cantina", &"studio": &"ufficio", &"archivio": &"ufficio"}

## Ore di gioco che gli restano per andarsene dopo ogni risposta (1 secondo vero = 1/150):
## chi si scusa ha una ventina di secondi, chi fa finta di niente tre.
const GRACE_SORRY := 0.14
const GRACE_BELIEVED := 0.20
const GRACE_CAUGHT := 0.08
const GRACE_DEFY := 0.04
const GRACE_IGNORE := 0.02
## Nel cortile: da dove riparte il conto di YardRules (0 = tutto il tempo, SEND_AWAY_AFTER = subito via).
const YARD_FROM := {
	&"fuoriposto_scusa": 0.0, &"fuoriposto_creduta": 0.2, &"fuoriposto_cercavi_me": 0.4, &"fuoriposto_resta": -0.8,
	&"fuoriposto_no": 0.5, &"fuoriposto_smascherata": 0.6, &"fuoriposto_sfida": 0.7, &"fuoriposto_ignorata": 0.75,
}
const EXCUSE_TAG := &"trespass_excuse"

## Battute di ripiego (situazioni di frasario facoltative, stesso id). Valgono per la
## stanza e per il cortile: niente "casa" né "di là".
const LINES := {
	&"fuoriposto_scusa": "[[Ecco, bene. La strada <<la sa|la sai>>.|Va bene. Ma la prossima volta si chiede prima.|Mh. <<Vada|Vai>>, <<vada|vai>>.]]",
	&"fuoriposto_creduta": "[[Ah. Va bene, può capitare. Ma adesso fuori.|Mh. Ci credo. Però <<non resti|non restare>> qui.]]",
	&"fuoriposto_smascherata": "[[Sì, come no. Fuori, prima che mi arrabbi.|Questa <<la racconti|raccontala>> a un altro. Via.]]",
	&"fuoriposto_cercavi_me": "[[Me? E allora si bussa, si chiama. <<Dica|Dimmi>>, in fretta.|Mi <<ha|hai>> trovato. Cosa c'è?]]",
	&"fuoriposto_resta": "[[Va bene, ma <<non tocchi|non toccare>> niente.|Mh. Un momento. E <<stia|stai>> dove <<la|ti>> vedo.]]",
	&"fuoriposto_no": "[[No. Adesso <<se ne va|te ne vai>>.|Neanche per idea. Fuori.]]",
	&"fuoriposto_sfida": "[[Dove <<le|ti>> pare? Qui comando io. Fuori!|Ah sì? <<Conti|Conta>> fino a tre e <<sparisca|sparisci>>.]]",
	&"fuoriposto_ignorata": "[[Ehi! Sto parlando con <<lei|te>>!|Ma <<mi sente|mi senti>>? Fuori di qui!]]",
}


## La domanda da aprire per una stanza. `v` è il giudizio di RoomRules; `hard` = l'ha già
## messo alla porta, o è un'intrusione seria: niente "cosa cerchi", subito "fuori".
static func in_room(room: RoomInfo, v: RoomRules.Verdict, hard: bool) -> Dictionary:
	return {"where": ROOM, "room": room, "verdict": v, "hard": hard}


static func in_yard() -> Dictionary:
	return {"where": YARD, "hard": false}


## Questo gradino di RoomRules apre il dialogo? Quando chiede, o quando mette alla porta
## uno a cui non ha ancora chiesto niente. La stanza proibita no: lì si grida e basta.
static func asks(event: RoomRules.Event, v: RoomRules.Verdict) -> bool:
	return v != RoomRules.Verdict.FORBIDDEN and event in [RoomRules.Event.ASK, RoomRules.Event.ORDER_OUT]


## Lo ferma e chiede. Da qui in poi `s.trespass` è la domanda aperta.
static func opening(s: DialogueSession, about: Dictionary, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	s.trespass = about
	if about["where"] == YARD:
		return s.say_or(&"cortile_chiede", ctx, rng, YardRules.LINES[&"cortile_chiede"])
	var event := RoomRules.Event.ORDER_OUT if about["hard"] else RoomRules.Event.ASK
	var situation := RoomRules.situation(event, about["verdict"])
	return s.say_or(situation, ctx, rng, RoomRules.fallback_line(situation), {"stanza": (about["room"] as RoomInfo).title()})


## Le righe del giocatore finché non ha risposto.
static func options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	for move: int in [Move.SORRY, Move.EXCUSE, Move.SEEK, Move.STAY, Move.DEFY, Move.IGNORE]:
		if move == Move.SEEK and s.trespass["hard"]:
			continue
		if move == Move.STAY and not may_ask_to_stay(s.mind, s.trespass):
			continue
		var o := DialogueOption.make(DialogueOption.Kind.TRESPASS, excuse_label(s.mind, s.trespass) if move == Move.EXCUSE else String(LABELS[move]))
		o.move = move
		out.append(o)
	return out


## Ha senso chiedergli di restare? Nel cortile e nelle stanze degli ospiti sì; in quelle
## private solo se si fida abbastanza (RoomRules.PRIVATE_GUEST_TRUST). A un bambino no:
## non decide lui.
static func may_ask_to_stay(mind: NpcMind, about: Dictionary) -> bool:
	if Childhood.is_child(mind):
		return false
	if about["where"] == YARD:
		return true
	var room: RoomInfo = about["room"]
	return room.access == RoomInfo.Access.GUESTS or mind.trust_for(AgentState.PLAYER_ID) >= RoomRules.PRIVATE_GUEST_TRUST


static func excuse_label(mind: NpcMind, about: Dictionary) -> String:
	var lines: Array = EXCUSES_YARD
	if about["where"] == ROOM:
		var kind: StringName = (about["room"] as RoomInfo).kind
		lines = EXCUSES.get(LIKE.get(kind, kind), EXCUSES_ANYWHERE)
	return lines[1 if _told_one(mind) else 0]


## Quanto crede a una scusa (0..1): come sulle scale (ThresholdTalk), ma in una stanza
## privata o di notte è più difficile, e la seconda volta quasi mai.
static func excuse_chance(mind: NpcMind, about: Dictionary) -> float:
	var chance := ThresholdTalk.excuse_chance(mind)
	if _told_one(mind):
		chance -= ThresholdTalk.EXCUSE_AGAIN
	if about["hard"]:
		chance -= 0.15
	return clampf(chance, 0.0, 1.0)


static func _told_one(mind: NpcMind) -> bool:
	var rel: Relationship = mind.relationships.get(AgentState.PLAYER_ID)
	return rel != null and rel.has_tag(EXCUSE_TAG)


## Il giocatore tira dritto senza rispondere (la riga apposta o Esc). Restituisce la
## situazione della battuta che gli grida dietro.
static func ignore(s: DialogueSession, ctx: WorldContext) -> StringName:
	var rel := s.mind.relationship_with(AgentState.PLAYER_ID)
	rel.adjust(ThresholdTalk.IGNORE_AFFECTION, ThresholdTalk.IGNORE_TRUST)
	rel.add_suspicion(ThresholdTalk.IGNORE_SUSPICION)
	_close(s, &"fuoriposto_ignorata", GRACE_IGNORE, ctx)
	return &"fuoriposto_ignorata"


## Il giocatore risponde. Restituisce la battuta dell'abitante.
static func answer(s: DialogueSession, o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var who := AgentState.PLAYER_ID
	var situation := &"fuoriposto_scusa"
	var grace := GRACE_SORRY
	match o.move as Move:
		Move.EXCUSE:
			var rel := mind.relationship_with(who)
			# la riga mostra la percentuale: l'esito è quello (Persuasion, inganno)
			if Persuasion.passes(excuse_chance(mind, s.trespass), mind.npc_id, Persuasion.Kind.DECEIVE, ctx):
				situation = &"fuoriposto_creduta"
				grace = GRACE_BELIEVED
			else:
				rel.add_suspicion(ThresholdTalk.EXCUSE_CAUGHT_SUSPICION)
				rel.adjust(0.0, ThresholdTalk.EXCUSE_CAUGHT_TRUST)
				situation = &"fuoriposto_smascherata"
				grace = GRACE_CAUGHT
			rel.add_tag(EXCUSE_TAG)
		Move.SEEK:
			situation = &"fuoriposto_cercavi_me"
			grace = GRACE_BELIEVED
		Move.STAY:
			if Persuasion.grants(Persuasion.enter_chance(mind, ctx.hour), mind.npc_id, ctx):
				situation = &"fuoriposto_resta"
				if s.trespass["where"] == ROOM:
					VisitRules.invite(mind, who, ctx.total_hours())
			else:
				situation = &"fuoriposto_no"
				grace = GRACE_CAUGHT
		Move.DEFY:
			var rel := mind.relationship_with(who)
			rel.adjust(ThresholdTalk.DEFY_AFFECTION, ThresholdTalk.DEFY_TRUST)
			var level := mind.hostility_toward(who)
			Hostility.raise(rel, Hostility.Level.SUSPICIOUS if level == Hostility.Level.NONE else Hostility.Level.WARNING)
			VisitRules.refuse(mind, who)
			situation = &"fuoriposto_sfida"
			grace = GRACE_DEFY
		Move.IGNORE:
			situation = ignore(s, ctx)
			return s.say_or(situation, ctx, rng, LINES[situation])
	_close(s, situation, grace, ctx)
	# chi cercava proprio lui può parlargli; negli altri casi il discorso è finito
	s.over = situation != &"fuoriposto_cercavi_me"
	return s.say_or(situation, ctx, rng, LINES[situation])


## Chiude la domanda e rimette il conto di chi l'ha fatta, e degli altri di casa che
## l'hanno visto: nessuno ricomincia da capo a chiedergli la stessa cosa.
static func _close(s: DialogueSession, situation: StringName, grace: float, ctx: WorldContext) -> void:
	var about := s.trespass
	s.trespass = {}
	s.over = true
	settle(s.mind, about, situation, grace, ctx.hour)
	var home := Household.of(s.mind.npc_id, ctx.households)
	if home == null:
		return
	for id: StringName in home.members:
		var other: NpcMind = ctx.minds.get(id)
		if other != null and other != s.mind and other.awareness.has(AgentState.PLAYER_ID):
			settle(other, about, situation, grace, ctx.hour)


## Quanto gli resta da adesso. In una stanza: `grace` ore prima dell'intrusione, senza
## altre parole. Nel cortile: il conto di YardRules riparte più o meno avanti.
static func settle(mind: NpcMind, about: Dictionary, situation: StringName, grace: float, hour: float) -> void:
	var who := AgentState.PLAYER_ID
	var aw := mind.awareness_of(who)
	if about["where"] == YARD:
		aw.loiter_stage = YardRules.Stage.ASKED
		aw.loiter_hours = YARD_FROM[situation]
		return
	var room: RoomInfo = about["room"]
	var v: RoomRules.Verdict = about["verdict"]
	# la rispostaccia può averne fatto un nemico: da lì in poi per lui è un intruso
	if Hostility.rank(mind.hostility_toward(who)) >= Hostility.rank(Hostility.Level.WARNING):
		v = RoomRules.Verdict.INTRUDER
	var at := RoomRules.thresholds(v, room, hour, RoomRules.patience(mind, who))
	aw.room_watch.stage = RoomRules.Stage.ORDERED
	aw.room_watch.hours = at[3] - grace
