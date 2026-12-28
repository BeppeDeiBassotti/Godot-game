class_name HouseLook
extends Node3D
## L'aspetto della casa della zia secondo i lavori fatti (scheda 21, passo C4). Sta sul
## modello casa_giocatore_lavori.glb (tools/modelli/casa_zia.py), che ha un nodo per ogni
## versione di ogni pezzo: "<lavoro>_prima" si vede finché il lavoro non è finito,
## "<lavoro>_dopo" da quando lo è. Non tiene stato: legge WorldState.house. Con la stufa
## accesa fuma anche il camino. Messo da tools/modelli/genera_paese.py dentro la casa.

const CHECK_SECONDS := 1.0

## Da dove esce il fumo, in coordinate della casa.
@export var chimney := Vector3.ZERO
## La stufa di casa in WorldState.fixtures.
@export var stove_id: StringName = &""

var _smoke: CPUParticles3D
var _wait := 0.0


func _ready() -> void:
	_smoke = PixelFx.chimney(self)
	_smoke.position = chimney
	WorldState.house_job_done.connect(func(_job: StringName) -> void: refresh())
	WorldState.loaded.connect(refresh)
	refresh()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = CHECK_SECONDS
	_smoke.emitting = WorldState.fixtures.is_lit(stove_id, GameClock.time.total_hours)


## Mostra di ogni pezzo la versione giusta.
func refresh() -> void:
	for piece in get_children():
		var part := piece as MeshInstance3D
		if part != null:
			part.visible = HouseComfort.shows(part.name, WorldState.house)
