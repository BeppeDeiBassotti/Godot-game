class_name FreeTalk
extends RefCounted
## Le frasi scritte a mano fuori dalla sfida (logica pura, aiutante di DialogueSession).
## Non inventa risposte: una frase capita (Claim.act, con chi e dove) viene portata
## alla riga che il giocatore avrebbe potuto scegliere dai menu, anche se era due
## elenchi più in là, e da lì in poi valgono le regole di sempre (AskAbout, ToneTalk,
## GoalTalk, le voci…). Minacce, parole per calmare e accuse non hanno una riga: vanno
## a PressTalk; parolacce e insulti pesanti a CrudeTalk, le parole dolci a FlirtTalk. Quello che non si capisce, o che adesso non si può dire, ha una
## risposta in personaggio. Vedi docs/schede/11_dialoghi.md, sezione 2f.

## Situazioni di frasario (facoltative) con la battuta di ripiego.
const LINES := {
	&"scritto_non_capisce": "Eh? Non <<la|ti>> seguo.",
	&"scritto_chi": "Di chi <<parla|parli>>? Mi <<faccia|fai>> un nome.",
	&"scritto_dove": "Quale posto? Qui ce n'è più d'uno.",
	&"scritto_non_ora": "Di questo, adesso, non ho niente da <<dirle|dirti>>.",
	&"scritto_si_o_no": "Non ho capito. È un sì o un no?",
}
## Atti che vogliono una persona, e atti che vogliono un posto.
const NEEDS_WHO: Array[StringName] = [PhraseActs.ASK_WHERE, PhraseActs.ASK_OPINION, PhraseActs.ASK_BOND, PhraseActs.TELL, PhraseActs.VERIFY]
## Atto -> id della DialogueChoice del menu.
const CHOICES := {
	PhraseActs.HOW_ARE_YOU: &"come_va", PhraseActs.WHAT_DOING: &"cosa_fai", PhraseActs.NEWS: &"novita",
	PhraseActs.GOODBYE: &"arrivederci", PhraseActs.INSULT: &"insulto",
}
const TONES := {PhraseActs.JOKE: ToneTalk.JOKE, PhraseActs.PRAISE: ToneTalk.KIND, PhraseActs.BLUNT: ToneTalk.BLUNT}
## Parole che dicono quale voce si sta inventando (verbo della RumorTemplate).
const RUMOR_WORDS := {
	&"night_at_mine": ["miniera", "di notte"], &"stole": ["rub", "cassa", "soldi"], &"reads_mail": ["posta", "lettere"],
	&"sells": ["vend"], &"hides": ["nascond"], &"debts": ["debit"], &"lied_about": ["ment", "bugi"],
	&"fancies": ["debole", "cotta", "innamor", "piace"],
}


