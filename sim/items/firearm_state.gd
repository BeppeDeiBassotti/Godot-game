class_name FirearmState
extends RefCounted
## Stato di un'arma da fuoco: caricatore, scorta, cadenza, ricarica.
## Logica pura: il nodo che la usa (actors/player/hands.gd) chiama tick() ogni frame,
## fire() quando si preme il grilletto e lancia i raggi nelle direzioni restituite.

var data: WeaponData
var magazine := 0
var reserve := 0
var cooldown := 0.0
var reload_left := 0.0


static func create(weapon: WeaponData) -> FirearmState:
	var state := FirearmState.new()
	state.data = weapon
	state.magazine = weapon.magazine_size
	state.reserve = weapon.start_reserve
	return state


func is_reloading() -> bool:
	return reload_left > 0.0


func can_fire() -> bool:
	return cooldown <= 0.0 and not is_reloading() and magazine > 0


## Spara un colpo. Restituisce le direzioni dei pallini nello spazio della canna
## (−Z avanti), già disperse nel cono; vuoto se ora non si può sparare.
## `spread_deg` < 0 = quella dell'arma da ferma, senza mirare.
func fire(rng: RandomNumberGenerator, spread_deg := -1.0) -> Array[Vector3]:
	var dirs: Array[Vector3] = []
	if not can_fire():
		return dirs
	magazine -= 1
	cooldown = data.fire_interval
	var spread := deg_to_rad(data.spread_deg if spread_deg < 0.0 else spread_deg)
	for i in maxi(1, data.pellets):
		# sqrt: i pallini si distribuiscono uniformi sull'area del cono, non ammassati al centro
		var angle := spread * sqrt(rng.randf())
		var around := rng.randf() * TAU
		dirs.append(Vector3(sin(angle) * cos(around), sin(angle) * sin(around), -cos(angle)))
	return dirs


## Comincia a ricaricare. false se non serve o se non ci sono colpi di scorta.
func start_reload() -> bool:
	if is_reloading() or magazine >= data.magazine_size or reserve <= 0:
		return false
	reload_left = data.reload_time
	return true


func tick(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	if not is_reloading():
		return
	reload_left -= delta
	if reload_left <= 0.0:
		reload_left = 0.0
		var moved := mini(data.magazine_size - magazine, reserve)
		magazine += moved
		reserve -= moved


func add_ammo(amount: int) -> void:
	reserve += amount


## Per il salvataggio (R8): l'arma si ritrova con gli stessi colpi.
func to_dict() -> Dictionary:
	return {"magazine": magazine, "reserve": reserve}


static func from_dict(weapon: WeaponData, d: Dictionary) -> FirearmState:
	var state := create(weapon)
	state.magazine = clampi(int(d.get("magazine", weapon.magazine_size)), 0, weapon.magazine_size)
	state.reserve = maxi(0, int(d.get("reserve", weapon.start_reserve)))
	return state


## Testo breve per l'interfaccia, es. "7 / 16" o "ricarica...".
func ammo_text() -> String:
	if is_reloading():
		return "ricarica..."
	return "%d / %d" % [magazine, reserve]
