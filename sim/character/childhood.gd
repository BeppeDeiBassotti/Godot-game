class_name Childhood
extends RefCounted
## I bambini del paese (scheda 14, N2): chi è un bambino, quanto è piccolo, e cosa
## succede se qualcuno lo picchia (logica pura). Un bambino **non si può ferire**: il
## colpo non fa danno (lo decide il corpo con `Character.unharmable`), ma il bambino
## scappa da un genitore, chi vede si arrabbia più che per un adulto, e il paese lo
## racconta come un'aggressione grave. Un bambino non si innamora e non piace a
## nessuno in quel senso (Bonds.chemistry), e i suoi non sono mai una cotta.

## Sotto questa età si è bambini.
const CHILD_AGE := 14
## Statura del corpo (scala del CharacterModel): a 6 anni e a 13.
const SCALE_YOUNG := 0.6
const SCALE_OLD := 0.85
const AGE_YOUNG := 6
## Il fatto "ha picchiato un bambino" pesa quasi come averlo ammazzato (Assault.HIT_WEIGHT
## è −55 per un adulto).
const HIT_WEIGHT := -90.0
## Quanto si guasta il rapporto con chi l'ha picchiato: lui, e chi l'ha visto.
const HIT_AFFECTION := -60.0
const HIT_TRUST := -60.0
const WITNESS_AFFECTION := -45.0
const WITNESS_TRUST := -40.0
## I genitori che lo vedono: affetto e fiducia persi in più.
const PARENT_AFFECTION := -30.0
## Fin dove corre a cercare un genitore (metri).
const PARENT_REACH := 80.0
## Ruoli di famiglia (NpcDefinition.family: altro_id -> ruolo che l'altro ha per lui).
const PARENTS: Array[StringName] = [&"padre", &"madre"]
const CHILDREN: Array[StringName] = [&"figlio", &"figlia"]
const SPOUSES: Array[StringName] = [&"marito", &"moglie"]
## Come si dice "è mio…" per ogni ruolo.
const MINE := {
	&"moglie": "mia moglie", &"marito": "mio marito", &"padre": "mio padre",
	&"madre": "mia madre", &"figlio": "mio figlio", &"figlia": "mia figlia",
}


static func is_child_age(age: int) -> bool:
	return age > 0 and age < CHILD_AGE


static func is_child(mind: NpcMind) -> bool:
	return mind != null and is_child_age(mind.age)


## La scala del corpo per questa età (1 per un adulto): cresce piano da 6 a 13 anni.
static func body_scale(age: int) -> float:
	if not is_child_age(age):
		return 1.0
	var t := clampf(float(age - AGE_YOUNG) / float(CHILD_AGE - 1 - AGE_YOUNG), 0.0, 1.0)
	return lerpf(SCALE_YOUNG, SCALE_OLD, t)


## "mia moglie", "mio figlio"… (il ruolo com'è se non lo conosce).
static func mine(role: StringName) -> String:
	return String(MINE.get(role, "della mia famiglia"))


## I genitori di `mind` (dalla famiglia), nell'ordine della scheda.
static func parents_of(mind: NpcMind) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in mind.family:
		if mind.family[id] in PARENTS:
			out.append(id)
	return out


## Vero se `a` e `b` sono della stessa famiglia (per uno dei due, l'altro ha un ruolo).
static func are_family(a: NpcMind, b_id: StringName) -> bool:
	return a != null and a.family.has(b_id)


## Da chi corre il bambino: il genitore più vicino tra `parents` (id -> posizione),
## entro PARENT_REACH metri. Vector3.INF se nessuno è a portata (allora scappa e basta).
static func flee_target(child_pos: Vector3, parents: Dictionary) -> Vector3:
	var best := Vector3.INF
	var best_d := PARENT_REACH
	for id: StringName in parents:
		var p: Vector3 = parents[id]
		var d := child_pos.distance_to(p)
		if d < best_d:
			best_d = d
			best = p
	return best


## Il bambino è stato colpito da `attacker_id`: ha paura e scappa, sempre.
static func on_hit(child: NpcMind, attacker_id: StringName) -> Hostility.Level:
	var rel := child.relationship_with(attacker_id)
	if not rel.has_tag(Assault.TAG):
		rel.adjust_lasting(HIT_AFFECTION, HIT_TRUST)
		rel.add_tag(Assault.TAG)
	child.awareness_of(attacker_id).alert(1.0)
	Assault.set_level(rel, Hostility.Level.FLEEING)
	return rel.hostility as Hostility.Level


## `witness` ha visto `attacker_id` picchiare il bambino `child_id`. Un altro bambino
## scappa; un adulto lo prende molto peggio che con un grande: chi ha coraggio lo
## affronta (un genitore sempre), chi non ne ha scappa.
static func on_witness(witness: NpcMind, attacker_id: StringName, child_id: StringName, gun: bool) -> Hostility.Level:
	var rel := witness.relationship_with(attacker_id)
	if not rel.has_tag(Assault.TAG):
		rel.adjust_lasting(WITNESS_AFFECTION, WITNESS_TRUST)
		rel.add_tag(Assault.TAG)
	var parent: bool = witness.family.get(child_id, &"") in CHILDREN  # è suo figlio
	if parent:
		rel.adjust_lasting(PARENT_AFFECTION, PARENT_AFFECTION)
	witness.awareness_of(attacker_id).alert(1.0)
	var level := Hostility.Level.FLEEING
	if not is_child(witness):
		var c := Assault.courage(witness.personality, witness.regard_for(attacker_id), witness.agent.condition.health, gun, Assault.is_armed(witness))
		if parent or c >= Assault.FIGHT_AT:
			level = Hostility.Level.ATTACKING
		elif c >= Assault.FLEE_BELOW:
			level = Hostility.Level.HOSTILE
	Assault.set_level(rel, level)
	return rel.hostility as Hostility.Level
