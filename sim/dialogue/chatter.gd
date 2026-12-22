class_name Chatter
extends RefCounted
## Il copione di una chiacchierata tra due abitanti (logica pura): non inventa niente,
## mette in fila quello che si sono detti davvero. Il saluto viene dal legame (Bonds), poi
## quello che uno aveva in mente per l'altro (SocialIntentions.meet: un grazie, una
## sfuriata, una pace, un invito), le voci passate (RumorExchange.exchange) con la
## reazione di chi ascolta, e se non c'è altro due parole sul tempo o sull'impegno.
## Saluto e congedo si fanno una volta al giorno: chi si è già parlato oggi si dice solo le
## novità, e senza novità due parole ogni tanto (AGAIN_AFTER_HOURS) o niente.
## Le battute vanno a RumorBus.lines_spoken: si leggono sopra le teste, e una voce
## detta vicino al giocatore la impara anche lui (origliare).
## Ogni riga: {"who", "situation", "fallback", "values" (con Challenge.LISTENER), e
## "memory" se la battuta racconta una voce}. Vedi docs/schede/11_dialoghi.md, sezione 5.

## Battute al massimo in un copione.
const MAX_LINES := 6
## Stima da cui il saluto è da amici anche senza esserlo del tutto.
const WARM := 30.0
## Ore di gioco di silenzio prima che due che si sono già salutati oggi, senza niente di
## nuovo da dirsi, scambino di nuovo due parole.
const AGAIN_AFTER_HOURS := 3.0
## Affidabilità percepita da cui chi ascolta ci crede.
const BELIEVES := 0.45
## Situazioni di frasario (facoltative) con la battuta di ripiego. Tra abitanti ci si dà
## del tu. Segnaposto: {chi} = chi ascolta, {voce}, {motivo}, {ora}, {impegno}.
const LINES := {
	&"tra_segreto": "Senti, quella faccenda… {voce}. Bisogna stare più attenti.",
	&"tra_segreto_zitto": "Zitto. Non qui.",
	&"tra_saluto": "Oh, {chi}.",
	&"tra_saluto_amico": "{chi}! Che piacere.",
	&"tra_saluto_rancore": "{chi}.",
	&"tra_saluto_teso": "[[{chi}...|Ah, {chi}.|{chi}. Che brutta giornata.]]",
	&"tra_saluto_coppia": "Eccoti, {chi}. Ti aspettavo.",
	&"tra_saluto_cotta": "Ah... ciao, {chi}.",
	&"tra_voce": "Lo sai? Dicono che {voce}.",
	&"tra_voce_crede": "Ma va'? Questa non la sapevo.",
	&"tra_voce_dubbio": "Mah. Io non ci credo.",
	&"tra_grazie": "Volevo dirti grazie: {motivo}.",
	&"tra_grazie_risposta": "Figurati.",
	&"tra_sfuriata": "Te lo dico in faccia: {motivo}. E non mi è andata giù.",
	&"tra_sfuriata_risposta": "Ma senti questo...",
	&"tra_pace": "Senti, tra noi è andata storta. Mettiamoci una pietra sopra.",
	&"tra_pace_risposta": "Va bene. Pietra sopra.",
	&"tra_invito": "Stasera un bicchiere all'osteria? Offro io.",
	&"tra_corte": "Stasera... ti andrebbe un bicchiere all'osteria? Con me, dico.",
	&"tra_invito_si": "Volentieri. A stasera.",
	&"tra_invito_no": "Stasera no. Un'altra volta.",
	&"tra_impegno": "Scappo, che tra poco ho da fare: {impegno}.",
	&"tra_tempo_nebbia": "Che nebbia oggi. Non si vede il campanile.",
	&"tra_tempo_sereno": "Bella giornata, almeno quella.",
	&"tra_tempo_velato": "Cielo coperto. Cambia il tempo.",
	&"tra_sera": "Si è fatto buio presto, stasera.",
	&"tra_notte": "Ancora in piedi, a quest'ora?",
	&"tra_giu": "Lascia stare, oggi non è giornata.",
	&"tra_allarme": "[[Hai saputo? {quando} {cosa}.|Io non ci dormo: {quando} {cosa}.|{quando} {cosa}. Qui, da noi.]]",
	&"tra_allarme_risposta": "[[Io la porta la chiudo a chiave.|Non me ne parlare. Col buio non esco più.|E chi se lo scorda.|Speriamo che l'appuntato si dia una mossa.]]",
	&"tra_congedo": "Ci vediamo.",
	&"tra_due_parole": "Eh, {chi}. Si va avanti.",
	&"tra_nome_diverso": "{sentito}? Ma a me ha detto che si chiama {nome}!",
}
const SAID := {
	Intention.THANK: [&"tra_grazie", &"tra_grazie_risposta"],
	Intention.TELL_OFF: [&"tra_sfuriata", &"tra_sfuriata_risposta"],
	Intention.MAKE_PEACE: [&"tra_pace", &"tra_pace_risposta"],
	Intention.BE_WITH: [&"tra_invito", &""],
	Intention.COURT: [&"tra_corte", &""],
}


