class_name Persuasion
extends RefCounted
## La percentuale di riuscita quando il giocatore prova a ingannare, intimidire o
## convincere (logica pura). Una funzione sola calcola il numero che si vede a destra
## della riga e decide l'esito: il numero mostrato è il numero usato.
##
## Niente dadi: ogni abitante ha, per ogni giorno e per ogni tipo di prova, una SOGLIA
## (quanto è difficile smuoverlo oggi). Il tentativo riesce se la probabilità la supera.
## Riprovare o ricaricare non cambia l'esito: bisogna cambiare i fatti (più stima, una
## prova in mano, mettere via l'arma, tornare domani).
##
## Le formule restano dove sono (Challenge.credibility, PressTalk.calm_chance, …): qui
## si portano tutte su 0..1 e si spiegano a parole (i fattori sotto la finestra).
## Il numero è la stima del giocatore: non conta quello che lui non può sapere (l'altro
## l'ha visto rubare, ha già sentito un'altra versione). In quei casi il tentativo
## fallisce lo stesso, e l'abitante dice perché.
## Vedi docs/schede/18_segreti_e_leve.md, sezione 6.

enum Kind { DECEIVE, INTIMIDATE, CONVINCE }

## Come si chiama la prova, sotto la finestra.
const NAMES := {Kind.DECEIVE: "Ingannare", Kind.INTIMIDATE: "Intimidire", Kind.CONVINCE: "Convincere"}
## Niente è mai sicuro e niente è mai impossibile.
const MIN_CHANCE := 0.05
const MAX_CHANCE := 0.95
## Il numero a schermo va di cinque in cinque.
const STEP := 5
## Fasce di colore: sotto LOW difficile, da HIGH in su facile.
const LOW := 35
const HIGH := 65
## Al massimo tre motivi sotto la finestra.
const MAX_FACTORS := 3
## Minaccia: con questo fegato (Assault.courage) si spaventa una volta su due, e quanto
## fegato ci vuole in più o in meno per arrivare ai due estremi.
const THREAT_EVEN := Assault.FLEE_BELOW
const THREAT_SPAN := 30.0
## Soglie per i motivi detti a parole.
const LIKES := 25.0
const DISLIKES := -15.0
const TRUSTS := 25.0
const DISTRUSTS := -15.0
const SUSPECTS := 20.0


## La soglia di oggi (0..1) di `npc_id` per le prove di tipo `kind`. Dipende solo dalla
## partita (`salt`: il seme del mondo, che si salva), da chi è, dal tipo e dal giorno.
static func threshold(salt: int, npc_id: StringName, kind: Kind, day: int) -> float:
	var h := hash("%d|%s|%s|%d" % [salt, npc_id, Kind.keys()[kind], day])
	# il resto della divisione mescola male i numeri vicini: si rimescola prima
	return float(absi(hash(h * 2654435761)) % 1000) / 1000.0


## La soglia di oggi letta dal mondo.
static func threshold_now(npc_id: StringName, kind: Kind, ctx: WorldContext) -> float:
	return threshold(ctx.rng.seed if ctx.rng != null else 0, npc_id, kind, ctx.day)


## La probabilità (0..1) che si usa davvero: mai sotto MIN_CHANCE, mai sopra MAX_CHANCE.
static func real(chance: float) -> float:
	return clampf(chance, MIN_CHANCE, MAX_CHANCE)


## Il tentativo con probabilità `chance` riesce, oggi, con questo abitante?
static func passes(chance: float, npc_id: StringName, kind: Kind, ctx: WorldContext) -> bool:
	return real(chance) > threshold_now(npc_id, kind, ctx)


## Il numero a schermo (5..95, di cinque in cinque).
static func shown(chance: float) -> int:
	return clampi(int(roundf(real(chance) * 100.0 / STEP)) * STEP, int(MIN_CHANCE * 100.0), int(MAX_CHANCE * 100.0))


## Il numero per le richieste che possono essere un sì o un no sicuro (grants()):
## 0 e 100 quando lo sono davvero, così il numero a schermo è quello usato.
static func shown_sure(chance: float) -> int:
	if chance <= 0.0:
		return 0
	return 100 if chance >= 1.0 else shown(chance)


## -1 difficile, 0 incerto, 1 facile: la fascia di colore del numero.
static func band(percent: int) -> int:
	if percent < LOW:
		return -1
	return 1 if percent >= HIGH else 0


