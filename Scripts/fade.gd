extends CanvasLayer
# Krótkie przejścia: ściemnienie, zmiana "po ciemku" i rozjaśnienie, także przy zatrzymanej grze.

const TIME := 0.3 # sekundy na ściemnienie i tyle samo na rozjaśnienie
const POP_TIME := 0.15

var _black := ColorRect.new()

func _init() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_black)

# Ściemnia, wywołuje "action" i rozjaśnia. "parent" musi przeżyć akcję (przy zmianie sceny
# przejście znika razem z nią, a nowa scena zaczyna od from_black).
static func through(parent: Node, action: Callable, time := TIME) -> void:
	var fade := new()
	parent.add_child(fade)
	fade._black.modulate.a = 0.0
	var tween := fade._tween()
	tween.tween_property(fade._black, "modulate:a", 1.0, time)
	tween.tween_callback(action)
	tween.tween_property(fade._black, "modulate:a", 0.0, time)
	tween.tween_callback(fade.queue_free)

# Obraz wyłania się z czerni (początek sceny).
static func from_black(parent: Node, time := 0.6) -> void:
	var fade := new()
	parent.add_child(fade)
	var tween := fade._tween()
	tween.tween_property(fade._black, "modulate:a", 0.0, time)
	tween.tween_callback(fade.queue_free)

# Element interfejsu pojawia się płynnie zamiast wyskakiwać.
static func pop(node: CanvasItem) -> void:
	node.modulate.a = 0.0
	var tween := node.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(node, "modulate:a", 1.0, POP_TIME)

func _tween() -> Tween:
	return create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
