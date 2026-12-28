class_name ClueShapes
extends RefCounted
## I modelli degli indizi da esaminare (world/indizio.gd): una forma per tipo di cosa
## (una lettera, una lattina piena di monete, una giacca appesa…), costruita da codice
## con pezzi chiusi (scatole, cilindri, sfere, anelli): niente piani a spessore zero
## (regola dell'utente, 12/12/2026). L'origine è al centro della base: la cosa poggia lì.
## Quale forma per quale indizio lo dice tools/modelli/indizi_paese.py (OGGETTI).

const PAPER := Color(0.93, 0.9, 0.8)
const PAPER_OLD := Color(0.86, 0.78, 0.6)
const INK := Color(0.16, 0.16, 0.22)
const WOOD := Color(0.47, 0.32, 0.19)
const WOOD_DARK := Color(0.28, 0.18, 0.11)
const TIN := Color(0.62, 0.64, 0.67)
const TIN_DARK := Color(0.42, 0.44, 0.47)
const COPPER := Color(0.75, 0.43, 0.22)
const BRASS := Color(0.82, 0.68, 0.3)
const GOLD := Color(0.95, 0.78, 0.25)
const SILVER := Color(0.8, 0.8, 0.82)
const BANKNOTE := Color(0.55, 0.68, 0.5)
const LEATHER := Color(0.38, 0.22, 0.13)
const RED := Color(0.72, 0.16, 0.14)
const BLACK := Color(0.1, 0.1, 0.11)
const GREEN_GLASS := Color(0.25, 0.45, 0.28)
const CHEESE := Color(0.96, 0.87, 0.55)
const RIND := Color(0.72, 0.55, 0.3)
const PLASTER := Color(0.94, 0.93, 0.9)
const HEMP := Color(0.33, 0.52, 0.24)
const BURLAP := Color(0.66, 0.55, 0.38)
const CARDBOARD := Color(0.7, 0.55, 0.35)
const CLOTH_BLUE := Color(0.2, 0.26, 0.42)
const EARTH := Color(0.36, 0.26, 0.17)
const LEAF := Color(0.3, 0.55, 0.22)
const CRYSTAL := Color(0.45, 0.75, 1.0)

## Tutte le forme che si sanno fare (il test controlla che OGGETTI usi solo queste).
const SHAPES: Array[StringName] = [
	&"foglio", &"fogli", &"lettera", &"lettere", &"documento", &"foto", &"cornice",
	&"quaderno", &"quaderni", &"registro", &"libro", &"libri", &"rivista", &"cartella",
	&"lattina_monete", &"latta", &"busta_soldi", &"sacchetto", &"bustina", &"sacco",
	&"chiave", &"timbro", &"cristallo", &"giacca", &"alambicco", &"tino", &"bottiglie",
	&"cassetta", &"cilindro", &"carte", &"moka", &"pastiglie", &"scatoloni",
	&"scatola_cucito", &"bara", &"collari", &"cartello", &"cartacce", &"gesso", &"mano",
	&"canapa", &"toma", &"croste", &"fede", &"matite", &"disegni",
]

## Le cose che stanno per terra anche dentro casa (non si cercano un mobile): un alambicco,
## una bara, un tino, una giacca sull'attaccapanni, un cristallo caduto, carte sotto il letto…
const FLOOR_SHAPES: Array[StringName] = [
	&"giacca", &"alambicco", &"tino", &"bara", &"scatoloni", &"sacco", &"canapa", &"cartello",
	&"fede", &"cristallo", &"cartacce", &"croste", &"toma",
]


## Il modello di una forma (un Node3D con i pezzi). Una forma sconosciuta = un foglio.
static func build(shape: StringName) -> Node3D:
	var root := Node3D.new()
	root.name = "Modello"
	var b := _Builder.new(root)
	match shape:
		&"foglio": _sheet(b, Vector3.ZERO, 0.0, PAPER, 3)
		&"fogli": _sheets(b)
		&"lettera": _letter(b, Vector3.ZERO, 0.0)
		&"lettere": _letters(b)
		&"documento": _document(b)
		&"foto": _photo(b, Vector3.ZERO, 0.0)
		&"cornice": _frame(b)
		&"quaderno": _notebook(b, Vector3.ZERO, 0.0, BLACK)
		&"quaderni":
			_notebook(b, Vector3.ZERO, 0.0, BLACK)
			_notebook(b, Vector3(0.0, 0.022, 0.0), 0.25, Color(0.2, 0.3, 0.5))
		&"registro": _ledger(b)
		&"libro": _breviary(b)
		&"libri": _books(b)
		&"rivista": _magazine(b)
		&"cartella": _folder(b)
		&"lattina_monete": _coin_can(b)
		&"latta": _tin_box(b)
		&"busta_soldi": _money_envelope(b)
		&"sacchetto": _pouch(b)
		&"bustina": _baggie(b)
		&"sacco": _sack(b)
		&"chiave": _key(b)
		&"timbro": _stamp(b)
		&"cristallo": _crystal(b)
		&"giacca": _coat_stand(b)
		&"alambicco": _still(b)
		&"tino": _vat(b)
		&"bottiglie": _bottles(b)
		&"cassetta": _cash_box(b)
		&"cilindro": _top_hat(b)
		&"carte": _cards(b, Vector3.ZERO)
		&"moka": _moka(b)
		&"pastiglie": _pills(b)
		&"scatoloni": _cartons(b)
		&"scatola_cucito": _sewing_box(b)
		&"bara": _coffin(b)
		&"collari": _collars(b)
		&"cartello": _timetable(b)
		&"cartacce": _wrappers(b)
		&"gesso": _plaster_finger(b)
		&"mano": _plaster_hand(b)
		&"canapa": _hemp(b)
		&"toma": _cheese(b)
		&"croste": _crusts(b)
		&"fede": _ring(b)
		&"matite": _pencils(b)
		&"disegni": _drawings(b)
		_: _sheet(b, Vector3.ZERO, 0.0, PAPER, 3)
	return root