# --- Chiedere: scuse, "posso entrare?", favori (decisione dell'utente, 05/12) ---------
## Qui la regola di fondo è una soglia (abbastanza fiducia, abbastanza intesa): attorno
## alla soglia c'è una fascia in cui dipende dalla giornata, fuori è un sì o un no sicuro.

## Mezza larghezza della fascia incerta, in punti di fiducia / intesa.
const ENTER_SPAN := 20.0
const FAVOUR_SPAN := 12.0
## Quanto il carattere di chi perdona sposta le scuse.
const FORGIVING := 0.3


## Chiede una cosa con probabilità `chance` (anche fuori da 0..1): sopra 1 è un sì
## sicuro, sotto 0 un no sicuro, in mezzo decide la soglia del giorno.
static func grants(chance: float, npc_id: StringName, ctx: WorldContext) -> bool:
	if chance >= 1.0:
		return true
	return chance > 0.0 and passes(chance, npc_id, Kind.CONVINCE, ctx)


## "Posso entrare?": dal punteggio di VisitRules.entry_score (fiducia, stima, carattere,
## ora, fama di ladro, intrusioni). Chi ce l'ha con lui non apre.
static func enter_chance(mind: NpcMind, hour: float) -> float:
	var level := mind.hostility_toward(AgentState.PLAYER_ID)
	if level in [Hostility.Level.WARNING, Hostility.Level.HOSTILE, Hostility.Level.FLEEING, Hostility.Level.ATTACKING]:
		return 0.0
	return 0.5 + (VisitRules.entry_score(mind, AgentState.PLAYER_ID, hour) - VisitRules.LET_IN_AT) / (2.0 * ENTER_SPAN)


## Un favore: l'intesa contro quella che il favore chiede (meno per chi è servizievole).
static func favour_chance(s: DialogueSession, def: GoalDefinition) -> float:
	var needed := def.min_rapport - CharacterTraits.favour_ease(s.mind.personality)
	if s.rapport() < needed and GrudgeTalk.grudge(s.mind) != null:
		return 0.0  # con un rancore aperto prima ci si scusa: è un no sicuro, e dice perché
	return 0.5 + (s.rapport() - needed) / (2.0 * FAVOUR_SPAN)


## Le scuse per il torto `wrong`: più era pesante meno le accetta, e conta quanto
## perdona di suo. Che le accetti o no, il torto pesa comunque meno (MindMemory).
static func apology_chance(mind: NpcMind, wrong: Memory) -> float:
	if wrong == null or absf(wrong.emotional_weight) >= MindMemory.GRAVE:
		return 0.0  # un torto grave non si cancella con due parole
	return 1.2 - 0.8 * absf(wrong.emotional_weight) / MindMemory.GRAVE + (MindMemory.forgiveness(mind.personality) - 1.0) * FORGIVING


# --- Le prove --------------------------------------------------------------------

## Minacciare: quanto è probabile che si spaventi (0..1), dal suo fegato.
static func threat_chance(s: DialogueSession, ctx: WorldContext) -> float:
	return clampf(0.5 + (THREAT_EVEN - threat_courage(s, ctx)) / (2.0 * THREAT_SPAN), 0.0, 1.0)


## Il fegato di chi si sente minacciare: carattere, stima, salute, e l'arma che vede.
static func threat_courage(s: DialogueSession, ctx: WorldContext) -> float:
	var mind := s.mind
	var seen := ArmedRules.sight(ctx.player, false, ctx.hour) if ctx.player != null else {}
	var drawn := bool(seen.get("drawn", false)) and int(seen.get("threat", ArmedRules.Threat.NONE)) >= ArmedRules.Threat.BLADE
	var gun := drawn and int(seen.get("threat", ArmedRules.Threat.NONE)) == ArmedRules.Threat.GUN
	var courage := Assault.courage(mind.personality, mind.regard_for(AgentState.PLAYER_ID), mind.agent.condition.health, gun)
	if drawn and not gun:
		courage -= PressTalk.ARMED_FEAR
	return courage - CharacterTraits.threat_weakness(mind.personality)


## Dire una cosa non vera su un oggetto d'altri (Challenge): quanto sembra credibile al
## giocatore. Non conta se l'altro l'ha visto rubare: quello il giocatore non lo sa.
static func lie_chance(asker: NpcMind, item: ItemInstance, move: Challenge.Move) -> float:
	return Challenge.credibility(asker, AgentState.PLAYER_ID, item, move, &"", false)


