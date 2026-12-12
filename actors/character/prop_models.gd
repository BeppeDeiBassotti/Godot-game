class_name PropModels
extends RefCounted
## Come si vedono gli oggetti di scena delle attività (sim/activity_props.gd sceglie
## quale): per ognuno i pezzi, con il modello, il punto d'aggancio del corpo
## (CharacterModel.SOCKETS) e come sta lì (posizione in metri, rotazione in gradi).
## I modelli sono generati da tools/modelli/genera_oggetti.py.
##
## Assi dei punti d'aggancio delle mani (Presa, PresaL): −Y va verso le dita, −Z
## è il palmo... cioè il davanti del braccio quando pende lungo il fianco.
## Il grembo è il bacino: −Z davanti, +Y in alto.

const DIR := "res://assets/modelli/attivita/"
const OGGETTI := "res://assets/modelli/oggetti/"

const PIECES := {
	&"portatile": [{"socket": &"grembo", "model": DIR + "portatile.glb", "pos": Vector3(0, 0.05, -0.31), "rot": Vector3(-4, 0, 0)}],
	&"macchina_fotografica": [{"socket": &"mano_principale", "model": DIR + "macchina_fotografica.glb", "pos": Vector3(-0.18, 0.05, -0.02), "rot": Vector3(180, 0, 0)}],
	&"breviario": [{"socket": &"mano_secondaria", "model": DIR + "breviario.glb", "pos": Vector3(0.13, 0.02, -0.04), "rot": Vector3(-90, 0, 0)}],
	# Attrezzi a due mani: il manico passa nel pugno e punta dove punta il pollice (−Z),
	# la lama verso +X (il colpo cala da quella parte); la mano sinistra la mette sul manico l'animazione
	# (tools/build_character_model.gd, _tool_keys). Se cambi questi numeri, rigenera le animazioni.
	&"zappa": [{"socket": &"mano_principale", "model": DIR + "zappa.glb", "pos": Vector3(0, 0, -0.02), "rot": Vector3(-90, 0, 0)}],
	# spaccare la legna: per il paese è l'accetta di Ernesto (ActivityProps), a vedersi è
	# la scure da spacco a manico lungo, a due mani
	&"accetta": [{"socket": &"mano_principale", "model": DIR + "scure.glb", "pos": Vector3(0, 0, 0), "rot": Vector3(-90, 0, 0)}],
	&"coltello_e_ciocco": [
		{"socket": &"mano_principale", "model": OGGETTI + "coltello.glb", "pos": Vector3(0, 0, 0.02), "rot": Vector3(-90, 0, 0)},
		{"socket": &"mano_secondaria", "model": DIR + "ciocco.glb", "pos": Vector3(0, 0, -0.02), "rot": Vector3(0, 0, 0)},
	],
	&"mestolo": [{"socket": &"mano_principale", "model": DIR + "mestolo.glb", "pos": Vector3(0, 0.02, 0), "rot": Vector3(90, 0, 0)}],
	&"bottiglia_e_bicchiere": [
		{"socket": &"mano_principale", "model": DIR + "bottiglia.glb", "pos": Vector3(0, 0, -0.02), "rot": Vector3(-90, 0, 0)},
		{"socket": &"mano_secondaria", "model": DIR + "bicchiere.glb", "pos": Vector3(0, 0.02, -0.03), "rot": Vector3(-90, 0, 0)},
	],
	&"carte": [{"socket": &"mano_secondaria", "model": DIR + "carte.glb", "pos": Vector3(0.02, -0.03, -0.04), "rot": Vector3(180, 0, 0)}],
	&"forchetta": [{"socket": &"mano_principale", "model": DIR + "forchetta.glb", "pos": Vector3(0, 0.04, 0), "rot": Vector3(180, 0, 0)}],
	&"panino": [{"socket": &"mano_principale", "model": DIR + "panino.glb", "pos": Vector3(0, 0, -0.02), "rot": Vector3(0, 0, 0)}],
	&"bicchiere": [{"socket": &"mano_principale", "model": DIR + "bicchiere.glb", "pos": Vector3(0, 0.02, -0.03), "rot": Vector3(-90, 0, 0)}],
	&"sigaretta": [{"socket": &"mano_principale", "model": DIR + "sigaretta.glb", "pos": Vector3(0, -0.06, -0.02), "rot": Vector3(0, 90, 0)}],
	&"canna": [{"socket": &"mano_principale", "model": DIR + "canna.glb", "pos": Vector3(0, -0.06, -0.02), "rot": Vector3(0, 90, 0)}],
	&"pipa": [{"socket": &"mano_principale", "model": DIR + "pipa.glb", "pos": Vector3(0, -0.04, -0.03), "rot": Vector3(180, 0, 0)}],
	&"secchio": [{"socket": &"grembo", "model": OGGETTI + "secchio.glb", "pos": Vector3(0, -0.04, -0.4), "rot": Vector3(0, 0, 0)}],
}


## I pezzi di un oggetto di scena (vuoto se non esiste).
static func pieces(prop: StringName) -> Array:
	return PIECES.get(prop, [])


## Dove sta il pezzo rispetto al suo punto d'aggancio.
static func transform_of(piece: Dictionary) -> Transform3D:
	var r: Vector3 = piece.get("rot", Vector3.ZERO)
	var basis := Basis.from_euler(Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z)))
	return Transform3D(basis, piece.get("pos", Vector3.ZERO))
