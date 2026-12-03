class_name NameTalk
extends RefCounted
## Il nome del giocatore nel dialogo (logica pura, aiutante di DialogueSession). Dopo
## la presentazione l'abitante chiede "e lei, come si chiama?": il giocatore scrive il
## nome che vuole (o sceglie uno già usato con altri, o non lo dice) e da lì in poi
## quell'abitante lo chiama così. Chi ha scoperto che in giro usa un altro nome
## (PlayerNames.notice) gliene chiede conto all'incontro dopo: confermare, ammettere,
## "è un soprannome" o "non sono affari tuoi", e ognuna ha il suo seguito.
## Le regole del paese (voci, sospetto, come ne parlano tra loro) stanno in PlayerNames.
## Vedi docs/sistemi/dialoghi.md, "Il nome del giocatore".

## La domanda aperta (DialogueSession.name_question).
const ASK := &"chiedi"      ## "come si chiama?"
const CLEAR := &"chiarire"  ## "a me ha detto Marco, in giro dicono Luigi: allora?"
## Intesa (LineGrammar.rapport) da cui crede a "è un soprannome".
const BELIEVE_NICKNAME := 0.0
## Intesa sotto cui non crede neanche a chi conferma il nome che gli ha detto.
const BELIEVE_CONFIRM := -25.0
## Righe "Mi chiamo…" con i nomi già usati, al massimo.
const MAX_USED := 3
## Cosa succede, in sospetto e affetto, a seconda della risposta.
const REFUSE_SUSPICION := 3.0
const DODGE_SUSPICION := 5.0
const DODGE_AFFECTION := -3.0
const VULGAR_AFFECTION := -3.0
const ANOTHER_SUSPICION := 10.0
const CONFESS_AFFECTION := -4.0
const CONFESS_TRUST := 3.0
## Parole che dicono "non te lo dico".
const REFUSALS: Array[String] = ["non te lo dico", "non glielo dico", "non lo dico", "affari", "non ti riguarda",
	"non la riguarda", "preferisco non", "non importa", "lascia perdere", "lasci perdere"]
const NICKNAME_WORDS: Array[String] = ["soprannom", "nomignolo", "mi chiamano cosi", "nome d arte"]

## Situazioni di frasario (facoltative) con la battuta di ripiego.
## Segnaposto: {tuo_nome} = come chiama il giocatore (o il nome appena detto),
## {sentito} = i nomi sentiti in giro ("Marco o Luigi"), {saluto}.
const LINES := {
	&"chiedi_nome": "E <<lei|tu>>, come <<si chiama|ti chiami>>?",
	&"chiedi_nome_sentito": "E <<lei|tu>>... <<è|sei>> quel {sentito} di cui si parla?",
	&"chiedi_nome_dopo": "Ah, giusto. Come <<si chiama|ti chiami>>, allora?",
	&"nome_ricevuto": "{tuo_nome}. Piacere.",
	&"nome_ricevuto_sentito": "Ah, allora è proprio {tuo_nome}. Piacere.",
	&"nome_diverso_subito": "{tuo_nome}? Strano. In giro dicono {sentito}.",
	&"nome_non_capito": "Come, <<scusi|scusa>>? Il nome, dico.",
	&"nome_gia_preso": "{tuo_nome}? Qui {tuo_nome} è già un altro. Il nome vero, su.",
	&"nome_volgare": "Spiritoso. Il nome vero, se <<ne ha|ne hai>> uno.",
	&"nome_rifiuto": "Come <<vuole|vuoi>>. Resterà il forestiero.",
	&"saluto_nome": "{saluto}, {tuo_nome}.",
	&"saluto_nome_dubbio": "{saluto}... {tuo_nome}. Se <<si chiama|ti chiami>> davvero così.",
	&"nome_dubbio": "Aspetti un momento. A me <<ha|hai>> detto {tuo_nome}, ma in giro dicono {sentito}. Allora, come <<si chiama|ti chiami>>?",
	&"nome_confermato": "Mh. Allora qualcuno ha capito male. Sarà.",
	&"nome_confermato_no": "Sì, sì. E io sono il vescovo.",
	&"nome_cambiato": "Ah. Quindi a me <<ha|hai>> raccontato una balla. Bello.",
	&"nome_soprannome_si": "Un soprannome. Va bene, ci credo.",
	&"nome_soprannome_no": "Un soprannome. Sì, come no.",
	&"nome_affari": "Ah, è così? Allora mi tengo i miei dubbi.",
	&"nome_ancora_altro": "{tuo_nome}?! Un altro ancora? Ma quanti nomi <<ha|hai>>?",
}


# --- Aperture --------------------------------------------------------------------