## Negare una cosa che gli hanno raccontato: la parola del giocatore contro quella di
## chi gliel'ha detta.
static func deny_chance(mind: NpcMind, m: Memory) -> float:
	var edge := mind.trust_for(AgentState.PLAYER_ID) / 150.0 - mind.trust_for(m.heard_from) / 200.0
	return clampf(0.5 + edge * 2.5, 0.0, 1.0)


# --- Sulla riga --------------------------------------------------------------------

## Scrive su ogni riga di `options` che è una prova la percentuale (DialogueOption.chance),
## il tipo e i motivi. La chiama la finestra dopo DialogueSession.options().
static func annotate(options: Array[DialogueOption], s: DialogueSession, ctx: WorldContext) -> void:
	for o in options:
		match o.kind:
			DialogueOption.Kind.ASK_ENTER:
				_mark(o, Kind.CONVINCE, enter_chance(s.mind, ctx.hour), _enter_factors(s.mind, ctx.hour), true)
			DialogueOption.Kind.THRESHOLD:
				if o.move == ThresholdTalk.Move.ASK:
					_mark(o, Kind.CONVINCE, enter_chance(s.mind, ctx.hour), _enter_factors(s.mind, ctx.hour), true)
				elif o.move == ThresholdTalk.Move.EXCUSE:
					_mark(o, Kind.DECEIVE, ThresholdTalk.excuse_chance(s.mind), _people_factors(s.mind))
			DialogueOption.Kind.TRESPASS:
				if o.move == TrespassTalk.Move.STAY:
					_mark(o, Kind.CONVINCE, enter_chance(s.mind, ctx.hour), _enter_factors(s.mind, ctx.hour), true)
				elif o.move == TrespassTalk.Move.EXCUSE:
					_mark(o, Kind.DECEIVE, TrespassTalk.excuse_chance(s.mind, s.trespass), _people_factors(s.mind))
			DialogueOption.Kind.ASK_FAVOUR:
				if o.favour != null:
					_mark(o, Kind.CONVINCE, favour_chance(s, o.favour), _favour_factors(s), true)
			DialogueOption.Kind.APOLOGIZE:
				var wrong := MindMemory.owed_apology(s.mind, AgentState.PLAYER_ID)
				if wrong != null:
					_mark(o, Kind.CONVINCE, apology_chance(s.mind, wrong), _apology_factors(s.mind, wrong), true)
			DialogueOption.Kind.OFFER:
				# solo per chi aveva smesso: quanto cede oggi (Relapse)
				if o.item != null and Relapse.guards(s.mind, o.item.item_id):
					_mark(o, Kind.CONVINCE, Relapse.yield_chance(s.mind, AgentState.PLAYER_ID, ctx.weekday()),
						Relapse.yield_factors(s.mind, AgentState.PLAYER_ID, ctx.weekday()), true)
			DialogueOption.Kind.RELAPSE:
				if o.act != RelapseTalk.TELL_SPOUSE:
					_mark(o, Kind.CONVINCE, RelapseTalk.stop_chance(s, o), RelapseTalk.stop_factors(s, o))
			DialogueOption.Kind.PRESS:
				if o.act == PhraseActs.THREAT or o.act == PhraseActs.DEATH_THREAT:
					_mark(o, Kind.INTIMIDATE, threat_chance(s, ctx), _threat_factors(s, ctx))
				elif o.act == PhraseActs.CALM:
					_mark(o, Kind.CONVINCE, PressTalk.calm_chance(s, ctx), _calm_factors(s, ctx))
			DialogueOption.Kind.SECRET_LEVER:
				if o.secret != null and o.act == SecretTalk.CONFRONT:
					_mark(o, Kind.CONVINCE, SecretTalk.confront_chance(s, o.secret), SecretTalk.factors(s, o.secret, o.act), SecretAftermath.denies_forever(s.secret_book, o.secret))
				elif o.secret != null and o.act == SecretTalk.BLACKMAIL:
					_mark(o, Kind.INTIMIDATE, SecretTalk.blackmail_chance(s, o.secret, ctx), SecretTalk.factors(s, o.secret, o.act))
				elif o.secret != null and o.act == SecretTalk.DENOUNCE:
					_mark(o, Kind.CONVINCE, SecretTalk.denounce_chance(s, o.secret), SecretTalk.factors(s, o.secret, o.act), SecretTalk.level(s, o.secret) >= SecretRules.Level.PROOF)
			DialogueOption.Kind.LAW:
				# alibi e testimone non hanno percentuale: decidono i fatti (Defense)
				if o.move == LawTalk.Move.SEARCH:
					_mark(o, Kind.CONVINCE, LawTalk.search_chance(s), LawTalk.explain_factors(s))
				elif o.move == LawTalk.Move.BLAME and o.person != &"":
					_mark(o, Kind.DECEIVE, LawTalk.blame_chance(s, o, ctx), LawTalk.explain_factors(s))
				elif o.move == LawTalk.Move.SELF_DEFENSE and Defense.attacked_first(ctx.minds, s.law_ask) == null:
					# con un testimone regge da sé (niente percentuale); senza, è carisma
					_mark(o, Kind.DECEIVE, Defense.self_defense_chance(s.mind, s.law_ask), LawTalk.explain_factors(s))
				elif o.move == LawTalk.Move.BRIBE:
					_mark(o, Kind.CONVINCE, Defense.bribe_chance(s.mind, s.law_ask), LawTalk.explain_factors(s))
				elif o.move == LawTalk.Move.THREATEN:
					_mark(o, Kind.INTIMIDATE, LawTalk.threat_chance(s, ctx), _threat_factors(s, ctx))
			DialogueOption.Kind.ALARM when bool(s.alarm_ask.get("why", false)):
				if o.move == AlarmTalk.Move.ACCIDENT:
					_mark(o, Kind.CONVINCE, AlarmTalk.accident_chance(s), AlarmTalk.deny_factors(s))
				elif o.move == AlarmTalk.Move.PAY:
					_mark(o, Kind.CONVINCE, AlarmTalk.pay_chance(s), AlarmTalk.deny_factors(s))
				elif o.move == AlarmTalk.Move.THREATEN:
					_mark(o, Kind.INTIMIDATE, threat_chance(s, ctx), _threat_factors(s, ctx))
			DialogueOption.Kind.ALARM:
				if o.move == AlarmTalk.Move.DENY:
					var alarm: Alarm = s.alarm_ask.get("alarm")
					var lie := alarm != null and alarm.culprit == AgentState.PLAYER_ID
					_mark(o, Kind.DECEIVE if lie else Kind.CONVINCE, AlarmTalk.deny_chance(s), AlarmTalk.deny_factors(s))
				elif o.move == AlarmTalk.Move.THREATEN:
					_mark(o, Kind.INTIMIDATE, threat_chance(s, ctx), _threat_factors(s, ctx))
			DialogueOption.Kind.CHALLENGE:
				var item: ItemInstance = s.challenge.get("item")
				if item != null and Challenge.CREDIBLE.has(o.move):
					_mark(o, Kind.DECEIVE, lie_chance(s.mind, item, o.move as Challenge.Move), _people_factors(s.mind))
			DialogueOption.Kind.TELL, DialogueOption.Kind.INVENT:
				if o.kind == DialogueOption.Kind.TELL and (o.memory == null or o.memory.subject == s.mind.npc_id):
					continue  # una cosa su di lui: non è questione di crederci
				var invented := o.kind == DialogueOption.Kind.INVENT or (o.memory.origin == AgentState.PLAYER_ID and not o.memory.is_true)
				_mark(o, Kind.DECEIVE if invented else Kind.CONVINCE, s.rumor_belief(), _people_factors(s.mind))
			DialogueOption.Kind.EXPLAIN:
				var m: Memory = s.explain.get("memory")
				if m != null and o.move == ExplainTalk.Move.DENY:
					var heard := m.source == Memory.Source.HEARD
					var why := _people_factors(s.mind)
					if not heard:
						why.insert(0, "L'ha visto con i suoi occhi")
					_mark(o, Kind.DECEIVE if m.is_true else Kind.CONVINCE, deny_chance(s.mind, m) if heard else 0.0, why)


