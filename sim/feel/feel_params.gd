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


static func load_default() -> FeelParams:
	return load(DEFAULT_PATH) as FeelParams
