class_name FeelParams
extends Resource
## Tutti i valori che decidono il "feeling" dei comandi del giocatore, in un
## unico posto: velocità, scatto e frenata, salto, camera, mouse, tempi dei
## menu. Si ritoccano dall'editor aprendo `res://data/feeling/giocatore.tres`
## (basta cambiare il numero e premere Play, niente codice da toccare).
## Gli NPC non li usano: hanno i loro valori in `actors/npc/npc.tscn`.

const DEFAULT_PATH := "res://data/feeling/giocatore.tres"

@export_group("Velocità (metri al secondo)")
## Camminata normale.
@export var walk_speed := 3.8
## Corsa (Shift).
@export var sprint_speed := 6.4
## Camminata accovacciata (Ctrl).
@export var crouch_speed := 1.9

@export_group("Scatto e frenata")
## Quanto in fretta raggiunge la velocità voluta (più alto = più reattivo).
@export var acceleration := 32.0
## Quanto in fretta si ferma quando lasci i tasti (più alto = si ferma di colpo).
@export var braking := 40.0
## In aria si controlla il movimento a questa frazione (0 = niente, 1 = come a terra).
@export_range(0.0, 1.0) var air_control := 0.45

@export_group("Salto")
## Forza del salto.
@export var jump_velocity := 4.6
## Si può ancora saltare per questi secondi dopo aver lasciato il bordo.
@export var coyote_time := 0.12
## Il salto premuto troppo presto, fino a questi secondi prima di toccare terra, parte lo stesso.
@export var jump_buffer := 0.12
## Quanto si abbassa la visuale all'atterraggio, per ogni m/s di caduta (m).
@export var land_dip_per_speed := 0.012
## Abbassamento massimo all'atterraggio (m).
@export var land_dip_max := 0.14
## Velocità con cui la visuale risale dopo l'atterraggio.
@export var land_recover := 6.0

@export_group("Camera")
## Sensibilità del mouse (radianti per pixel).
@export var mouse_sensitivity := 0.0022
## Altezza degli occhi in piedi e accovacciato (m).
@export var stand_eye_height := 1.6
@export var crouch_eye_height := 1.0
## Velocità con cui ci si abbassa e rialza (m/s).
@export var crouch_transition := 5.0
## Oscillazione della camera camminando: ampiezza verticale (m). 0 = spenta.
@export var bob_amount := 0.035
## Passi per metro percorso: più alto = oscillazione più fitta.
@export var bob_frequency := 0.85
## Campo visivo normale e quando si corre (gradi).
@export var fov := 75.0
@export var sprint_fov := 82.0
## Velocità con cui il campo visivo cambia.
@export var fov_speed := 8.0

@export_group("Interazione e menu")
## Moltiplica la velocità delle azioni (raccogliere, scassinare): più alto = più svelto.
@export var action_speed := 1.8
## Caratteri al secondo con cui compare la battuta di un NPC nei dialoghi.
@export var dialogue_type_speed := 90.0
## Velocità con cui la visuale si gira verso chi ci parla.
@export var face_turn_speed := 8.0


## File con i valori scelti dal giocatore (sovrascrivono quelli di fabbrica).
const USER_PATH := "user://impostazioni_comandi.cfg"

## Valori che si regolano in gioco (pannello F10, pagina Comandi): proprietà, nome, minimo, massimo, passo.
const TWEAKS := [
	{"prop": &"mouse_sensitivity", "label": "Sensibilità mouse", "min": 0.0005, "max": 0.006, "step": 0.0001},
	{"prop": &"walk_speed", "label": "Velocità camminata", "min": 1.5, "max": 8.0, "step": 0.1},
	{"prop": &"sprint_speed", "label": "Velocità corsa", "min": 3.0, "max": 12.0, "step": 0.1},
	{"prop": &"crouch_speed", "label": "Velocità accovacciato", "min": 0.5, "max": 4.0, "step": 0.1},
	{"prop": &"acceleration", "label": "Scatto", "min": 5.0, "max": 80.0, "step": 1.0},
	{"prop": &"braking", "label": "Frenata", "min": 5.0, "max": 100.0, "step": 1.0},
	{"prop": &"air_control", "label": "Controllo in aria", "min": 0.0, "max": 1.0, "step": 0.05},
	{"prop": &"jump_velocity", "label": "Forza del salto", "min": 2.0, "max": 8.0, "step": 0.1},
	{"prop": &"coyote_time", "label": "Tolleranza salto dal bordo (s)", "min": 0.0, "max": 0.3, "step": 0.01},
	{"prop": &"jump_buffer", "label": "Salto anticipato (s)", "min": 0.0, "max": 0.3, "step": 0.01},
	{"prop": &"land_dip_max", "label": "Colpo all'atterraggio", "min": 0.0, "max": 0.3, "step": 0.01},
	{"prop": &"bob_amount", "label": "Oscillazione camera", "min": 0.0, "max": 0.1, "step": 0.005},
	{"prop": &"fov", "label": "Campo visivo", "min": 60.0, "max": 110.0, "step": 1.0},
	{"prop": &"sprint_fov", "label": "Campo visivo in corsa", "min": 60.0, "max": 120.0, "step": 1.0},
	{"prop": &"action_speed", "label": "Velocità delle azioni", "min": 0.5, "max": 3.0, "step": 0.1},
	{"prop": &"dialogue_type_speed", "label": "Velocità testo dialoghi", "min": 20.0, "max": 300.0, "step": 5.0},
]


## I valori di fabbrica (data/feeling/giocatore.tres) con sopra quelli salvati dal giocatore.
## Restituisce sempre una copia: la risorsa condivisa non si modifica a runtime.
static func load_default(user_path := USER_PATH) -> FeelParams:
	var p := factory()
	var cfg := ConfigFile.new()
	if cfg.load(user_path) == OK and cfg.has_section("comandi"):
		var d := {}
		for key in cfg.get_section_keys("comandi"):
			d[key] = cfg.get_value("comandi", key)
		p.from_dict(d)
	return p


## Solo i valori di fabbrica, come nel file .tres.
static func factory() -> FeelParams:
	return (load(DEFAULT_PATH) as FeelParams).duplicate() as FeelParams


## I valori regolabili in gioco, come dizionario (nome -> numero).
func to_dict() -> Dictionary:
	var out := {}
	for t: Dictionary in TWEAKS:
		out[String(t["prop"])] = get(t["prop"])
	return out


## Legge valori salvati: ignora nomi sconosciuti e valori non numerici, e li tiene entro i limiti.
func from_dict(d: Dictionary) -> void:
	for t: Dictionary in TWEAKS:
		var key := String(t["prop"])
		if d.has(key) and (d[key] is float or d[key] is int):
			set(t["prop"], clampf(float(d[key]), float(t["min"]), float(t["max"])))


## Riporta ai valori di fabbrica i valori regolabili.
func reset_to_factory() -> void:
	from_dict(factory().to_dict())


## Salva i valori correnti come predefiniti del giocatore.
func save_as_user_default(user_path := USER_PATH) -> void:
	var cfg := ConfigFile.new()
	var d := to_dict()
	for key: String in d:
		cfg.set_value("comandi", key, d[key])
	cfg.save(user_path)
