class_name Ordinances
extends RefCounted
## Le ordinanze del sindaco (scheda 17, logica pura): dove valgono, chi le viola, quanto
## costa la multa, il patentino per i funghi. Le ordinanze sono dati (OrdinanceDefinition
## in data/ordinanze/), lo stato è in OrdinanceBook; la multa la fa l'appuntato come per
## le bravate (Justice, con le multe di OrdinanceBook.fines()).
##
## Niente è vietato: un'ordinanza dice solo cosa costa farlo se l'appuntato lo sa. Per il
## paese sono fatti piccoli (stramberie, Offense.GRADES), che non tolgono la parola.
## Vedi docs/schede/17_ordinanze.md.

const AREA_VILLAGE := &"abitato"
const AREA_ANYWHERE := &"ovunque"
## L'abitato: il cerchio attorno alla fontana (metri, in pianta). Dentro case, municipio,
## caserma, chiesa, osteria e fermata; fuori la baita del margaro e il bosco.
const VILLAGE_RADIUS := 50.0

## Le ordinanze di partenza (id dei .tres di tools/build_ordinances.gd).
const PERMIT := &"patentino_funghi"
const NO_PEEING := &"divieto_orinare"
const NO_ARMS := &"divieto_armi"

## Verbi dei ricordi di chi le viola.
const VERB_FORAGED := &"foraged_unlicensed"
const VERB_PEED := &"peed_in_public"
const VERB_ARMED := &"armed_in_village"
## Pesi dei ricordi: cose da poco, la pipì per strada un po' meno.
const WEIGHT_FORAGED := -2.0
const WEIGHT_PEED := -6.0
const WEIGHT_ARMED := -4.0
## Chi vede fare pipì per strada ci resta male di più se è morale: peso × (moralità / 50).
const PEED_MORALITY_REF := 50.0

## Il patentino per i funghi: si fa in municipio dal sindaco.
const PERMIT_ITEM := &"patentino_funghi"
const PERMIT_PRICE := 30
const PERMIT_DAYS := 360.0
const MAYOR_PLACE := &"municipio"
const MUSHROOM_TAG := &"fungo"
## Verbo del ricordo: il sindaco ha fatto il patentino a qualcuno.
const VERB_PERMIT := &"got_permit"

## Fare pipì all'aperto: da questo bisogno di bagno in su (sotto non scappa).
const PEE_MIN := 15.0
## Quanto dura, in secondi reali.
const PEE_SECONDS := 6.0

## Battute di ripiego (situazioni di frasario facoltative, stesso id).
const LINES := {
	&"patentino_fatto": "[[Ecco a <<Lei|te>>: patentino per la raccolta dei funghi epigei, valido un anno. Primo, si raccoglie a mano; secondo, niente rastrelli; terzo, il cestino di vimini.|Timbro, firma, data. Trenta euro, regolare. <<Vada|Va'>> pure per boschi.]]",
	&"patentino_niente_soldi": "[[Trenta euro, né uno di più né uno di meno. <<Torni|Torna>> quando li <<ha|hai>>.|Il Comune non fa credito. Trenta euro.]]",
	&"patentino_gia": "[[Ma <<Lei|tu>> il patentino ce l'<<ha|hai>> già. È tutto in regola.|Risulta già a registro. Non si paga due volte, qui.]]",
	&"mondo_pipi": "[[Ma che schifo! Davanti a tutti!|Ehi! C'è un gabinetto, sai?|Ma <<si vergogni|vergognati>>!|Che porcheria...]]",
}


## Il punto `pos` è nell'abitato.
static func in_village(pos: Vector3) -> bool:
	return Vector2(pos.x, pos.z).length() <= VILLAGE_RADIUS


## L'ordinanza vale nel punto `pos`.
static func applies_at(def: OrdinanceDefinition, pos: Vector3) -> bool:
	return def != null and (def.area == AREA_ANYWHERE or in_village(pos))


## Il tipo di oggetto è un fungo (serve il patentino per raccoglierlo).
static func is_mushroom(def: ItemDefinition) -> bool:
	return def != null and def.has_tag(MUSHROOM_TAG)


## Chi raccoglie un fungo `item_def` in `pos` viola il patentino? Restituisce l'ordinanza
## violata, o null (non è un fungo, l'ordinanza non vale, ha il patentino).
static func forage_breach(book: OrdinanceBook, who: StringName, item_def: ItemDefinition, pos: Vector3, day: int, now: float) -> OrdinanceDefinition:
	if book == null or not is_mushroom(item_def) or book.has_permit(who, now):
		return null
	return _breached(book, PERMIT, pos, day)


## Chi fa pipì in `pos` (all'aperto: `indoors` falso) viola il divieto?
static func pee_breach(book: OrdinanceBook, pos: Vector3, indoors: bool, day: int) -> OrdinanceDefinition:
	if book == null or indoors:
		return null
	return _breached(book, NO_PEEING, pos, day)


## Chi gira in `pos` con addosso quello che dice `agent` viola il divieto di armi? Conta
## un'arma vera (bianca o da fuoco) in mano, o un'arma da fuoco alla cintura. Il coltello
## in tasca o alla cintura (quello del margaro) e gli attrezzi non contano.
static func arms_breach(book: OrdinanceBook, agent: AgentState, pos: Vector3, day: int) -> OrdinanceDefinition:
	if book == null or agent == null or not is_armed_in_sight(agent):
		return null
	return _breached(book, NO_ARMS, pos, day)


static func is_armed_in_sight(agent: AgentState) -> bool:
	var held := ArmedRules.carried(agent)
	if held != null and ArmedRules.threat_of(held.definition) >= ArmedRules.Threat.BLADE:
		return true
	var belt := ArmedRules.worn(agent)
	return belt != null and ArmedRules.threat_of(belt.definition) == ArmedRules.Threat.GUN


static func _breached(book: OrdinanceBook, id: StringName, pos: Vector3, day: int) -> OrdinanceDefinition:
	if not book.is_in_force(id, day):
		return null
	var def: OrdinanceDefinition = book.posted[id]
	return def if applies_at(def, pos) else null


## Il verbo è una violazione di un'ordinanza (per Justice e per F3).
static func is_breach_verb(verb: StringName) -> bool:
	return verb in [VERB_FORAGED, VERB_PEED, VERB_ARMED]


## Il peso del ricordo di chi vede `verb` fatto da un altro: la pipì per strada pesa di più
## a chi è morale.
static func witness_weight(verb: StringName, mind: NpcMind) -> float:
	match verb:
		VERB_PEED:
			var morality := mind.personality.morality if mind != null and mind.personality != null else PEED_MORALITY_REF
			return WEIGHT_PEED * clampf(morality / PEED_MORALITY_REF, 0.4, 1.8)
		VERB_FORAGED:
			return WEIGHT_FORAGED
		VERB_ARMED:
			return WEIGHT_ARMED
	return 0.0


## Il sindaco adesso: il primo vivo che lavora in municipio, o &"".
static func mayor(minds: Dictionary) -> StringName:
	for id: StringName in minds:
		var m: NpcMind = minds[id]
		if not m.is_dead() and (m.workplaces.has(MAYOR_PLACE) or m.workplaces.has(String(MAYOR_PLACE))):
			return id
	return &""
