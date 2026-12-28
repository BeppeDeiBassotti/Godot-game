class_name Ownership
extends RefCounted
## Di chi è una cosa, e chi se ne accorge (regole pure). Gli oggetti sono di tre tipi:
## - UNICI: hanno palesemente un padrone solo (un diario, una lettera, una chiave, una
##   foto). Chiunque capisce di chi sono, e il padrone si accorge sempre che mancano.
## - ANONIMI: uno vale l'altro (una patata, delle munizioni, un pezzo di legno).
##   Nessuno li può reclamare, a meno di sapere già che a quel padrone hanno rubato.
## - COMUNI: cose che tutti possono avere ma che uno riconosce come sue (un'arma, una
##   zappa, uno zaino). Dipende da quanto il padrone ci è attaccato: Ernesto la sua
##   accetta la riconosce tra cento, Giulia non sa nemmeno di avere una zappa.
## Il tipo viene dai tag dell'oggetto; l'attaccamento da quello che il padrone fa tutti
## i giorni (o da NpcDefinition.attachments, se si vuole scriverlo a mano).
## Vedi docs/schede/11_dialoghi.md, sezione 2g.

enum Kind { UNIQUE, ANONYMOUS, COMMON }

const UNIQUE_TAGS: Array[StringName] = [&"ricordo", &"carta", &"chiave", &"trofeo"]
const ANONYMOUS_TAGS: Array[StringName] = [&"cibo", &"commestibile", &"fungo", &"fiore", &"verdura", &"frutta", &"frutto", &"carne", &"materiale", &"combustibile", &"munizioni"]
## Attaccamento (0..1) a una cosa comune: se la usa nelle sue giornate, se è un'arma
## (uno la sua la conosce), altrimenti.
const USES_IT := 0.95
const A_WEAPON := 0.8
const BARELY_KNOWS := 0.25
## Una patata che manca dalla dispensa: di rado ci si fa caso.
const NOTICES_ANONYMOUS := 0.2
## Chi conosce bene il padrone (stima da qui in su) può riconoscere una cosa comune
## a cui lui è attaccato; e con che probabilità.
const KNOWS_OWNER_WELL := 20.0
const OTHERS_RECOGNISE := 0.5
const NAMES := {Kind.UNIQUE: "unico", Kind.ANONYMOUS: "anonimo", Kind.COMMON: "comune"}


## Quanto si è attaccati ai propri vestiti (ClothingRules): quasi sempre li si riconosce.
const GARMENT_ATTACHMENT := 0.9


static func kind(def: ItemDefinition) -> Kind:
	if def == null:
		return Kind.ANONYMOUS
	if def.opens_lock != &"":
		return Kind.UNIQUE
	for tag: StringName in UNIQUE_TAGS:
		if def.has_tag(tag):
			return Kind.UNIQUE
	for tag: StringName in ANONYMOUS_TAGS:
		if def.has_tag(tag):
			return Kind.ANONYMOUS
	return Kind.COMMON


## Quanto `owner` è attaccato a un oggetto di quel tipo (0..1): 1 per gli unici, 0 per
## gli anonimi; per i comuni quello scritto in `owner.attachments`, se no da quello che fa.
static func attachment(owner: NpcMind, def: ItemDefinition) -> float:
	if def != null and owner.attachments.has(def.id):
		return clampf(float(owner.attachments[def.id]), 0.0, 1.0)
	if def != null and def.is_garment():
		return GARMENT_ATTACHMENT  # i propri vestiti si riconoscono
	match kind(def):
		Kind.UNIQUE:
			return 1.0
		Kind.ANONYMOUS:
			return 0.0
	if uses(owner, def.id):
		return USES_IT
	# un'arma vera (non un attrezzo che può far male): uno la sua la conosce
	return A_WEAPON if def.has_tag(&"arma_bianca") or def.has_tag(&"arma_da_fuoco") else BARELY_KNOWS


## `owner` usa quel tipo di oggetto nelle sue giornate: lo raccoglie, lo consuma, lo
## tiene in mano in un'attività, gli serve per un obiettivo, o gli piace.
static func uses(owner: NpcMind, item_id: StringName) -> bool:
	for a: NpcAction in owner.actions:
		if a != null and (a.pick_up_item == item_id or a.consumes_item == item_id or ActivityProps.for_action(a) == item_id):
			return true
	return owner.personality != null and owner.personality.likes.has(item_id)


## Il padrone riconosce come sua proprio QUESTA cosa? Per i comuni è un tiro fatto una
## volta per oggetto (sempre lo stesso: o la conosce o no).
static func owner_knows(owner: NpcMind, item: ItemInstance) -> bool:
	return _roll(owner.npc_id, item.uid) < attachment(owner, item.definition)


## `mind` sa che a `owner_id` è sparita della roba (di quel tipo, se è il padrone).
static func knows_of_theft(mind: NpcMind, owner_id: StringName, item_id: StringName = &"") -> bool:
	for m: Memory in mind.memory.memories:
		if m.verb == &"stole_from" and m.object == owner_id:
			return true
		if m.verb == &"missing_item" and mind.npc_id == owner_id and (item_id == &"" or m.object == item_id):
			return true
	return false


## `asker` capisce di chi è `item` vedendolo addosso a un altro?
static func recognises(asker: NpcMind, item: ItemInstance) -> bool:
	if item == null or item.owner_id == &"":
		return false
	var owns := item.owner_id == asker.npc_id
	if knows_of_theft(asker, item.owner_id, item.item_id):
		return true
	match kind(item.definition):
		Kind.UNIQUE:
			return true
		Kind.ANONYMOUS:
			return false
	if owns:
		return owner_knows(asker, item)
	# di un altro: solo se lo conosce bene, e non sempre
	return asker.regard_for(item.owner_id) >= KNOWS_OWNER_WELL and _roll(asker.npc_id, item.uid) < OTHERS_RECOGNISE


## Il padrone, tornato a casa, si accorge che `item_id` (uid `uid`) non c'è più?
static func notices_missing(owner: NpcMind, def: ItemDefinition, uid: int) -> bool:
	match kind(def):
		Kind.UNIQUE:
			return true
		Kind.ANONYMOUS:
			return _roll(owner.npc_id, uid) < NOTICES_ANONYMOUS
	return _roll(owner.npc_id, uid) < attachment(owner, def)


## Un numero 0..1 sempre uguale per quella persona e quell'oggetto.
static func _roll(who: StringName, uid: int) -> float:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("%s|%d" % [who, uid])
	return dice.randf()
