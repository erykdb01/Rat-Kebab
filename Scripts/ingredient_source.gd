extends Area3D
# Pojemnik lub butelka: dodaje jeden składnik na deskę. Porcje się kończą (stock), a zapas
# przechodzi na kolejną noc.

const Kebab = preload("res://Scripts/kebab.gd")
const OUT_OF_STOCK := {
	&"meat": "Brak mięsa - zmiel szczury",
	&"real_meat": "Brak prawdziwego mięsa",
	&"tortilla_s": "Brak małych tortilli - dokup w hurtowni",
	&"tortilla_m": "Brak średnich tortilli - dokup w hurtowni",
	&"tortilla_l": "Brak dużych tortilli - dokup w hurtowni",
	&"salad": "Brak surówki - dokup w hurtowni",
	&"sauce": "Brak sosu - dokup w hurtowni",
}

@export var ingredient: StringName
@export var board_path: NodePath
@export var stock := -1 # liczba porcji; -1 = bez limitu

# Nadmiar widać: tortille piętrzą się po jednej na sztukę, kupka rośnie w górę co HEAP_PORTIONS
# porcji, a co BOTTLE_PORTIONS porcji sosu staje obok kolejna butelka.
const DISC_STEP := 0.025
const MAX_DISCS := 120
const HEAP_PORTIONS := 15
const MAX_HEAPS := 10
const BOTTLE_PORTIONS := 10
const BOTTLE_SPOTS: Array[Vector3] = [Vector3(0, 0, 0.12), Vector3(0, 0, 0.24), Vector3(0, 0, 0.36),
	Vector3(-0.11, 0, 0.06), Vector3(-0.11, 0, 0.18), Vector3(-0.11, 0, 0.3)]
const BOTTLE_PARTS: Array[String] = ["body", "label", "shoulder", "collar", "nozzle", "drip"]

var _extras := Node3D.new() # kopie pokazujące nadmiar, odtwarzane przy każdej zmianie

@onready var board = get_node(board_path)
@onready var _layer := collision_layer

func _ready() -> void:
	add_child(_extras)
	if ingredient == &"real_meat":
		Kebab.paint_real($heap)
		Kebab.paint_real($fill)
	_refresh()

func get_prompt(player) -> String:
	if stock == 0:
		return OUT_OF_STOCK[ingredient]
	var prompt: String = board.add_prompt(ingredient, player)
	return prompt if stock < 0 else "%s (porcje: %d)" % [prompt, stock]

func interact(player) -> void:
	if stock != 0 and board.add(ingredient, player) and stock > 0:
		stock -= 1
		_refresh()

func refill(portions: int) -> void:
	stock += portions
	_refresh()

# Stan z poprzedniej nocy.
func set_stock(portions: int) -> void:
	stock = portions
	_refresh()

# Kupka składnika ("heap" i "fill") znika, gdy nic nie zostało; stos tortilli (t0-t4) maleje.
# Studzienka na prawdziwe mięso ma pokrywę ("lid"), dopóki nic w niej nie leży.
func _refresh() -> void:
	if stock < 0:
		return
	for part in ["heap", "fill"]:
		var node := get_node_or_null(part)
		if node:
			node.visible = stock > 0
	for i in 5:
		var disc := get_node_or_null("t%d" % i)
		if disc:
			disc.visible = stock > i
	_show_surplus()
	var lid := get_node_or_null("lid")
	if lid:
		lid.visible = stock == 0
	if ingredient == &"real_meat":
		collision_layer = _layer if stock > 0 else 0

func _show_surplus() -> void:
	for node in _extras.get_children():
		node.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var disc := get_node_or_null("t0")
	if disc:
		for i in range(5, mini(stock, MAX_DISCS)):
			var copy: Node3D = disc.duplicate()
			copy.position = disc.position + Vector3(rng.randf_range(-0.01, 0.01), i * DISC_STEP,
				rng.randf_range(-0.01, 0.01))
			copy.rotation.y = rng.randf() * TAU
			_extras.add_child(copy)
	var heap := get_node_or_null("heap")
	if heap:
		for i in clampi(ceili(float(stock) / HEAP_PORTIONS) - 1, 0, MAX_HEAPS):
			var copy: Node3D = heap.duplicate()
			copy.position = heap.position + Vector3(0, 0.045 * (i + 1), 0)
			copy.scale = heap.scale * pow(0.9, i + 1)
			copy.rotation.y = rng.randf() * TAU
			_extras.add_child(copy)
	if get_node_or_null("body"):
		var bottles := clampi(ceili(float(stock) / BOTTLE_PORTIONS) - 1, 0, BOTTLE_SPOTS.size())
		for i in bottles:
			for part in BOTTLE_PARTS:
				var copy: Node3D = get_node(part).duplicate()
				copy.position += BOTTLE_SPOTS[i]
				_extras.add_child(copy)