## La riga sotto la finestra per la riga `o`: "Intimidire: 60% · Ha paura · Hai un'arma".
static func hint(o: DialogueOption) -> String:
	if o.chance < 0:
		return ""
	var parts := PackedStringArray(["%s: %d%%" % [NAMES[o.chance_kind as Kind], o.chance]])
	parts.append_array(o.chance_why)
	return " · ".join(parts)


## Una riga per F3: le soglie di oggi di `mind` ("oggi: inganno 34, minaccia 71, …").
static func debug_line(mind: NpcMind, ctx: WorldContext) -> String:
	return "Soglie di oggi: ingannarlo %d, intimidirlo %d, convincerlo %d" % [
		int(threshold_now(mind.npc_id, Kind.DECEIVE, ctx) * 100.0),
		int(threshold_now(mind.npc_id, Kind.INTIMIDATE, ctx) * 100.0),
		int(threshold_now(mind.npc_id, Kind.CONVINCE, ctx) * 100.0)]


static func _mark(o: DialogueOption, kind: Kind, chance: float, why: PackedStringArray, sure := false) -> void:
	o.chance = shown_sure(chance) if sure else shown(chance)
	o.chance_kind = kind
	o.chance_why = why.slice(0, MAX_FACTORS)


## Cosa pensa del giocatore, a parole: i motivi che valgono per ogni prova.
static func _people_factors(mind: NpcMind) -> PackedStringArray:
	var out := PackedStringArray()
	var who := AgentState.PLAYER_ID
	var rel: Relationship = mind.relationships.get(who)
	var trust := mind.trust_for(who)
	var regard := mind.regard_for(who)
	if trust >= TRUSTS:
		out.append("Si fida di te")
	elif trust <= DISTRUSTS:
		out.append("Non si fida di te")
	if rel != null and rel.suspicion >= SUSPECTS:
		out.append("Sospetta di te")
	if regard >= LIKES:
		out.append("Ti stima")
	elif regard <= DISLIKES:
		out.append("Non ti sopporta")
	if CharacterTraits.doubt(mind.personality) > 0.05:
		out.append("È diffidente di natura")
	elif mind.personality.trust >= 65.0:
		out.append("Crede facilmente")
	return out


