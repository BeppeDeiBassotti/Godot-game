class_name AlarmTalk
extends RefCounted
## "Sei stato tu?" (scheda 26, G2; aiutante di DialogueSession come ExplainTalk): chi è
## venuto a vedere dopo uno sparo e ha trovato il giocatore sul posto, senza prove, gli
## chiede conto prima di ogni altro discorso. Due toni: teso (ha un'arma in mano) e calmo.
## Il giocatore può negare (se è stato lui è una bugia: percentuale di Persuasion),
## confessare, minacciare perché stia zitto, o rifiutarsi di rispondere. L'esito cambia
## la nota dell'abitante (AlarmNote): scagionato, sospettato, colpevole, zittito; poi lui
## decide di nuovo la sua parte e lo grida agli altri (AlarmBook).

enum Move { DENY, CONFESS, THREATEN, REFUSE }

const LABELS := {
	Move.DENY: "Non sono stato io. L'ho sentito anch'io.",
	Move.CONFESS: "Sono stato io.",
	Move.THREATEN: "Sono stato io. E tu non hai visto niente, chiaro?",
	Move.REFUSE: "Non sono affari tuoi.",
}
## Le righe per chi ferma il messaggero (stoppable): minacciarlo o lasciarlo andare.
const STOP_LABELS := {
	Move.THREATEN: "Tu non vai da nessuna parte. E non hai visto niente, chiaro?",
	Move.REFUSE: "Vai, vai pure.",
}
## Quanto è credibile chi nega: da qui si parte, e questo pesa ogni cosa.
const DENY_BASE := 0.55
const TENSE_PENALTY := 0.3       ## ha un'arma in mano
const VICTIM_PENALTY := 0.1      ## c'è uno a terra
const AUTHORITY_PENALTY := 0.15  ## l'appuntato non si beve tutto
const RECORD_PENALTY := 0.2      ## di lui sa già furti o peggio
## Quanto sospetto resta a chi non gli ha creduto senza poterlo accusare.
const SUSPICION := 25.0
## Peso del ricordo "ha confessato / l'ho capito parlandoci".
const WEIGHT := Gunfire.WEIGHT_VILLAGE

const LINES := {
	&"allarme_creduto": "[[Va bene. Ma <<stia attento|stai attento>>: in giro c'è uno che spara.|Mh. <<Le|Ti>> credo. <<Tenga|Tieni>> gli occhi aperti.|Sarà come <<dice|dici>>. Io vado a cercare.]]",
	&"allarme_non_creduto_teso": "[[Non me la <<conta|conti>> giusta. <<È stato lei|Sei stato tu>>!|Con quell'arma in mano? <<È stato lei|Sei stato tu>>!]]",
	&"allarme_non_creduto": "[[Sarà. Ma non mi <<convince|convinci>>.|Mh. Vedremo cosa dice l'appuntato.]]",
	&"allarme_confessa": "[[<<Lei|Tu>>...! Madonna santa!|<<È stato lei|Sei stato tu>>... Aiuto! Aiuto!]]",
	&"allarme_zittito": "[[Io... io non ho visto niente. Niente!|Va bene, va bene! Non dico niente a nessuno!]]",
	&"allarme_minaccia_fallita": "[[A me non <<fa|fai>> paura. Lo saprà tutto il paese!|<<Minaccia|Minacci>> pure? Adesso <<la|ti>> sistemo io!]]",
}


## L'emergenza per cui `mind` ha una domanda aperta per il giocatore, o null.
static func pending(mind: NpcMind, ctx: WorldContext) -> Alarm:
	if ctx.alarms == null:
		return null
	var alarm := ctx.alarms.alarm_for(mind.npc_id)
	if alarm == null:
		return null
	var note := alarm.note_of(mind.npc_id)
	if note.asked != AgentState.PLAYER_ID or note.answered or note.knows_who():
		return null
	return alarm


## Il messaggero: `mind` sta correndo dall'autorità sapendo che è stato il giocatore, e
## il giocatore non l'ha ancora fermato. L'emergenza, o null. Fermarlo apre il dialogo
## anche se di solito non gli parlerebbe più (Npc.interact): può minacciarlo perché stia
## zitto (Persuasion, intimidire) o lasciarlo andare.
static func stoppable(mind: NpcMind, ctx: WorldContext) -> Alarm:
	if ctx.alarms == null:
		return null
	var alarm := ctx.alarms.alarm_for(mind.npc_id)
	if alarm == null:
		return null
	var note := alarm.note_of(mind.npc_id)
	if note.role != AlarmRules.Role.WARN or note.culprit != AgentState.PLAYER_ID or note.stopped or note.silenced:
		return null
	return alarm


