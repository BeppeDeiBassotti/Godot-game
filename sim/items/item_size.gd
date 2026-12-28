class_name ItemSize
extends RefCounted
## Quanto è grande un oggetto e cosa ne segue: quanti ne stanno in una casella
## dell'inventario (le pile) e come si porta (in tasca, solo spostandolo, o fisso).
## Logica pura: niente nodi.
##
## - Il volume è quello della scatola che contiene il modello, in litri
##   (`ItemDefinition.volume`, scritto dai generatori in tools/modelli/). Se manca si
##   stima dal peso.
## - In una casella ci stanno CELL_LITRES litri: gli oggetti piccoli si impilano a 1, 2,
##   4 o 8 per casella (potenze di due, come il volume che cresce col cubo del lato).
##   Una mela (0,6 l) fa pile da 8, un porcino da 4, una bottiglia da 2, una pagnotta 1.
## - Non si impilano mai gli attrezzi, le armi (tranne le granate), gli zaini e le cose
##   ingombranti: ognuno ha la sua usura, i suoi colpi, il suo posto in mano.
## - Si impilano solo oggetti dello stesso tipo e dello stesso padrone: la mela rubata a
##   Ernesto non si confonde con le tue.
## - Classi per il mondo (`classify`): fino a POCKET_LITRES e POCKET_KG si mette in tasca;
##   oltre, fino a GrabRules.MAX_WEIGHT kg e FIXED_LITRES, si sposta solo afferrandolo
##   (ingombrante: sedie, casse, il ceppo); oltre ancora è fisso, parte del modello
##   dell'edificio (armadi, letti, panche).

## Litri che stanno in una casella.
const CELL_LITRES := 6.0
## Pila più alta.
const MAX_STACK := 8
## Fin qui (litri e kg) un oggetto va in tasca.
const POCKET_LITRES := 40.0
const POCKET_KG := 15.0
## Oltre questi litri (o oltre GrabRules.MAX_WEIGHT kg) non si sposta: è fisso.
const FIXED_LITRES := 400.0
## Densità usata per stimare il volume dal peso quando manca (kg per litro).
const GUESS_DENSITY := 0.6

## Le tre classi del mondo.
const POCKET := &"tasca"
const BULKY := &"ingombrante"
const FIXED := &"fisso"

## Con uno di questi tag ogni oggetto sta da solo nella sua casella.
const LONE_TAGS: Array[StringName] = [&"arma_bianca", &"arma_da_fuoco", &"attrezzo", &"zaino", &"mobile"]
## …salvo questi, che si impilano anche se sono armi (le granate).
const STACK_ANYWAY_TAGS: Array[StringName] = [&"esplosivo"]


## Volume in litri: quello scritto nel tipo, o una stima dal peso.
static func volume(def: ItemDefinition) -> float:
	if def == null:
		return 0.0
	return def.volume if def.volume > 0.0 else def.weight / GUESS_DENSITY


## Quanti oggetti di questo tipo stanno in una casella (1, 2, 4 o 8).
static func stack_max(def: ItemDefinition) -> int:
	if def == null or def.is_bulky() or def.is_backpack():
		return 1
	var anyway := false
	for tag in STACK_ANYWAY_TAGS:
		anyway = anyway or def.has_tag(tag)
	if not anyway:
		for tag in LONE_TAGS:
			if def.has_tag(tag):
				return 1
	var litres := maxf(volume(def), 0.001)
	var fit := int(floor(CELL_LITRES / litres))
	var n := 1
	while n * 2 <= mini(fit, MAX_STACK):
		n *= 2
	return n


## Due oggetti possono stare nella stessa pila? Stesso tipo, stesso padrone, tutti e due
## impilabili e senza uno stato loro (un'arma da fuoco con i suoi colpi resta a parte).
static func stacks_with(a: ItemInstance, b: ItemInstance) -> bool:
	if a == null or b == null or a.definition == null or a.definition != b.definition:
		return false
	if a.owner_id != b.owner_id or a.firearm != null or b.firearm != null:
		return false
	if a.lit_until > 0.0 or b.lit_until > 0.0:  # la candela accesa non sta con le spente
		return false
	if absf(a.condition - b.condition) > 0.5:
		return false
	return stack_max(a.definition) > 1


## Classe del mondo da volume (litri) e peso (kg): POCKET, BULKY o FIXED.
static func classify(litres: float, kg: float) -> StringName:
	if litres > FIXED_LITRES or kg > GrabRules.MAX_WEIGHT:
		return FIXED
	if litres > POCKET_LITRES or kg > POCKET_KG:
		return BULKY
	return POCKET


## La classe che un tipo dovrebbe avere secondo le sue misure.
static func class_of(def: ItemDefinition) -> StringName:
	return classify(volume(def), def.weight) if def != null else POCKET


## Divide gli oggetti in pile, nell'ordine in cui sono: ogni oggetto va nella prima pila
## compatibile non piena, se no ne apre una nuova. Ogni pila occupa una casella.
static func group(items: Array[ItemInstance]) -> Array[Array]:
	var out: Array[Array] = []
	for item in items:
		var placed := false
		for pile: Array in out:
			if pile.size() < stack_max(item.definition) and stacks_with(pile[0], item):
				pile.append(item)
				placed = true
				break
		if not placed:
			out.append([item])
	return out