static func _threat_factors(s: DialogueSession, ctx: WorldContext) -> PackedStringArray:
	var out := PackedStringArray()
	var mind := s.mind
	var seen := ArmedRules.sight(ctx.player, false, ctx.hour) if ctx.player != null else {}
	if bool(seen.get("drawn", false)) and int(seen.get("threat", ArmedRules.Threat.NONE)) >= ArmedRules.Threat.BLADE:
		out.append("Hai un'arma in mano")
	if mind.agent.condition.health < 60.0:
		out.append("È malconcio")
	if mind.personality.impulsivity >= 60.0:
		out.append("Ha il sangue caldo")
	elif mind.personality.impulsivity <= 35.0:
		out.append("Non è un attaccabrighe")
	if mind.regard_for(AgentState.PLAYER_ID) <= DISLIKES:
		out.append("Ce l'ha con te")
	if mind.personality.sociability >= 65.0:
		out.append("Preferisce chiamare gente")
	return out


static func _calm_factors(s: DialogueSession, ctx: WorldContext) -> PackedStringArray:
	var out := PackedStringArray()
	if ctx.player != null and bool(ArmedRules.sight(ctx.player, false, ctx.hour).get("drawn", false)):
		out.append("Hai un'arma in mano")
	var rapport := s.rapport()
	if rapport >= LIKES:
		out.append("Ti stima")
	elif rapport <= DISLIKES:
		out.append("Non ti sopporta")
	if s.mind.personality.sociability >= 60.0:
		out.append("È uno che parla volentieri")
	elif s.mind.personality.sociability <= 35.0:
		out.append("È un tipo chiuso")
	return out


static func _enter_factors(mind: NpcMind, hour: float) -> PackedStringArray:
	var why: PackedStringArray = []
	var rel: Relationship = mind.relationships.get(AgentState.PLAYER_ID)
	if mind.hostility_toward(AgentState.PLAYER_ID) != Hostility.Level.NONE:
		why.append("Ce l'ha con te")
	if rel != null and (rel.has_tag(&"thief") or rel.has_tag(&"suspected_thief")):
		why.append("Ti crede un ladro")
	if rel != null and rel.intrusions > 0:
		why.append("Sei già entrato senza permesso")
	if VisitRules.is_night(hour):
		why.append("È notte")
	why.append_array(_people_factors(mind))
	return why


static func _favour_factors(s: DialogueSession) -> PackedStringArray:
	var why: PackedStringArray = []
	if GrudgeTalk.grudge(s.mind) != null:
		why.append("Ce l'ha con te")
	why.append_array(_people_factors(s.mind))
	return why


static func _apology_factors(mind: NpcMind, wrong: Memory) -> PackedStringArray:
	var why: PackedStringArray = []
	if absf(wrong.emotional_weight) >= MindMemory.GRAVE:
		why.append("È stata una cosa grave")
	var forgiving := MindMemory.forgiveness(mind.personality)
	if forgiving >= 1.15:
		why.append("Perdona facilmente")
	elif forgiving <= 0.85:
		why.append("Non perdona facilmente")
	why.append_array(_people_factors(mind))
	return why
