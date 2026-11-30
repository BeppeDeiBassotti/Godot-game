extends StaticBody3D
## Bersaglio di prova: conta i colpi ricevuti e mostra il danno totale.
## Qualsiasi nodo con un metodo take_hit(damage, point, dir, item_id) reagisce alle armi.

var hits := 0
var total_damage := 0.0

@onready var _label: Label3D = get_node_or_null("Punteggio")


func take_hit(damage: float, _point: Vector3, _dir: Vector3, item_id: StringName, _attacker_id: StringName = &"") -> void:
	hits += 1
	total_damage += damage
	if _label != null:
		_label.text = "Colpi: %d\nDanno: %d\n(%s)" % [hits, roundi(total_damage), item_id]
