class_name FirstAid
extends RefCounted
## Medicarsi da sé con le cose della cassetta (bende, stecca): logica pura. Le usa il
## giocatore col clic (PlayerHands); le ferite stanno in Wounds. Un oggetto che non serve
## a niente in quel momento non si consuma.

const BANDAGES := &"bende"
const SPLINT := &"stecca"


## È una medicina che si usa su di sé?
static func is_medicine(item_id: StringName) -> bool:
	return item_id == BANDAGES or item_id == SPLINT


## Usa `item_id` su `cond`. Restituisce [usato: bool, frase per il giocatore: String].
static func apply(cond: AgentCondition, item_id: StringName) -> Array:
	if cond == null or cond.is_dead():
		return [false, ""]
	match item_id:
		BANDAGES:
			if not cond.wounds.bandage():
				return [false, "Non perdi sangue: le bende tienile per quando servono."]
			cond.health = minf(100.0, cond.health + Wounds.BANDAGE_HEAL)
			return [true, "Ti fasci stretto. Il sangue si ferma."]
		SPLINT:
			var could_stand := cond.wounds.can_stand()
			if not cond.wounds.splint():
				return [false, "Non hai niente di rotto da steccare."]
			return [true, "Leghi la stecca. Zoppicando, ti rimetti in piedi." if not could_stand else "Leghi la stecca al braccio. %s" % ("Per usarlo dovrà guarire." if cond.wounds.harsh else "Fa meno male.")]
	return [false, ""]