## La scatola che racchiude tutti i pezzi del modello (per la collisione).
static func bounds(model: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for child in model.get_children():
		var mi := child as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var part: AABB = mi.transform * mi.mesh.get_aabb()
		box = part if first else box.merge(part)
		first = false
	return box


# --- le forme -------------------------------------------------------------------

static func _sheet(b: _Builder, at: Vector3, yaw: float, color: Color, lines: int) -> void:
	b.box(Vector3(0.21, 0.006, 0.29), at + Vector3(0, 0.003, 0), color, Vector3(0, yaw, 0))
	for i in lines:
		var z := -0.1 + i * 0.05
		b.box(Vector3(0.15, 0.002, 0.008), at + Vector3(0, 0.007, z).rotated(Vector3.UP, yaw), INK, Vector3(0, yaw, 0))


static func _sheets(b: _Builder) -> void:
	b.box(Vector3(0.22, 0.05, 0.3), Vector3(0, 0.025, 0), PAPER_OLD)
	_sheet(b, Vector3(0.01, 0.05, 0.0), 0.08, PAPER, 5)
	b.box(Vector3(0.24, 0.056, 0.02), Vector3(0, 0.028, 0), RIND)  # lo spago che li tiene


static func _letter(b: _Builder, at: Vector3, yaw: float) -> void:
	b.box(Vector3(0.22, 0.008, 0.11), at + Vector3(0, 0.004, 0), PAPER_OLD, Vector3(0, yaw, 0))
	b.box(Vector3(0.03, 0.003, 0.035), at + Vector3(0.08, 0.009, -0.03).rotated(Vector3.UP, yaw), Color(0.3, 0.45, 0.7), Vector3(0, yaw, 0))
	b.cyl(0.015, 0.015, 0.006, at + Vector3(0, 0.011, 0.02).rotated(Vector3.UP, yaw), RED)


static func _letters(b: _Builder) -> void:
	for i in 4:
		_letter(b, Vector3(0.0, i * 0.009, 0.0), -0.3 + i * 0.2)
	b.box(Vector3(0.02, 0.045, 0.13), Vector3(0, 0.02, 0), RIND)


static func _document(b: _Builder) -> void:
	b.box(Vector3(0.1, 0.008, 0.07), Vector3(0, 0.004, 0), Color(0.72, 0.78, 0.7))
	b.box(Vector3(0.028, 0.003, 0.035), Vector3(-0.028, 0.009, 0), Color(0.5, 0.45, 0.4))
	for i in 3:
		b.box(Vector3(0.04, 0.002, 0.005), Vector3(0.02, 0.009, -0.015 + i * 0.015), INK)


static func _photo(b: _Builder, at: Vector3, yaw: float) -> void:
	b.box(Vector3(0.15, 0.006, 0.105), at + Vector3(0, 0.003, 0), PAPER, Vector3(0, yaw, 0))
	b.box(Vector3(0.13, 0.003, 0.085), at + Vector3(0, 0.0075, 0), Color(0.45, 0.42, 0.38), Vector3(0, yaw, 0))
	b.sphere(0.018, at + Vector3(0, 0.009, -0.01).rotated(Vector3.UP, yaw), Color(0.75, 0.66, 0.55), Vector3(1, 0.15, 1))


static func _frame(b: _Builder) -> void:
	var lean := Vector3(-0.25, 0, 0)
	b.box(Vector3(0.42, 0.32, 0.03), Vector3(0, 0.16, 0), WOOD_DARK, lean)
	b.box(Vector3(0.34, 0.24, 0.034), Vector3(0, 0.162, 0.002), PAPER_OLD, lean)
	b.cyl(0.03, 0.03, 0.04, Vector3(0.1, 0.1, 0.01), RED, 8, Vector3(PI / 2 - 0.25, 0, 0))
	b.box(Vector3(0.2, 0.012, 0.036), Vector3(-0.02, 0.22, 0.004), INK, lean)


static func _notebook(b: _Builder, at: Vector3, yaw: float, cover: Color) -> void:
	b.box(Vector3(0.17, 0.022, 0.24), at + Vector3(0, 0.011, 0), cover, Vector3(0, yaw, 0))
	b.box(Vector3(0.16, 0.024, 0.225), at + Vector3(0.008, 0.011, 0).rotated(Vector3.UP, yaw), PAPER, Vector3(0, yaw, 0))
	b.box(Vector3(0.02, 0.026, 0.24), at + Vector3(-0.08, 0.011, 0).rotated(Vector3.UP, yaw), RED, Vector3(0, yaw, 0))


static func _ledger(b: _Builder) -> void:
	b.box(Vector3(0.3, 0.05, 0.4), Vector3(0, 0.025, 0), Color(0.18, 0.3, 0.22))
	b.box(Vector3(0.285, 0.052, 0.38), Vector3(0.01, 0.025, 0), PAPER_OLD)
	b.box(Vector3(0.04, 0.056, 0.4), Vector3(-0.14, 0.027, 0), LEATHER)
	b.box(Vector3(0.12, 0.004, 0.05), Vector3(0.02, 0.052, -0.1), PAPER)  # l'etichetta


static func _breviary(b: _Builder) -> void:
	b.box(Vector3(0.12, 0.035, 0.18), Vector3(0, 0.0175, 0), BLACK)
	b.box(Vector3(0.112, 0.037, 0.17), Vector3(0.005, 0.0175, 0), PAPER)
	b.box(Vector3(0.008, 0.002, 0.05), Vector3(0, 0.036, 0), GOLD)
	b.box(Vector3(0.03, 0.002, 0.008), Vector3(0, 0.036, -0.01), GOLD)
	for i in 3:  # le lettere che spuntano tra le pagine
		b.box(Vector3(0.08, 0.004, 0.06), Vector3(0.05, 0.008 + i * 0.01, -0.06 + i * 0.03), PAPER_OLD, Vector3(0, 0.2 * i, 0))


static func _books(b: _Builder) -> void:
	var colors: Array[Color] = [Color(0.75, 0.25, 0.35), Color(0.85, 0.5, 0.6), Color(0.6, 0.2, 0.4), Color(0.9, 0.65, 0.7)]
	var y := 0.0
	for i in colors.size():
		var h := 0.03 + 0.005 * (i % 2)
		b.box(Vector3(0.14, h, 0.21), Vector3(0, y + h / 2, 0), colors[i], Vector3(0, 0.12 * (i - 1.5), 0))
		b.box(Vector3(0.132, h + 0.002, 0.2), Vector3(0.006, y + h / 2, 0), PAPER, Vector3(0, 0.12 * (i - 1.5), 0))
		y += h


static func _magazine(b: _Builder) -> void:
	b.box(Vector3(0.42, 0.008, 0.28), Vector3(0, 0.004, 0), PAPER)
	b.box(Vector3(0.18, 0.003, 0.12), Vector3(-0.1, 0.009, -0.05), Color(0.85, 0.45, 0.3))
	for i in 5:
		b.box(Vector3(0.16, 0.002, 0.008), Vector3(0.1, 0.009, -0.09 + i * 0.04), INK)
	b.cyl(0.005, 0.005, 0.17, Vector3(0.02, 0.014, 0.08), Color(0.9, 0.75, 0.2), 6, Vector3(0, 0, PI / 2))


static func _folder(b: _Builder) -> void:
	b.box(Vector3(0.25, 0.02, 0.33), Vector3(0, 0.01, 0), Color(0.82, 0.72, 0.5))
	b.box(Vector3(0.21, 0.004, 0.28), Vector3(0.03, 0.022, 0.02), PAPER, Vector3(0, 0.1, 0))
	b.box(Vector3(0.1, 0.002, 0.03), Vector3(-0.04, 0.021, -0.13), RED)


static func _coin_can(b: _Builder) -> void:
	# la lattina: un cilindro di latta, con le monete che arrivano fino all'orlo e straripano
	b.cyl(0.065, 0.065, 0.15, Vector3(0, 0.075, 0), TIN, 12)
	b.cyl(0.067, 0.067, 0.01, Vector3(0, 0.145, 0), TIN_DARK, 12)  # l'orlo
	b.cyl(0.06, 0.06, 0.01, Vector3(0, 0.146, 0), TIN_DARK, 12)  # il fondo del mucchio, in ombra
	var coins: Array[Color] = [GOLD, SILVER, COPPER, BRASS]
	# il mucchio: tre giri di monete storte, sempre più stretti e più alti
	var n := 0
	for ring in 3:
		var count := 9 - ring * 3
		var r := 0.042 - ring * 0.018
		for i in count:
			var a := i * TAU / count + ring * 0.6
			var tilt := Vector3(0.45 * sin(a + n), 0, 0.45 * cos(a * 1.3 + n))
			b.cyl(0.014, 0.014, 0.004, Vector3(cos(a) * r, 0.153 + ring * 0.009, sin(a) * r), coins[n % coins.size()], 10, tilt)
			n += 1
	b.cyl(0.014, 0.014, 0.004, Vector3(0, 0.181, 0), GOLD, 10, Vector3(0.3, 0, 0.2))
	for i in 5:  # qualcuna è caduta fuori
		var a := 1.0 + i * 1.25
		b.cyl(0.014, 0.014, 0.004, Vector3(cos(a) * (0.1 + 0.02 * (i % 2)), 0.002 + 0.004 * (i % 2), sin(a) * 0.11), coins[i % coins.size()], 10)
	# il biglietto legato attorno: "per Sofia"
	b.cyl(0.067, 0.067, 0.035, Vector3(0, 0.07, 0), PAPER, 12)
	b.box(Vector3(0.045, 0.006, 0.003), Vector3(0, 0.074, 0.068), INK)
	b.box(Vector3(0.03, 0.006, 0.003), Vector3(-0.004, 0.064, 0.068), INK)


static func _tin_box(b: _Builder) -> void:
	b.box(Vector3(0.22, 0.09, 0.15), Vector3(0, 0.045, 0), Color(0.55, 0.2, 0.18))
	b.box(Vector3(0.23, 0.02, 0.16), Vector3(0.04, 0.1, -0.03), Color(0.6, 0.24, 0.2), Vector3(0.35, 0.15, 0))  # il coperchio scostato
	for i in 3:  # dentro: banconote e fogli
		b.box(Vector3(0.16, 0.012, 0.07), Vector3(-0.02 + i * 0.01, 0.092 + i * 0.006, 0.02), BANKNOTE if i < 2 else PAPER, Vector3(0, 0.2 * i, 0))
	b.box(Vector3(0.12, 0.004, 0.006), Vector3(0, 0.09, -0.074), GOLD)


static func _money_envelope(b: _Builder) -> void:
	b.box(Vector3(0.2, 0.02, 0.11), Vector3(0, 0.01, 0), Color(0.95, 0.95, 0.92))
	b.box(Vector3(0.12, 0.003, 0.02), Vector3(0, 0.021, -0.03), RED)  # "offerte"
	for i in 3:  # i rotoli di banconote che escono
		b.cyl(0.016, 0.016, 0.1, Vector3(0.1 + i * 0.012, 0.018 + i * 0.012, -0.02 + i * 0.03), Color(0.75, 0.6, 0.65), 8, Vector3(0, 0, PI / 2))


static func _pouch(b: _Builder) -> void:
	b.sphere(0.07, Vector3(0, 0.06, 0), Color(0.88, 0.86, 0.8), Vector3(1.0, 0.85, 1.0))
	b.cyl(0.025, 0.035, 0.04, Vector3(0, 0.13, 0), Color(0.88, 0.86, 0.8), 8)
	b.cyl(0.03, 0.03, 0.012, Vector3(0, 0.125, 0), RED, 8)  # il sigillo rifatto
	b.box(Vector3(0.05, 0.03, 0.004), Vector3(0.0, 0.07, 0.068), PAPER)


static func _baggie(b: _Builder) -> void:
	b.box(Vector3(0.07, 0.012, 0.09), Vector3(0, 0.006, 0), Color(0.85, 0.9, 0.92))
	b.torus(0.008, 0.016, Vector3(0, 0.014, -0.04), RIND)  # il nodo dello spago
	b.cyl(0.003, 0.003, 0.12, Vector3(0.03, 0.005, -0.06), RIND, 5, Vector3(0, 0.5, PI / 2))


static func _sack(b: _Builder) -> void:
	b.sphere(0.25, Vector3(0, 0.25, 0), BURLAP, Vector3(1.0, 1.1, 0.85))
	b.cyl(0.08, 0.14, 0.14, Vector3(0, 0.55, 0), BURLAP, 8)
	b.torus(0.07, 0.1, Vector3(0, 0.52, 0), RIND)
	for i in 4:  # lettere che spuntano dalla bocca
		b.box(Vector3(0.11, 0.06, 0.008), Vector3(-0.03 + i * 0.02, 0.64, -0.02 + i * 0.012), PAPER_OLD, Vector3(0.2 * i, 0.4 * i, 0))


static func _key(b: _Builder) -> void:
	b.torus(0.012, 0.025, Vector3(-0.06, 0.006, 0), BRASS)
	b.cyl(0.006, 0.006, 0.1, Vector3(0.0, 0.006, 0), BRASS, 8, Vector3(0, 0, PI / 2))
	b.box(Vector3(0.012, 0.01, 0.026), Vector3(0.04, 0.006, 0.014), BRASS)
	b.box(Vector3(0.008, 0.01, 0.018), Vector3(0.022, 0.006, 0.01), BRASS)


static func _stamp(b: _Builder) -> void:
	b.box(Vector3(0.12, 0.02, 0.08), Vector3(0.1, 0.01, 0), Color(0.2, 0.25, 0.45))  # il tampone
	b.sphere(0.04, Vector3(0, 0.035, 0), Color(0.72, 0.6, 0.4), Vector3(1.2, 0.8, 1.0))  # la patata intagliata
	b.cyl(0.012, 0.015, 0.07, Vector3(0, 0.09, 0), WOOD, 8)
	b.sphere(0.022, Vector3(0, 0.13, 0), WOOD)


static func _crystal(b: _Builder) -> void:
	b.cyl(0.0, 0.014, 0.05, Vector3(0, 0.025, 0), CRYSTAL, 6, Vector3(0.2, 0, 0.1), true)
	b.cyl(0.0, 0.01, 0.035, Vector3(0.02, 0.016, 0.01), CRYSTAL, 6, Vector3(-0.3, 0, 0.4), true)
	b.cyl(0.0, 0.008, 0.03, Vector3(-0.015, 0.014, -0.01), CRYSTAL, 6, Vector3(0.4, 0, -0.3), true)


static func _coat_stand(b: _Builder) -> void:
	b.cyl(0.18, 0.2, 0.04, Vector3(0, 0.02, 0), WOOD_DARK, 10)
	b.cyl(0.025, 0.025, 1.65, Vector3(0, 0.84, 0), WOOD_DARK, 8)
	b.cyl(0.012, 0.012, 0.16, Vector3(0, 1.6, 0.06), WOOD_DARK, 6, Vector3(PI / 2.6, 0, 0))
	# la giacca appesa: busto, spalle e maniche, un pezzo chiuso ciascuno
	b.box(Vector3(0.44, 0.62, 0.14), Vector3(0, 1.22, 0.1), CLOTH_BLUE)
	b.box(Vector3(0.5, 0.08, 0.16), Vector3(0, 1.52, 0.1), CLOTH_BLUE)
	b.box(Vector3(0.16, 0.08, 0.15), Vector3(0, 1.57, 0.1), Color(0.15, 0.18, 0.3))
	b.cyl(0.05, 0.055, 0.56, Vector3(-0.25, 1.22, 0.1), CLOTH_BLUE, 8, Vector3(0, 0, 0.08))
	b.cyl(0.05, 0.055, 0.56, Vector3(0.25, 1.22, 0.1), CLOTH_BLUE, 8, Vector3(0, 0, -0.08))
	for i in 3:
		b.sphere(0.012, Vector3(0, 1.1 + i * 0.12, 0.175), BRASS)


static func _still(b: _Builder) -> void:
	b.box(Vector3(0.5, 0.25, 0.5), Vector3(0, 0.125, 0), Color(0.4, 0.38, 0.36))  # il fornello di mattoni
	b.sphere(0.24, Vector3(0, 0.45, 0), COPPER, Vector3(1.0, 0.85, 1.0))
	b.cyl(0.05, 0.14, 0.16, Vector3(0, 0.68, 0), COPPER, 10)
	b.cyl(0.02, 0.035, 0.6, Vector3(0.28, 0.72, 0), COPPER, 8, Vector3(0, 0, -1.2))  # il collo verso la serpentina
	b.cyl(0.18, 0.18, 0.45, Vector3(0.62, 0.225, 0), WOOD, 10)  # il secchio con la serpentina
	b.torus(0.12, 0.15, Vector3(0.62, 0.47, 0), COPPER)
	b.cyl(0.015, 0.015, 0.12, Vector3(0.8, 0.12, 0), COPPER, 6, Vector3(0, 0, PI / 2))


static func _vat(b: _Builder) -> void:
	b.cyl(0.36, 0.32, 0.55, Vector3(0, 0.275, 0), WOOD, 12)
	b.cyl(0.33, 0.33, 0.04, Vector3(0, 0.54, 0), Color(0.35, 0.12, 0.2), 12)  # le vinacce
	b.torus(0.32, 0.37, Vector3(0, 0.12, 0), TIN_DARK)
	b.torus(0.34, 0.39, Vector3(0, 0.45, 0), TIN_DARK)


static func _bottles(b: _Builder) -> void:
	for i in 4:
		var at := Vector3(-0.15 + i * 0.1, 0, 0.03 * (i % 2))
		b.cyl(0.035, 0.035, 0.2, at + Vector3(0, 0.1, 0), GREEN_GLASS, 10)
		b.cyl(0.013, 0.033, 0.06, at + Vector3(0, 0.23, 0), GREEN_GLASS, 10)
		b.cyl(0.013, 0.013, 0.05, at + Vector3(0, 0.285, 0), GREEN_GLASS, 8)
		b.cyl(0.011, 0.011, 0.02, at + Vector3(0, 0.315, 0), Color(0.7, 0.55, 0.35), 8)


static func _cash_box(b: _Builder) -> void:
	b.box(Vector3(0.3, 0.12, 0.22), Vector3(0, 0.06, 0), Color(0.35, 0.42, 0.38))
	b.box(Vector3(0.31, 0.02, 0.23), Vector3(0, 0.13, 0), Color(0.3, 0.36, 0.33))
	b.box(Vector3(0.1, 0.02, 0.025), Vector3(0, 0.15, 0), BLACK)  # la maniglia
	b.box(Vector3(0.02, 0.03, 0.006), Vector3(0, 0.08, 0.112), BRASS)  # la serratura
	b.box(Vector3(0.18, 0.006, 0.1), Vector3(0.22, 0.003, 0.05), PAPER, Vector3(0, 0.3, 0))  # il foglio dei conti
	for i in 4:
		b.box(Vector3(0.13, 0.002, 0.006), Vector3(0.22, 0.007, 0.02 + i * 0.02), INK, Vector3(0, 0.3, 0))


static func _top_hat(b: _Builder) -> void:
	b.cyl(0.17, 0.17, 0.012, Vector3(0, 0.006, 0), BLACK, 14)
	b.cyl(0.1, 0.095, 0.2, Vector3(0, 0.11, 0), BLACK, 14)
	b.cyl(0.101, 0.101, 0.03, Vector3(0, 0.03, 0), RED, 14)
	_cards(b, Vector3(0.24, 0, 0.05))


static func _cards(b: _Builder, at: Vector3) -> void:
	b.box(Vector3(0.065, 0.02, 0.09), at + Vector3(0, 0.01, 0), RED)
	for i in 4:
		b.box(Vector3(0.063, 0.003, 0.088), at + Vector3(0.03 + i * 0.012, 0.002 + i * 0.003, 0.02), PAPER if i % 2 == 0 else RED, Vector3(0, 0.25 * (i + 1), 0))


static func _moka(b: _Builder) -> void:
	b.cyl(0.05, 0.06, 0.09, Vector3(0, 0.045, 0), SILVER, 8)
	b.cyl(0.06, 0.045, 0.1, Vector3(0, 0.14, 0), SILVER, 8)
	b.cyl(0.0, 0.06, 0.03, Vector3(0, 0.205, 0), SILVER, 8)
	b.sphere(0.012, Vector3(0, 0.222, 0), BLACK)
	b.box(Vector3(0.025, 0.09, 0.02), Vector3(-0.075, 0.14, 0), BLACK)
	b.cyl(0.006, 0.014, 0.035, Vector3(0.06, 0.18, 0), SILVER, 6, Vector3(0, 0, -0.6))


static func _pills(b: _Builder) -> void:
	for i in 3:
		var at := Vector3(-0.06 + i * 0.065, 0.0, 0.02 * (i % 2))
		b.box(Vector3(0.055, 0.03, 0.1), at + Vector3(0, 0.015 + 0.0 * i, 0), PAPER, Vector3(0, 0.2 * i, 0))
		b.box(Vector3(0.057, 0.032, 0.02), at + Vector3(0, 0.015, -0.02), [RED, Color(0.2, 0.5, 0.75), Color(0.3, 0.6, 0.35)][i], Vector3(0, 0.2 * i, 0))
	b.box(Vector3(0.05, 0.006, 0.09), Vector3(0.0, 0.034, 0.1), SILVER, Vector3(0, 0.6, 0))  # un blister
	for i in 4:
		b.sphere(0.007, Vector3(0.0, 0.039, 0.07 + i * 0.016), PLASTER)


static func _cartons(b: _Builder) -> void:
	var sizes: Array[Vector3] = [Vector3(0.5, 0.35, 0.4), Vector3(0.45, 0.3, 0.38), Vector3(0.4, 0.28, 0.35)]
	var at := [Vector3(0, 0, 0), Vector3(0.52, 0, 0.04), Vector3(0.05, 0.35, 0.0)]
	for i in 3:
		var s := sizes[i]
		var p: Vector3 = at[i]
		b.box(s, p + Vector3(0, s.y / 2, 0), CARDBOARD, Vector3(0, 0.1 * i, 0))
		b.box(Vector3(s.x + 0.004, 0.012, 0.06), p + Vector3(0, s.y - 0.004, 0), Color(0.8, 0.75, 0.6), Vector3(0, 0.1 * i, 0))
		b.box(Vector3(0.2, 0.08, 0.006), p + Vector3(0, s.y * 0.55, s.z / 2 + 0.002).rotated(Vector3.UP, 0.1 * i), PAPER, Vector3(0, 0.1 * i, 0))


static func _sewing_box(b: _Builder) -> void:
	b.cyl(0.14, 0.14, 0.1, Vector3(0, 0.05, 0), Color(0.75, 0.55, 0.6), 12)
	b.cyl(0.145, 0.145, 0.02, Vector3(0.1, 0.01, 0.12), Color(0.68, 0.48, 0.53), 12)  # il coperchio tolto
	var spools: Array[Color] = [RED, Color(0.2, 0.4, 0.7), Color(0.9, 0.8, 0.3)]
	for i in 3:
		b.cyl(0.018, 0.018, 0.04, Vector3(-0.06 + i * 0.05, 0.11, 0.03), spools[i], 8)
	b.box(Vector3(0.1, 0.004, 0.14), Vector3(0.02, 0.104, -0.05), PAPER, Vector3(0, 0.3, 0))  # la lista
	for i in 4:
		b.box(Vector3(0.06, 0.002, 0.006), Vector3(0.02, 0.107, -0.1 + i * 0.03), INK, Vector3(0, 0.3, 0))


static func _coffin(b: _Builder) -> void:
	b.box(Vector3(0.62, 0.42, 1.9), Vector3(0, 0.21, 0), WOOD_DARK)
	b.box(Vector3(0.5, 0.06, 0.3), Vector3(0, 0.44, -0.7), PLASTER)  # il cuscino
	b.box(Vector3(0.56, 0.05, 1.3), Vector3(0, 0.44, 0.25), Color(0.55, 0.3, 0.3))  # la coperta
	b.box(Vector3(0.66, 0.05, 1.94), Vector3(0.35, 0.3, 0.05), WOOD, Vector3(0, 0, 1.2))  # il coperchio appoggiato di fianco
	b.box(Vector3(0.04, 0.02, 0.36), Vector3(0.43, 0.5, 0.0), GOLD, Vector3(0, 0, 1.2))
	b.box(Vector3(0.2, 0.02, 0.04), Vector3(0.43, 0.5, -0.06), GOLD, Vector3(0, 0, 1.2))


static func _collars(b: _Builder) -> void:
	b.box(Vector3(0.9, 0.04, 0.2), Vector3(0, 0.02, 0), WOOD)
	for i in 4:
		var at := Vector3(-0.33 + i * 0.22, 0.05, 0)
		b.torus(0.07, 0.095, at, LEATHER)
		b.box(Vector3(0.03, 0.02, 0.03), at + Vector3(0, 0.0, 0.085), BRASS)
		b.box(Vector3(0.06, 0.004, 0.03), at + Vector3(0, 0.02, -0.05), PAPER)  # la data


static func _timetable(b: _Builder) -> void:
	b.cyl(0.03, 0.03, 1.7, Vector3(0, 0.85, 0), TIN_DARK, 8)
	b.box(Vector3(0.5, 0.36, 0.03), Vector3(0, 1.55, 0.03), Color(0.2, 0.35, 0.6))
	b.box(Vector3(0.42, 0.28, 0.008), Vector3(0, 1.55, 0.048), PAPER)
	for i in 6:
		b.box(Vector3(0.3 - 0.03 * (i % 2), 0.012, 0.004), Vector3(-0.02, 1.65 - i * 0.04, 0.053), INK)


static func _wrappers(b: _Builder) -> void:
	var colors: Array[Color] = [RED, GOLD, Color(0.2, 0.55, 0.3), Color(0.3, 0.4, 0.8), Color(0.85, 0.4, 0.7)]
	for i in 12:
		var a := i * 2.4
		var r := 0.03 + 0.012 * (i % 5)
		var at := Vector3(cos(a) * r, 0.008 + 0.006 * (i % 3), sin(a) * r)
		b.box(Vector3(0.035, 0.012, 0.022), at, colors[i % colors.size()], Vector3(0.3 * (i % 2), a, 0.2))
		b.cyl(0.003, 0.009, 0.014, at + Vector3(0.024, 0, 0).rotated(Vector3.UP, -a), colors[i % colors.size()], 5, Vector3(0, -a, PI / 2))


static func _plaster_finger(b: _Builder) -> void:
	b.box(Vector3(0.1, 0.05, 0.07), Vector3(0, 0.025, 0), Color(0.6, 0.45, 0.3))  # la scatola dei tesori
	b.cyl(0.012, 0.014, 0.07, Vector3(0.0, 0.065, 0.0), PLASTER, 8, Vector3(0, 0, 1.1))
	b.sphere(0.012, Vector3(-0.031, 0.08, 0.0), PLASTER)


static func _plaster_hand(b: _Builder) -> void:
	b.cyl(0.035, 0.04, 0.12, Vector3(0, 0.06, 0), PLASTER, 8)
	b.box(Vector3(0.09, 0.1, 0.03), Vector3(0, 0.17, 0), PLASTER)
	for i in 3:  # tre dita: il quarto manca
		b.cyl(0.01, 0.012, 0.07, Vector3(-0.03 + i * 0.03, 0.25, 0), PLASTER, 6)
	b.cyl(0.011, 0.013, 0.05, Vector3(0.055, 0.16, 0), PLASTER, 6, Vector3(0, 0, -0.8))
	b.torus(0.036, 0.046, Vector3(0, 0.115, 0), Color(0.85, 0.72, 0.4))  # la colla colata


static func _hemp(b: _Builder) -> void:
	for i in 7:
		var a := i * TAU / 7.0
		var at := Vector3(cos(a) * 0.05, 0, sin(a) * 0.05)
		b.cyl(0.012, 0.016, 0.9, at + Vector3(0, 0.45, 0), Color(0.45, 0.55, 0.3), 6, Vector3(0.06 * sin(a), 0, 0.06 * cos(a)))
		b.sphere(0.07, at * 1.8 + Vector3(0, 0.88 + 0.05 * (i % 2), 0), HEMP, Vector3(1.0, 1.6, 1.0))
	b.torus(0.07, 0.09, Vector3(0, 0.35, 0), RIND)


static func _cheese(b: _Builder) -> void:
	b.sphere(0.13, Vector3(0, 0.01, 0), LEAF, Vector3(1.4, 0.1, 1.0))
	# la fetta: un prisma a tre facce (cilindro a tre spicchi), con la crosta sopra
	b.cyl(0.09, 0.09, 0.05, Vector3(0, 0.04, 0), CHEESE, 3)
	b.cyl(0.092, 0.092, 0.012, Vector3(0, 0.068, 0), RIND, 3)


static func _crusts(b: _Builder) -> void:
	for i in 4:
		var a := i * 1.7
		b.cyl(0.035, 0.035, 0.02, Vector3(cos(a) * 0.07, 0.01, sin(a) * 0.07), RIND, 3, Vector3(0, a, 0))
		b.box(Vector3(0.012, 0.004, 0.012), Vector3(cos(a) * 0.07, 0.022, sin(a) * 0.07), RED)  # il marchio


static func _ring(b: _Builder) -> void:
	b.sphere(0.2, Vector3(0, 0.0, 0), EARTH, Vector3(1.0, 0.35, 1.0))  # la terra smossa
	b.torus(0.012, 0.018, Vector3(0.02, 0.075, 0.0), GOLD)
	b.box(Vector3(0.04, 0.02, 0.03), Vector3(-0.06, 0.065, 0.03), SILVER, Vector3(0, 0.5, 0.3))
	b.sphere(0.015, Vector3(0.06, 0.06, -0.05), Color(0.6, 0.15, 0.2))


static func _pencils(b: _Builder) -> void:
	_sheet(b, Vector3.ZERO, 0.1, PAPER, 0)
	b.sphere(0.035, Vector3(0.02, 0.006, -0.03), Color(0.98, 0.85, 0.2), Vector3(1, 0.1, 1))  # la luce gialla
	b.box(Vector3(0.05, 0.004, 0.12), Vector3(-0.05, 0.007, 0.03), Color(0.4, 0.35, 0.3), Vector3(0, 0.3, 0))  # la montagna
	var colors: Array[Color] = [Color(0.98, 0.85, 0.2), Color(0.95, 0.75, 0.15), BLACK, Color(0.9, 0.6, 0.15)]
	for i in colors.size():
		var at := Vector3(0.15, 0.006, -0.06 + i * 0.03)
		var length := 0.04 + 0.015 * i  # consumate a mozziconi
		b.cyl(0.006, 0.006, length, at, colors[i], 6, Vector3(0, 0, PI / 2))


static func _drawings(b: _Builder) -> void:
	var blobs: Array[Color] = [Color(0.85, 0.3, 0.3), Color(0.3, 0.55, 0.8), Color(0.95, 0.8, 0.2), Color(0.35, 0.65, 0.3)]
	for i in 3:
		var yaw := -0.3 + i * 0.3
		var at := Vector3(-0.05 + i * 0.06, i * 0.007, 0.02 * i)
		_sheet(b, at, yaw, PAPER, 0)
		for k in 3:
			var p := at + Vector3(-0.05 + k * 0.05, 0.008, -0.06 + k * 0.05).rotated(Vector3.UP, yaw)
			b.sphere(0.025, p, blobs[(i + k) % blobs.size()], Vector3(1, 0.12, 1))


## Monta i pezzi sotto un nodo, con un materiale per colore.
class _Builder:
	var root: Node3D
	var _materials: Dictionary = {}

	func _init(p_root: Node3D) -> void:
		root = p_root

	func box(size: Vector3, at: Vector3, color: Color, rot: Vector3 = Vector3.ZERO) -> void:
		var m := BoxMesh.new()
		m.size = size
		_add(m, at, color, rot)

	func cyl(top: float, bottom: float, height: float, at: Vector3, color: Color, segments: int = 10, rot: Vector3 = Vector3.ZERO, glow: bool = false) -> void:
		var m := CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bottom
		m.height = height
		m.radial_segments = segments
		m.rings = 1
		_add(m, at, color, rot, glow)

	func sphere(radius: float, at: Vector3, color: Color, scale: Vector3 = Vector3.ONE) -> void:
		var m := SphereMesh.new()
		m.radius = radius
		m.height = radius * 2.0
		m.radial_segments = 10
		m.rings = 5
		var node := _add(m, at, color, Vector3.ZERO)
		node.scale = scale

	func torus(inner: float, outer: float, at: Vector3, color: Color) -> void:
		var m := TorusMesh.new()
		m.inner_radius = inner
		m.outer_radius = outer
		m.rings = 12
		m.ring_segments = 6
		_add(m, at, color, Vector3.ZERO)

	func _add(mesh: PrimitiveMesh, at: Vector3, color: Color, rot: Vector3, glow: bool = false) -> MeshInstance3D:
		var key := "%s%s" % [color.to_html(), glow]
		if not _materials.has(key):
			var mat := StandardMaterial3D.new()
			mat.albedo_color = color
			mat.roughness = 0.35 if glow else 0.85
			if glow:
				mat.emission_enabled = true
				mat.emission = color
				mat.emission_energy_multiplier = 0.6
			_materials[key] = mat
		mesh.material = _materials[key]
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.position = at
		node.rotation = rot
		root.add_child(node)
		return node
