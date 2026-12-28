class_name CornerShade
extends RefCounted
## L'ombra negli angoli in tempo reale (SSAO): scurisce gli incavi di tutto quello che si
## vede, anche persone e oggetti che si muovono. Costa fotogrammi, quindi parte spenta: si
## accende da Esc, Gameplay. È una preferenza di chi gioca, non della partita: sta in
## WorldState.GAME_SETTINGS_PATH, non nel salvataggio.

const SECTION := "grafica"
const KEY := "ombra_angoli"
## Quanto lontano un oggetto fa ombra a un altro, in metri.
const RADIUS := 1.0
const INTENSITY := 3.5
const POWER := 1.5
## Quota che scurisce anche la luce diretta: poca, se no il sole sembra sporco.
const LIGHT_AFFECT := 0.2


static func is_enabled() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(WorldState.GAME_SETTINGS_PATH) != OK:
		return false
	return bool(cfg.get_value(SECTION, KEY, false))


## Accende o spegne, lo ricorda per le prossime partite e lo applica a `env` (può mancare).
static func set_enabled(on: bool, env: Environment) -> void:
	var cfg := ConfigFile.new()
	cfg.load(WorldState.GAME_SETTINGS_PATH)
	cfg.set_value(SECTION, KEY, on)
	cfg.save(WorldState.GAME_SETTINGS_PATH)
	apply(env, on)


static func apply(env: Environment, on: bool) -> void:
	if env == null:
		return
	env.ssao_enabled = on
	env.ssao_radius = RADIUS
	env.ssao_intensity = INTENSITY
	env.ssao_power = POWER
	env.ssao_light_affect = LIGHT_AFFECT
