extends CanvasLayer
## Mirino + suggerimento contestuale ("E: raccogli Mela") e avviso di ciò che
## il giocatore ha appena raccolto o posato.

const MESSAGE_SECONDS := 2.0

var _player: Node
var _message := ""
var _message_left := 0.0

@onready var hint: Label = $Suggerimento


func _ready() -> void:
	_player = get_tree().get_first_node_in_group(&"player")
	if _player is Character:
		var c := _player as Character
		c.picked_up.connect(func(item: ItemInstance) -> void: _show("Hai raccolto: %s" % item.display_name))
		c.dropped.connect(func(item: ItemInstance) -> void: _show("Hai posato: %s" % item.display_name))


func _process(delta: float) -> void:
	# Durante un dialogo (o un'altra interfaccia che blocca i comandi) mirino e suggerimenti spariscono.
	var locked: bool = _player != null and _player.has_method("controls_locked") and _player.controls_locked()
	visible = not locked
	if locked:
		return
	if _message_left > 0.0:
		_message_left -= delta
		hint.text = _message
		return
	hint.text = ""
	if _player == null or not _player.has_method("looked_at"):
		return
	var target: Node = _player.looked_at()
	if target != null and target.has_method("interaction_hint"):
		hint.text = target.interaction_hint()
	elif target != null and target.has_method("interact"):
		hint.text = "E: parla"


func _show(text: String) -> void:
	_message = text
	_message_left = MESSAGE_SECONDS