## Il giocatore ha scritto `claim`: l'NPC risponde. Restituisce la battuta.
static func say(s: DialogueSession, claim: Claim, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	# "ho visto Rosa rubare" è una voce su Rosa, non un'accusa a chi ascolta
	if claim.act == PhraseActs.ACCUSE and claim.who != &"" and claim.who != s.mind.npc_id:
		claim.act = PhraseActs.TELL
	# ha fatto una domanda da sì o no: finché non risponde non si parla d'altro
	if s.awaits_yes_or_no() and claim.act != PhraseActs.YES and claim.act != PhraseActs.NO:
		return _say(s, &"scritto_si_o_no", ctx, rng)
	if PhraseActs.TRADE.has(claim.act):
		return TradeTalk.say_text(s, claim, ctx, rng)
	match claim.act:
		PhraseActs.THREAT:
			return PressTalk.threaten(s, ctx, rng)
		PhraseActs.CALM:
			return PressTalk.calm(s, ctx, rng)
		PhraseActs.ACCUSE:
			return PressTalk.accuse(s, ctx, rng)
		PhraseActs.SWEAR:
			return CrudeTalk.swear(s, ctx, rng)
		PhraseActs.FLIRT:
			return FlirtTalk.flirt(s, ctx, rng)
		PhraseActs.INSULT:
			if CrudeTalk.is_vulgar(claim.text):
				return CrudeTalk.heavy_insult(s, ctx, rng)
	var o := route(s, claim)
	if o != null:
		s.run_option(o, ctx, rng)
		return s.npc_line
	s.free_fallback = true
	return _say(s, why_not(s, claim), ctx, rng)


## La riga dei menu che corrisponde alla frase, o null se adesso non ce n'è una.
static func route(s: DialogueSession, c: Claim) -> DialogueOption:
	var act := c.act
	if CHOICES.has(act):
		for choice in s.available_choices():
			if choice.id == CHOICES[act]:
				return s.option_for_choice(choice)
		return null
	if TONES.has(act):
		return _of_kind(ToneTalk.options(s), DialogueOption.Kind.TONE, func(o: DialogueOption) -> bool: return o.tone == TONES[act])
	var who := c.who
	match act:
		PhraseActs.SORRY:
			return _of_kind(GrudgeTalk.root_options(s), DialogueOption.Kind.APOLOGIZE)
		PhraseActs.ENTER:
			return DialogueOption.make(DialogueOption.Kind.ASK_ENTER, "Posso entrare?") if s.at_door and s.entry_answer < 0 else null
		PhraseActs.LIFE_GOAL:
			return _of_kind(GoalTalk.chat_options(s), DialogueOption.Kind.LIFE_GOAL)
		PhraseActs.FAVOUR:
			var ready := _of_kind(GoalTalk.root_options(s), DialogueOption.Kind.COLLECT_FAVOUR)
			return ready if ready != null else _of_kind(GoalTalk.chat_options(s), DialogueOption.Kind.ASK_FAVOUR)
		PhraseActs.YES:
			var yes := _of_kind(IntentTalk.root_options(s), DialogueOption.Kind.INVITE_YES)
			return yes if yes != null else _of_kind(IntentTalk.root_options(s), DialogueOption.Kind.PROMISE_YES)
		PhraseActs.NO:
			var no := _of_kind(IntentTalk.root_options(s), DialogueOption.Kind.INVITE_NO)
			return no if no != null else _of_kind(IntentTalk.root_options(s), DialogueOption.Kind.PROMISE_NO)
		PhraseActs.ASK_PLACE:
			return _of_kind(AskAbout.place_options(s), DialogueOption.Kind.PLACE, func(o: DialogueOption) -> bool: return o.place == c.place) if AskAbout.willing(s) else null
		PhraseActs.ASK_OPINION, PhraseActs.ASK_WHERE, PhraseActs.ASK_BOND:
			if who == &"" or who == s.mind.npc_id or not s.names.has(who) or not Acquaintance.knows(s, who) or (act != PhraseActs.ASK_OPINION and not AskAbout.willing(s)):
				return null
			var kind: DialogueOption.Kind = {PhraseActs.ASK_OPINION: DialogueOption.Kind.PERSON, PhraseActs.ASK_WHERE: DialogueOption.Kind.WHERE_IS, PhraseActs.ASK_BOND: DialogueOption.Kind.BOND_WITH}[act]
			return _of_kind(AskAbout.person_options(s, who), kind)
		PhraseActs.VERIFY:
			return _of_kind(AskAbout.verify_options(s), DialogueOption.Kind.VERIFY, func(o: DialogueOption) -> bool: return who == &"" or o.memory.subject == who) if AskAbout.willing(s) else null
		PhraseActs.TELL:
			return _rumor(s, c)
	return null


## Perché non c'è una riga: non si è capito, manca il nome o il posto, o non è il momento.
static func why_not(s: DialogueSession, c: Claim) -> StringName:
	if c.act == &"" or c.act == PhraseActs.OFF_TOPIC or PhraseActs.MOVES.has(c.act):
		return &"scritto_non_capisce"
	if NEEDS_WHO.has(c.act) and c.act != PhraseActs.VERIFY and (c.who == &"" or c.who == s.mind.npc_id):
		return &"scritto_chi"
	if NEEDS_WHO.has(c.act) and c.who != &"" and not Acquaintance.knows(s, c.who):
		return &"scritto_non_conosci"
	if c.act == PhraseActs.ASK_PLACE and not s.askable_places.has(c.place):
		return &"scritto_dove"
	return &"scritto_non_ora"


## Una voce su `c.who`: una che il giocatore ha sentito davvero, se ne ha; se no una
## inventata, riconosciuta dalle parole (le stesse voci del menu "Sa cosa si dice?").
static func _rumor(s: DialogueSession, c: Claim) -> DialogueOption:
	if c.who == &"" or c.who == s.mind.npc_id:
		return null
	var text := " %s " % KeywordReader.normalise(c.text)
	if not Acquaintance.knows(s, c.who):
		return null
	if s.menu != null and s.names.has(c.who):
		for tpl in s.menu.invented_rumors:
			for word: String in RUMOR_WORDS.get(tpl.verb, []):
				if text.contains(word):
					var o := DialogueOption.make(DialogueOption.Kind.INVENT, tpl.text)
					o.person = c.who
					o.template = tpl
					return _known(s, c.who, tpl.verb, o)
	return _known(s, c.who, &"", null)


## Se il giocatore quella voce l'ha sentita davvero la racconta com'è (non la inventa).
static func _known(s: DialogueSession, who: StringName, verb: StringName, otherwise: DialogueOption) -> DialogueOption:
	for m in s.tellable():
		if m.subject == who and (verb == &"" or m.verb == verb):
			var o := DialogueOption.make(DialogueOption.Kind.TELL, MemoryText.describe(m, s.names))
			o.memory = m
			return o
	return otherwise


static func _of_kind(options: Array[DialogueOption], kind: DialogueOption.Kind, fits: Callable = Callable()) -> DialogueOption:
	for o in options:
		if o.kind == kind and (not fits.is_valid() or fits.call(o)):
			return o
	return null


static func _say(s: DialogueSession, situation: StringName, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var fallback: String = LINES.get(situation, Acquaintance.LINES.get(situation, ""))
	return s.say_or(situation, ctx, rng, fallback, {Challenge.LISTENER: Challenge.LISTENER_PLAYER})