## Il copione della chiacchierata tra `a` (che ha attaccato discorso) e `b`.
## `said`: il registro di SocialIntentions.meet(); `told`: le voci passate, come le ha
## sentite chi ascolta (Memory con heard_from). `names`: id -> nome.
static func script(a: NpcMind, b: NpcMind, said: Array, told: Array[Memory], ctx: WorldContext, names: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	# chi è sotto un umore forte (spaventato, scosso, in lutto, arrabbiato per un fatto)
	# non fa il saluto allegro né parla del tempo (prova di gioco del 13/12/2026: dopo un
	# pugno si tornava a scherzare un secondo dopo)
	var now := ctx.total_hours()
	var tense := MoodRules.state(a, now) != &"" or MoodRules.state(b, now) != &""
	var greet := not spoke_today(a, b.npc_id, now)
	if greet:
		_add(out, a, b, &"tra_saluto_teso" if tense else _greeting(a, b.npc_id), names)
		_add(out, b, a, &"tra_saluto_teso" if tense else _greeting(b, a.npc_id), names)
	var opening := out.size()
	for row: Dictionary in said:
		var doer: NpcMind = a if row["who"] == a.npc_id else b
		var other: NpcMind = b if doer == a else a
		var pair: Array = SAID.get(row["kind"], [])
		if pair.is_empty():
			continue
		_add(out, doer, other, pair[0], names, {"motivo": _reason(doer, row)})
		var answer: StringName = pair[1]
		if row["answer"] == SocialIntentions.INVITE_ACCEPTED:
			answer = &"tra_invito_si"
		elif row["answer"] == SocialIntentions.INVITE_REFUSED:
			answer = &"tra_invito_no"
		if answer != &"":
			_add(out, other, doer, answer, names)
	for m: Memory in told:
		var teller: NpcMind = a if m.heard_from == a.npc_id else b
		var hearer: NpcMind = b if teller == a else a
		# il giocatore, chi racconta lo chiama come lo conosce lui ("quello che si fa chiamare Marco")
		_add(out, teller, hearer, &"tra_voce", names, {"voce": MemoryText.describe(m, PlayerNames.names_for(teller, names, m))}, m)
		var other_name := _clashing_name(hearer, m)
		if other_name != "":
			_add(out, hearer, teller, &"tra_nome_diverso", names, {"nome": other_name, "sentito": String(m.object)})
		else:
			_add(out, hearer, teller, &"tra_voce_crede" if m.reliability >= BELIEVES else &"tra_voce_dubbio", names)
	# due che condividono un segreto, convinti di essere soli, ne parlano (scheda 18):
	# chi origlia ha un indizio (ClueBook.heard)
	var shared := private_secret(a, b, ctx)
	if shared != null and out.size() < MAX_LINES - 1:
		var m := shared.fact_memory(ctx.total_hours())
		m.heard_from = a.npc_id
		_add(out, a, b, &"tra_segreto", names, {"voce": MemoryText.describe(m, names)}, m)
		_add(out, b, a, &"tra_segreto_zitto", names)
	if out.size() == opening:
		# nelle ore dopo un'emergenza si parla di quello, non del tempo (AlarmAftermath)
		var after := AlarmAftermath.chatter_values(a, ctx)
		if not after.is_empty():
			_add(out, a, b, &"tra_allarme", names, after)
			_add(out, b, a, &"tra_allarme_risposta", names)
		elif not greet and now - float(a.spoke_with[b.npc_id]) < AGAIN_AFTER_HOURS:
			pass  # si sono già detti tutto: stanno vicini in silenzio
		elif tense:
			_add(out, a, b, &"tra_giu", names)
		elif not greet:
			_add(out, a, b, &"tra_due_parole", names)
		else:
			_add(out, a, b, _small_talk(a, ctx), names, _small_values(a, ctx))
	if greet and out.size() < MAX_LINES:
		_add(out, b, a, &"tra_congedo", names)
	return out.slice(0, MAX_LINES)


## Si sono già parlati ad alta voce oggi?
static func spoke_today(mind: NpcMind, other_id: StringName, now: float) -> bool:
	return mind.spoke_with.has(other_id) and int(float(mind.spoke_with[other_id]) / 24.0) == int(now / 24.0)


## Segna che `a` e `b` si sono appena parlati ad alta voce (dopo un copione non vuoto).
static func note_spoken(a: NpcMind, b: NpcMind, now: float) -> void:
	a.spoke_with[b.npc_id] = now
	b.spoke_with[a.npc_id] = now


## Quanto spesso due complici soli tirano fuori il discorso.
const PRIVATE_CHANCE := 0.35


## Il segreto di cui `a` e `b` parlerebbero adesso: ci sono dentro tutti e due, sono
## soli (nessun altro sveglio nel posto), nessuno dei due si è accorto di qualcuno, e
## stavolta ne hanno voglia. null se no.
static func private_secret(a: NpcMind, b: NpcMind, ctx: WorldContext) -> Secret:
	for s in a.secrets:
		if not s.has_fact() or not b.secrets.has(s):
			continue
		if CovertRules.watcher(a, s.id, ctx) != &"" or CovertRules.watcher(b, s.id, ctx) != &"":
			return null
		return s if ctx.rng.randf() < PRIVATE_CHANCE else null
	return null


## Chi ascolta si è sentito dire dal giocatore un nome diverso da quello che gli
## raccontano (PlayerNames): restituisce il suo, o "".
static func _clashing_name(hearer: NpcMind, m: Memory) -> String:
	if m.verb != PlayerNames.VERB_GIVEN or m.subject != AgentState.PLAYER_ID:
		return ""
	var own := hearer.player_alias.name
	return own if own != "" and own != String(m.object) else ""


static func _greeting(mind: NpcMind, other_id: StringName) -> StringName:
	match Bonds.kind(mind, other_id):
		Bonds.Kind.COUPLE:
			return &"tra_saluto_coppia"
		Bonds.Kind.CRUSH:
			return &"tra_saluto_cotta"
		Bonds.Kind.FRIEND:
			return &"tra_saluto_amico"
	var regard := Loathing.shown_regard(mind, other_id)
	if regard >= WARM:
		return &"tra_saluto_amico"
	return &"tra_saluto_rancore" if regard < MindMemory.GRUDGE else &"tra_saluto"


## Il motivo di un grazie o di una sfuriata, dal ricordo che spiegava l'intenzione.
static func _reason(doer: NpcMind, row: Dictionary) -> String:
	var why := doer.memory.find_by_key(String(row.get("reason", ""))) if String(row.get("reason", "")) != "" else null
	var verb: StringName = why.verb if why != null else &""
	if row["kind"] == Intention.THANK:
		return String(REASONS_GOOD.get(verb, "sei stato gentile con me"))
	return String(REASONS_BAD.get(verb, "quello che hai fatto non me lo scordo"))


const REASONS_GOOD := {
	&"comforted": "mi sei stato vicino", &"helped": "mi hai dato una mano",
	&"gave": "mi hai portato quello che mi serviva", &"kept_company": "sei venuto a bere un bicchiere con me",
}
const REASONS_BAD := {
	&"insulted": "mi hai insultato", &"stole_from": "mi hai rubato in casa", &"badmouthed": "vai in giro a parlare male di me",
	&"stood_up": "mi hai lasciato ad aspettare come uno scemo", &"lied_about": "racconti bugie su di me",
	&"carries_item_of": "giri con la mia roba", &"told_off": "mi hai fatto una scenata", &"broke_up_with": "mi hai lasciato così",
	&"hit": "mi hai messo le mani addosso",
}


## Due parole quando non c'è altro: l'impegno che sta per cominciare, l'umore, il tempo.
static func _small_talk(mind: NpcMind, ctx: WorldContext) -> StringName:
	if not _soon(mind, ctx).is_empty():
		return &"tra_impegno"
	if mind.satisfaction < 35.0:
		return &"tra_giu"
	# del tempo non si parla con tutti: una persona sì e una no, il resto sono fatti suoi
	var today := 0
	for other: StringName in mind.spoke_with:
		today += int(spoke_today(mind, other, ctx.total_hours()))
	if today % 2 == 1:
		return &"tra_due_parole"
	# del cielo si parla finché si vede: col buio si parla dell'ora
	var h := fposmod(ctx.hour, 24.0)
	if h >= WorldTalk.NIGHT_FROM or h < WorldTalk.NIGHT_TO:
		return &"tra_notte"
	if h < 6.0 or h >= 20.0:
		return &"tra_sera"
	match Weather.for_day(ctx.day):
		Weather.Kind.NEBBIOSO:
			return &"tra_tempo_nebbia"
		Weather.Kind.SERENO:
			return &"tra_tempo_sereno"
	return &"tra_tempo_velato"


static func _small_values(mind: NpcMind, ctx: WorldContext) -> Dictionary:
	var e := _soon(mind, ctx)
	return {} if e.is_empty() else {"impegno": String(e["label"]).to_lower()}


static func _soon(mind: NpcMind, ctx: WorldContext) -> Dictionary:
	var now := ctx.total_hours()
	for e in mind.agenda.entries:
		var start := float(e["start"])
		if e["outcome"] == "PENDING" and start > now and start - now <= WorldTalk.SOON_HOURS:
			return e
	return {}


static func _add(out: Array[Dictionary], who: NpcMind, to: NpcMind, situation: StringName, names: Dictionary, values: Dictionary = {}, memory: Memory = null) -> void:
	var v := values.merged({"chi": MemoryText.name_of(to.npc_id, names), Challenge.LISTENER: to.npc_id})
	var row := {"who": who.npc_id, "situation": situation, "fallback": String(LINES[situation]), "values": v}
	if memory != null:
		row["memory"] = memory
	out.append(row)