## Gli chiede conto, o "" se non ha niente da chiedere. Da qui `s.alarm_ask` è aperta.
static func opening(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var alarm := pending(s.mind, ctx)
	if alarm == null:
		var errand := stoppable(s.mind, ctx)
		if errand == null:
			return ""
		ctx.alarms.stopped(errand, s.mind.npc_id)
		s.alarm_ask = {"alarm": errand, "tense": is_tense(ctx), "stop": true}
		return s.say_or(&"allarme_affronto", ctx, rng, AlarmRules.LINES[&"allarme_affronto"], _values(s))
	var tense := is_tense(ctx)
	s.alarm_ask = {"alarm": alarm, "tense": tense}
	var situation := &"allarme_chiede_teso" if tense else &"allarme_chiede_calmo"
	return s.say_or(situation, ctx, rng, AlarmRules.LINES[situation], _values(s))


## Il giocatore ha un'arma vera in mano (da fuoco o lama)?
static func is_tense(ctx: WorldContext) -> bool:
	var held := ArmedRules.carried(ctx.player)
	return held != null and ArmedRules.threat_of(held.definition) >= ArmedRules.Threat.BLADE


static func options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	var stop := bool(s.alarm_ask.get("stop", false))
	for move: int in ([Move.THREATEN, Move.REFUSE] if stop else [Move.DENY, Move.CONFESS, Move.THREATEN, Move.REFUSE]):
		var o := DialogueOption.make(DialogueOption.Kind.ALARM, String((STOP_LABELS if stop else LABELS)[move]))
		o.move = move
		out.append(o)
	return out


## Quanto gli crede se nega (0..1): la fiducia che ha in lui, il suo carattere, e contro:
## l'arma in mano, uno a terra, quello che sa già di lui, il mestiere.
static func deny_chance(s: DialogueSession) -> float:
	var mind := s.mind
	var alarm: Alarm = s.alarm_ask["alarm"]
	var note := alarm.note_of(mind.npc_id)
	var c := DENY_BASE + mind.trust_for(AgentState.PLAYER_ID) / 150.0
	if mind.personality != null:
		c += (mind.personality.trust - 50.0) / 200.0
	if bool(s.alarm_ask.get("tense", false)):
		c -= TENSE_PENALTY
	if note != null and note.victim != &"":
		c -= VICTIM_PENALTY
	if Terror.on_duty(mind):
		c -= AUTHORITY_PENALTY
	if Offense.grade(mind, AgentState.PLAYER_ID) >= Offense.Grade.THEFT:
		c -= RECORD_PENALTY
	return clampf(c, 0.0, 1.0)


## I motivi a parole, per la riga sotto la finestra.
static func deny_factors(s: DialogueSession) -> PackedStringArray:
	var out: PackedStringArray = []
	var alarm: Alarm = s.alarm_ask["alarm"]
	var note := alarm.note_of(s.mind.npc_id)
	if bool(s.alarm_ask.get("tense", false)):
		out.append("Hai un'arma in mano")
	if note != null and note.victim != &"":
		out.append("C'è uno a terra")
	if Terror.on_duty(s.mind):
		out.append("È il suo mestiere")
	var trust := s.mind.trust_for(AgentState.PLAYER_ID)
	if trust >= Persuasion.TRUSTS:
		out.append("Si fida di te")
	elif trust <= Persuasion.DISTRUSTS:
		out.append("Non si fida di te")
	return out


## Il giocatore sceglie una riga.
static func answer(s: DialogueSession, o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var alarm: Alarm = s.alarm_ask["alarm"]
	var tense := bool(s.alarm_ask.get("tense", false))
	var note := alarm.note_of(s.mind.npc_id)
	var guilty := alarm.culprit == AgentState.PLAYER_ID
	var now := ctx.total_hours()
	var situation := &""
	var outcome := ""
	if bool(s.alarm_ask.get("stop", false)):
		return _stop_answer(s, o, alarm, note, ctx, rng)
	match o.move:
		Move.DENY:
			var believed := Persuasion.passes(deny_chance(s), s.mind.npc_id, Persuasion.Kind.DECEIVE if guilty else Persuasion.Kind.CONVINCE, ctx)
			if believed:
				note.cleared = AgentState.PLAYER_ID
				situation = &"allarme_creduto"
				outcome = "gli crede"
			elif tense:
				_accuse(s, alarm, note)
				situation = &"allarme_non_creduto_teso"
				outcome = "non gli crede: è stato lui"
			else:
				s.mind.relationship_with(AgentState.PLAYER_ID).add_suspicion(SUSPICION)
				situation = &"allarme_non_creduto"
				outcome = "non gli crede, ma non può accusarlo"
		Move.CONFESS:
			_accuse(s, alarm, note)
			situation = &"allarme_confessa"
			outcome = "ha confessato"
		Move.THREATEN:
			_accuse(s, alarm, note)
			if Persuasion.passes(Persuasion.threat_chance(s, ctx), s.mind.npc_id, Persuasion.Kind.INTIMIDATE, ctx):
				note.silenced = true
				situation = &"allarme_zittito"
				outcome = "minacciato: sta zitto"
			else:
				situation = &"allarme_minaccia_fallita"
				outcome = "minacciato: non ha paura"
		_:
			if tense:
				_accuse(s, alarm, note)
				situation = &"allarme_non_creduto_teso"
				outcome = "non risponde: è stato lui"
			else:
				s.mind.relationship_with(AgentState.PLAYER_ID).add_suspicion(SUSPICION)
				situation = &"allarme_non_creduto"
				outcome = "non risponde"
	var line := s.say_or(situation, ctx, rng, LINES[situation], _values(s))
	ctx.alarms.answered(alarm, s.mind.npc_id, LABELS[o.move], outcome, now, rng)
	s.alarm_ask = {}
	s.over = true
	return line


## Il messaggero fermato: la minaccia riuscita lo manda a casa zitto (e qualcun altro, se
## c'è chi sa, ci ripenserà); fallita, o lasciato andare, riprende la corsa.
static func _stop_answer(s: DialogueSession, o: DialogueOption, alarm: Alarm, note: AlarmNote, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var line := ""
	var outcome := "lo lascia andare"
	if o.move == Move.THREATEN:
		if Persuasion.passes(Persuasion.threat_chance(s, ctx), s.mind.npc_id, Persuasion.Kind.INTIMIDATE, ctx):
			note.silenced = true
			outcome = "minacciato: torna a casa e sta zitto"
			line = s.say_or(&"allarme_zittito", ctx, rng, LINES[&"allarme_zittito"], _values(s))
		else:
			outcome = "minacciato: non ha paura, riprende la corsa"
			line = s.say_or(&"allarme_minaccia_fallita", ctx, rng, LINES[&"allarme_minaccia_fallita"], _values(s))
	else:
		var chief: NpcMind = ctx.minds.get(LawRules.authority(ctx.minds))
		var values := _values(s)
		values["autorita"] = chief.first_name() if chief != null else "l'appuntato"
		line = s.say_or(&"allarme_avverto", ctx, rng, AlarmRules.LINES[&"allarme_avverto"], values)
	ctx.alarms.answered(alarm, s.mind.npc_id, STOP_LABELS[o.move], outcome, ctx.total_hours(), rng)
	s.alarm_ask = {}
	s.over = true
	return line


## Adesso per lui è stato il giocatore: lo ricorda (dedotto, o confessato) e la nota lo sa.
static func _accuse(s: DialogueSession, alarm: Alarm, note: AlarmNote) -> void:
	note.culprit = AgentState.PLAYER_ID
	if note.threat == AlarmNote.UNKNOWN_THREAT:
		note.threat = alarm.threat
	var verb := Gunfire.VERB_VILLAGE if alarm.kind == Alarm.KIND_SHOT or alarm.threat == ArmedRules.Threat.GUN else &"hit"
	var m := Memory.new()
	m.subject = AgentState.PLAYER_ID
	m.verb = verb
	m.object = alarm.victim
	m.place = alarm.place
	m.emotional_weight = WEIGHT
	m.origin = s.mind.npc_id
	m.source = Memory.Source.DEDUCED
	s.soured = true
	s.pending_facts.append(m)


static func _values(s: DialogueSession) -> Dictionary:
	return {"colpevole": MemoryText.name_of(AgentState.PLAYER_ID, s.names), Challenge.LISTENER: Challenge.LISTENER_PLAYER}