## Dopo la presentazione: chiede come si chiama il giocatore (se ha già sentito un
## nome in giro, chiede se è lui). Apre la domanda ASK.
static func ask(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	s.name_question = ASK
	var heard := PlayerNames.heard_names(s.mind)
	if heard.is_empty():
		return _say(s, &"chiedi_nome", ctx, rng)
	return _say(s, &"chiedi_nome_sentito", ctx, rng, {"sentito": either(heard)})


## All'inizio di un dialogo con chi conosce già: se ha scoperto che il giocatore usa
## un altro nome, gliene chiede conto (apre CLEAR); se non gli ha mai detto il nome ma
## in giro ne girano due, glielo chiede. Restituisce la battuta, o "".
static func opening(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var alias := s.mind.player_alias
	if alias.doubt != PlayerAlias.Doubt.NOTICED:
		return ""
	if alias.name == "":
		return ask(s, ctx, rng)
	s.name_question = CLEAR
	return _say(s, &"nome_dubbio", ctx, rng, {"tuo_nome": alias.name, "sentito": either(PlayerNames.heard_names(s.mind))})


## Il saluto col nome, al primo dialogo dopo un po' (al posto del saluto senza nome).
## "" se non sa come si chiama.
static func greet(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var alias := s.mind.player_alias
	if alias.name == "":
		return ""
	var hello := PlayerTalk.greeting_for_hour(ctx.hour)
	if s.mind.voice != null:
		hello = s.mind.voice.greet(hello)
	var situation := &"saluto_nome" if alias.trusts_name() else &"saluto_nome_dubbio"
	return _say(s, situation, ctx, rng, {"saluto": hello})


# --- Righe -----------------------------------------------------------------------

## Le righe mentre aspetta il nome (ASK) o la spiegazione (CLEAR).
static func options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	if s.name_question == CLEAR:
		for name in PlayerNames.known_names(s.mind):
			out.append(_name_row(name))
		out.append(DialogueOption.make(DialogueOption.Kind.NAME_NICKNAME, "È un soprannome."))
		out.append(DialogueOption.make(DialogueOption.Kind.NAME_REFUSE, "Non sono affari <<suoi|tuoi>>."))
		return out
	for name: String in s.knowledge.names_used().slice(0, MAX_USED):
		if not PlayerNames.is_taken(name, s.names):
			out.append(_name_row(name))
	out.append(DialogueOption.make(DialogueOption.Kind.NAME_REFUSE, "Preferisco non dirlo."))
	return out


## La riga delle chiacchiere per dirgli il nome dopo, se non l'ha ancora detto.
static func chat_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	if s.mind.player_alias.name == "" and s.name_question == &"" and s.knowledge.has_met(s.mind.npc_id):
		out.append(DialogueOption.make(DialogueOption.Kind.NAME_OFFER, "Non mi sono presentato: mi chiamo…"))
	return out


## Il giocatore ha scelto una riga del nome. Restituisce la battuta.
static func choose(s: DialogueSession, o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	match o.kind:
		DialogueOption.Kind.NAME_OFFER:
			s.name_question = ASK
			return _say(s, &"chiedi_nome_dopo", ctx, rng)
		DialogueOption.Kind.NAME_SAY:
			return _clear_with(s, o.spoken_name, ctx, rng) if s.name_question == CLEAR else give(s, o.spoken_name, ctx, rng)
		DialogueOption.Kind.NAME_NICKNAME:
			return _nickname(s, ctx, rng)
		DialogueOption.Kind.NAME_REFUSE:
			return _dodge(s, ctx, rng) if s.name_question == CLEAR else _refuse(s, ctx, rng)
	return s.npc_line


## Il giocatore ha scritto la risposta. Restituisce la battuta.
static func answer_text(s: DialogueSession, text: String, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var t := " %s " % KeywordReader.normalise(text)
	for word in REFUSALS:
		if t.contains(word):
			return _dodge(s, ctx, rng) if s.name_question == CLEAR else _refuse(s, ctx, rng)
	if s.name_question == CLEAR:
		for word in NICKNAME_WORDS:
			if t.contains(word):
				return _nickname(s, ctx, rng)
	if CrudeTalk.is_vulgar(text):
		s.mind.relationship_with(AgentState.PLAYER_ID).adjust(VULGAR_AFFECTION, 0.0)
		return _say(s, &"nome_volgare", ctx, rng)
	var name := PlayerNames.read_name(text)
	if name == "":
		return _say(s, &"nome_non_capito", ctx, rng)
	if PlayerNames.is_taken(name, s.names):
		return _say(s, &"nome_gia_preso", ctx, rng, {"tuo_nome": name})
	if s.name_question == CLEAR:
		return _clear_with(s, name, ctx, rng)
	return give(s, name, ctx, rng)


## La frase scritta risponde alla domanda aperta? Mentre aspetta il nome (ASK), una
## domanda ("dov'è Ernesto?") non è un nome: il giocatore ha lasciato cadere la cosa.
static func is_answer(s: DialogueSession, text: String) -> bool:
	return s.name_question == CLEAR or not text.contains("?")


## Il giocatore gli dice di chiamarsi `name`: da ora lo chiama così. Se in giro ha
## sentito un altro nome se ne accorge subito, e chiede spiegazioni (CLEAR).
static func give(s: DialogueSession, name: String, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var alias := mind.player_alias
	var heard := PlayerNames.heard_names(mind)
	alias.name = name
	alias.refused = false
	s.knowledge.aliases[mind.npc_id] = name
	s.name_question = &""
	s.remember(PlayerNames.VERB_GIVEN, PlayerNames.GIVEN_WEIGHT, StringName(name))
	if heard.is_empty():
		alias.counted = maxi(alias.counted, 1)
		return _say(s, &"nome_ricevuto", ctx, rng)
	if heard.has(name):
		# ha confermato uno dei nomi che girano: il dubbio, se c'era, si scioglie
		alias.counted = maxi(alias.counted, PlayerNames.known_names(mind).size())
		if alias.doubt == PlayerAlias.Doubt.NOTICED:
			alias.doubt = PlayerAlias.Doubt.CLEARED
		return _say(s, &"nome_ricevuto_sentito", ctx, rng)
	PlayerNames.notice(mind, ctx.total_hours())
	alias.doubt = PlayerAlias.Doubt.NOTICED
	s.name_question = CLEAR
	return _say(s, &"nome_diverso_subito", ctx, rng, {"sentito": either(heard)})


# --- Chiarire ----------------------------------------------------------------------

## Il giocatore, messo alle strette, dice di chiamarsi `name`.
static func _clear_with(s: DialogueSession, name: String, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var alias := mind.player_alias
	s.name_question = &""
	var r := mind.relationship_with(AgentState.PLAYER_ID)
	if name == alias.name:
		# conferma quello che gli aveva detto: l'altro avrà capito male
		if s.rapport() >= BELIEVE_CONFIRM:
			alias.doubt = PlayerAlias.Doubt.CLEARED
			r.add_suspicion(-PlayerNames.NOTICE_SUSPICION * 0.5)
			return _say(s, &"nome_confermato", ctx, rng)
		alias.doubt = PlayerAlias.Doubt.LIAR
		return _say(s, &"nome_confermato_no", ctx, rng)
	if PlayerNames.heard_names(mind).has(name):
		# ammette: a lui aveva dato un nome falso. Brucia, ma almeno è sincero.
		alias.name = name
		alias.doubt = PlayerAlias.Doubt.CLEARED
		s.knowledge.aliases[mind.npc_id] = name
		r.adjust(CONFESS_AFFECTION, CONFESS_TRUST)
		s.remember(PlayerNames.VERB_FALSE, PlayerNames.FALSE_WEIGHT)
		return _say(s, &"nome_cambiato", ctx, rng, {"tuo_nome": name})
	# un nome ancora diverso: peggio di prima
	alias.doubt = PlayerAlias.Doubt.LIAR
	r.add_suspicion(ANOTHER_SUSPICION)
	return _say(s, &"nome_ancora_altro", ctx, rng, {"tuo_nome": name})


static func _nickname(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var alias := s.mind.player_alias
	s.name_question = &""
	if s.rapport() >= BELIEVE_NICKNAME:
		alias.doubt = PlayerAlias.Doubt.CLEARED
		return _say(s, &"nome_soprannome_si", ctx, rng)
	alias.doubt = PlayerAlias.Doubt.LIAR
	return _say(s, &"nome_soprannome_no", ctx, rng)


static func _dodge(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	s.name_question = &""
	s.mind.player_alias.doubt = PlayerAlias.Doubt.LIAR
	var r := s.mind.relationship_with(AgentState.PLAYER_ID)
	r.add_suspicion(DODGE_SUSPICION)
	r.adjust(DODGE_AFFECTION, 0.0)
	return _say(s, &"nome_affari", ctx, rng)


static func _refuse(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	s.name_question = &""
	s.mind.player_alias.refused = true
	s.mind.relationship_with(AgentState.PLAYER_ID).add_suspicion(REFUSE_SUSPICION)
	return _say(s, &"nome_rifiuto", ctx, rng)


# --- Aiutanti ------------------------------------------------------------------------

## "Marco", "Marco o Luigi", "Marco, Luigi o Pino".
static func either(names: Array[String]) -> String:
	return PlayerNames.in_a_row(names).replace(" e ", " o ") if names.size() > 1 else PlayerNames.in_a_row(names)


static func _name_row(name: String) -> DialogueOption:
	var o := DialogueOption.make(DialogueOption.Kind.NAME_SAY, "Mi chiamo %s." % name)
	o.spoken_name = name
	return o


static func _say(s: DialogueSession, situation: StringName, ctx: WorldContext, rng: RandomNumberGenerator, values: Dictionary = {}) -> String:
	var all := {Challenge.LISTENER: Challenge.LISTENER_PLAYER}
	all.merge(values, true)
	return s.say_or(situation, ctx, rng, LINES[situation], all)
