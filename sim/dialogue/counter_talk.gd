class_name CounterTalk
extends RefCounted
## Chi sta al banco (logica pura, aiutante di DialogueSession e TradeTalk): la Pina al
## negozio, Rosa e Gigi all'osteria, quando sono al lavoro nella loro bottega
## (ShopRules.is_shop + RoleRules.on_duty). Regole decise dall'utente (05/12/2026):
## - al banco i prezzi sono quelli: niente trattativa, né comprando né vendendo, e
##   niente baratto: è un'attività, si paga in soldi (13/12/2026);
## - "Vorrei comprare qualcosa…" e "Vorrei vendere delle mie cose…" stanno sempre in
##   cima al menu (TradeTalk.root_options);
## - al banco è sempre disponibile (14/12/2026): il turno non gli mette fretta, non taglia
##   corto dopo qualche battuta (TalkEnd, Hurry) e non tira dritto (TalkGate). Restano
##   solo le urgenze vere (terrore, soccorso, un morto da denunciare);
## - mentre lavora non si mette a chiacchierare: "Non vorrei essere scortese, ma ora sto
##   lavorando. Vuoi comprare qualcosa? Se vuoi fare due chiacchiere troviamo un momento
##   più adatto", ognuno con la sua voce;
## - dopo ogni affare chiede "Desidera altro?" e ripropone subito la merce, così si
##   continua a comprare (o a vendergli roba) senza riaprire il dialogo.
## Situazioni facoltative `banco_chiacchiere`, `banco_prezzo_fisso`, `banco_altro`,
## `banco_altro_vendi`, `banco_niente_baratto`, `banco_fuori_turno`, con ripiego in LINES.

const LINES := {
	&"banco_chiacchiere": "Non <<vorrei|voglio>> essere scortese, ma ora sto lavorando. <<Vuole|Vuoi>> comprare qualcosa? Se <<vuole|vuoi>> fare due chiacchiere, troviamo un momento più adatto.",
	&"banco_prezzo_fisso": "Al banco i prezzi sono questi: {prezzo}. Non si tratta.",
	&"banco_altro": "<<Desidera|Vuoi>> altro?",
	&"banco_altro_vendi": "<<Ha|Hai>> altro da vendermi?",
	&"banco_fuori_turno": "Adesso non lavoro. Se <<ha|hai>> bisogno di qualcosa, <<passi|passa>> in bottega quando è aperta.",
	&"banco_niente_baratto": "Qui si paga in soldi. Niente baratti, mi spiace.",
}


## È al banco della sua bottega, adesso?
static func at_counter(mind: NpcMind, ctx: WorldContext) -> bool:
	var place := ctx.place_of(mind.npc_id)
	return place != &"" and ShopRules.is_shop(ctx.places.get(place)) and RoleRules.on_duty(mind, place)


## Tiene bottega (un suo posto di lavoro è una bottega)? Fuori dal turno non commercia:
## "quando non sta lavorando non vende e non compra nulla" (regola dell'utente, 14/12/2026).
static func keeps_shop(mind: NpcMind, ctx: WorldContext) -> bool:
	for place_id: StringName in mind.workplaces:
		if ShopRules.is_shop(ctx.places.get(StringName(place_id))):
			return true
	return false


## La riga "Due chiacchiere…" al banco: non apre le chiacchiere, ti risponde che lavora.
static func chat_row() -> DialogueOption:
	return DialogueOption.make(DialogueOption.Kind.COUNTER_CHAT, "Due chiacchiere…")


static func busy_line(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	return s.say_or(&"banco_chiacchiere", ctx, rng, LINES[&"banco_chiacchiere"], {Challenge.LISTENER: Challenge.LISTENER_PLAYER})


## Il giocatore prova a tirare sul prezzo: al banco non si tratta.
static func fixed_price(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var price := Money.text(s.deal.price) if s.deal != null else ""
	return s.say_or(&"banco_prezzo_fisso", ctx, rng, LINES[&"banco_prezzo_fisso"], {"prezzo": price, Challenge.LISTENER: Challenge.LISTENER_PLAYER})


## Dopo un affare: "Desidera altro?" e di nuovo la merce (o le tue cose, se gli hai
## venduto qualcosa). "" se non c'è più niente da mostrare.
static func anything_else(s: DialogueSession, side: int, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	if side == Deal.Side.BUY and not TradeTalk.for_sale(s).is_empty():
		s.trade_view = Deal.Side.BUY
		return s.say_or(&"banco_altro", ctx, rng, LINES[&"banco_altro"], {Challenge.LISTENER: Challenge.LISTENER_PLAYER})
	if side == Deal.Side.SELL and not TradeTalk.offerable(s).is_empty():
		s.trade_view = Deal.Side.SELL
		return s.say_or(&"banco_altro_vendi", ctx, rng, LINES[&"banco_altro_vendi"], {Challenge.LISTENER: Challenge.LISTENER_PLAYER})
	return ""


## Il giocatore prova a dare qualcosa in cambio: al banco si paga in soldi.
static func no_barter(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	s.bartering = false
	return s.say_or(&"banco_niente_baratto", ctx, rng, LINES[&"banco_niente_baratto"], {Challenge.LISTENER: Challenge.LISTENER_PLAYER})


## Gli chiedi di comprare o vendere fuori dal turno: non commercia, ti manda in bottega.
static func off_shift_line(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	return s.say_or(&"banco_fuori_turno", ctx, rng, LINES[&"banco_fuori_turno"], {Challenge.LISTENER: Challenge.LISTENER_PLAYER})
