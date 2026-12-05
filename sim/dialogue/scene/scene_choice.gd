class_name SceneChoice
extends Resource
## Una riga che il giocatore può scegliere dentro una scena scritta a mano (scheda 19).
## Porta a un altro momento della scena (`to`). Può essere una PROVA (inganna,
## intimidisci, convinci): allora ha la percentuale a destra come ogni altra riga del
## gioco (Persuasion, scheda 18), e se non riesce porta a `to_fail`.

## I tipi di prova, con i nomi di Persuasion.Kind.
const DECEIVE := &"DECEIVE"
const INTIMIDATE := &"INTIMIDATE"
const CONVINCE := &"CONVINCE"
const CHECKS: Array[StringName] = [DECEIVE, INTIMIDATE, CONVINCE]

## Cosa dice il giocatore.
@export_multiline var text: String
## Il momento a cui porta.
@export var to: StringName
## La riga compare solo se valgono tutte.
@export var gates: Array[SceneGate] = []
## Se non vale, la riga si vede lo stesso ma spenta, con il motivo: il giocatore capisce
## che c'era un'altra strada ("Ti serve una prova").
@export var locked_hint: String = ""
## &"" = nessuna prova; altrimenti DECEIVE, INTIMIDATE o CONVINCE.
@export var check: StringName = &""
## La riuscita di partenza, 0..1, prima dei fattori.
@export var chance: float = 0.5
## I fattori: ogni condizione che vale aggiunge il suo `bonus` e mostra la sua `label`.
@export var factors: Array[SceneGate] = []
## Dove porta se la prova non riesce.
@export var to_fail: StringName = &""
## Conseguenze della scelta in sé (anche solo averlo detto pesa), riuscita o no.
@export var effects: Array[SceneEffect] = []


static func make(line: String, to_beat: StringName) -> SceneChoice:
	var c := SceneChoice.new()
	c.text = line
	c.to = to_beat
	return c


## La rende una prova: tipo, riuscita di partenza, dove porta se fallisce.
func tested(kind: StringName, base: float, fail_beat: StringName) -> SceneChoice:
	check = kind
	chance = base
	to_fail = fail_beat
	return self


func is_check() -> bool:
	return check != &""


## La riuscita con questi valori, 0..1 (la mostra e la decide Persuasion).
func chance_with(values: Dictionary) -> float:
	var c := chance
	for f in factors:
		if f != null and f.holds(values):
			c += f.bonus
	return clampf(c, 0.0, 1.0)


## I fattori che pesano adesso, a parole, dal più forte.
func factors_with(values: Dictionary) -> PackedStringArray:
	var held: Array[SceneGate] = []
	for f in factors:
		if f != null and f.label != "" and f.holds(values):
			held.append(f)
	held.sort_custom(func(a: SceneGate, b: SceneGate) -> bool: return absf(a.bonus) > absf(b.bonus))
	var out := PackedStringArray()
	for f in held:
		out.append(f.label)
	return out
