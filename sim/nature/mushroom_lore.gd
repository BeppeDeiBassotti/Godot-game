class_name MushroomLore
extends RefCounted
## Il giocatore non conosce i funghi: finché non ha sfogliato la "Guida ai funghi" (il
## libro della biblioteca del municipio) ogni fungo è "Fungo sconosciuto", senza nome
## né descrizione. Basta averla presa in mano una volta: PlayerKnowledge impara
## "oggetto_guida_funghi" quando un oggetto entra nell'inventario (Player._learn_items),
## e da lì i nomi veri restano. Solo come li vede il giocatore: gli abitanti i funghi
## li conoscono già. Vedi docs/sistemi/missioni.md.

const GUIDE_ITEM := &"guida_funghi"
## Il fatto di PlayerKnowledge che vuol dire "ha sfogliato la guida".
const GUIDE_FACT := &"oggetto_guida_funghi"
const MUSHROOM_TAG := &"fungo"
const UNKNOWN_NAME := "Fungo sconosciuto"
const UNKNOWN_TEXT := "Un fungo. Senza una guida non sai dire quale sia, né se si mangia."


## Il giocatore riconosce i funghi (ha sfogliato la guida).
static func recognises(knowledge: PlayerKnowledge) -> bool:
	return knowledge == null or knowledge.knows(GUIDE_FACT)


static func is_mushroom(def: ItemDefinition) -> bool:
	return def != null and def.has_tag(MUSHROOM_TAG)


## Il nome che vede il giocatore.
static func shown_name(def: ItemDefinition, knowledge: PlayerKnowledge) -> String:
	if def == null:
		return "?"
	if is_mushroom(def) and not recognises(knowledge):
		return UNKNOWN_NAME
	return def.display_name


## La descrizione che vede il giocatore.
static func shown_text(def: ItemDefinition, knowledge: PlayerKnowledge) -> String:
	if def == null:
		return ""
	if is_mushroom(def) and not recognises(knowledge):
		return UNKNOWN_TEXT
	return def.description
