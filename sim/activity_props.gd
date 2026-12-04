class_name ActivityProps
extends RefCounted
## Gli oggetti di scena delle attività: cosa ha in mano (o in grembo) un NPC mentre
## fa un'attività, perché l'animazione non mimi un oggetto che non c'è (Giulia che
## batte sui tasti nell'aria). Ogni attività ha un luogo, una postazione, un'animazione
## e, se serve, un oggetto (scheda 05_vita_npc.md, idea 3).
##
## È solo un'immagine: non sta nell'inventario, non si ruba e non si posa. Un oggetto
## vero che il personaggio impugna resta suo e torna a vedersi finita l'attività.
## Qui c'è solo la regola (quale oggetto per quale attività); come si vede e dove si
## aggancia lo dice actors/character/prop_models.gd.

## Valore di NpcAction.prop per dire "niente in mano", anche se l'animazione ne avrebbe uno.
const NONE := &"nessuno"

## L'oggetto di scena di ogni animazione che ne vuole uno (la posa è fatta attorno all'oggetto).
const BY_ANIMATION := {
	&"portatile": &"portatile",
	&"fotografare": &"macchina_fotografica",
	&"leggere": &"breviario",
	&"zappare": &"zappa",
	&"spaccare_legna": &"accetta",
	&"intagliare": &"coltello_e_ciocco",
	&"cucinare": &"mestolo",
	&"servire": &"bottiglia_e_bicchiere",
	&"giocare_carte": &"carte",
	&"mangiare_seduto": &"forchetta",
	&"mangiare": &"panino",
	&"bere_seduto": &"bicchiere",
	&"mungere": &"secchio",
	&"fumare": &"sigaretta",  # la pipa o la canna le sceglie l'azione con NpcAction.prop
}

## Le animazioni che si fanno a mani vuote, per scelta: niente oggetto e va bene così.
## Un'animazione nuova usata da un'attività va messa qui o in BY_ANIMATION
## (lo controlla tests/unit/test_activity_props.gd).
const BARE: Array[StringName] = [
	&"dormire", &"bere", &"lavarsi", &"seduto", &"seduto_panca", &"parlare",
	&"guardarsi_intorno", &"pregare", &"celebrare", &"suonare_campana", &"salutare",
	&"chiamare_aiuto", &"accovacciato", &"estirpare", &"armeggiare", &"orinare",
	# a un tavolo: l'oggetto (il portatile di Giulia, il quaderno) è già sul mobile
	&"scrivere",
]

## Postazioni il cui mobile ha già l'oggetto: lì non se ne aggiunge un secondo in mano
## (il treppiede ha la sua macchina fotografica, la campana la sua corda).
const STATION_PROVIDES: Array[StringName] = [&"fotografare", &"campana", &"scrivere"]


## L'oggetto di scena dell'azione (&"" = niente): quello scelto dall'azione
## (NpcAction.prop), altrimenti quello della sua animazione, a meno che la
## postazione non ce l'abbia già.
static func for_action(action: NpcAction) -> StringName:
	if action == null:
		return &""
	if action.prop == NONE:
		return &""
	if action.prop != &"":
		return action.prop
	if STATION_PROVIDES.has(action.station):
		return &""
	return BY_ANIMATION.get(action.animation, &"")


## Vero se per questa animazione si è già deciso se serve un oggetto.
static func is_known_animation(animation: StringName) -> bool:
	return animation == &"" or BY_ANIMATION.has(animation) or BARE.has(animation)
