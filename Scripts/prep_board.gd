extends Area3D
# Deska: najpierw tortilla, potem dowolne warstwy, na końcu zawinięcie w kebaba.
# Każda czynność chwilę trwa (stałe WAIT i WRAP_TIME, zawijanie najdłużej) i na ten czas
# unieruchamia gracza.

const Kebab = preload("res://Objects/kebab.tscn")
const KebabScript = preload("res://Scripts/kebab.gd")
const Sfx = preload("res://Scripts/sfx.gd")
const MAX_LAYERS := 10
# Ile sekund trwa dołożenie składnika.
const WAIT := {&"meat": 1.6, &"salad": 1.2, &"sauce": 1.0, &"rat": 1.6, &"real_meat": 1.6}
const TORTILLA_WAIT := 1.0
const WRAP_TIME := 3.0
const FIRST_LAYER_Y := 0.038
const LAYER_HEIGHTS := {
	&"meat": 0.036, &"salad": 0.034, &"sauce": 0.012, &"rat": 0.1, &"real_meat": 0.036,
}
const ADD_PROMPTS := {
	&"tortilla_s": "Połóż małą tortillę",
	&"tortilla_m": "Połóż średnią tortillę",
	&"tortilla_l": "Połóż dużą tortillę",
	&"meat": "Dodaj mięso",
	&"salad": "Dodaj surówkę",
	&"sauce": "Dodaj sos",
	&"real_meat": "Dodaj PRAWDZIWE mięso",
}

var tortilla := &"" # rozmiar leżącej tortilli (klucz z kebab.gd SIZES); pusty = brak
var contents: Array[StringName] = [] # warstwy od dołu
var _layers: Array[Node3D] = []

func _ready() -> void:
	_refresh()

# Prompt i akcja dla pojemników ze składnikami.
func add_prompt(ingredient: StringName, player) -> String:
	var problem := _problem(ingredient, player)
	return problem if problem else "[E] " + ADD_PROMPTS[ingredient]

func add(ingredient: StringName, player) -> bool:
	if _problem(ingredient, player):
		return false
	var is_tortilla := KebabScript.SIZES.has(ingredient)
	if is_tortilla:
		tortilla = ingredient
	else:
		contents.append(ingredient)
	_refresh()
	player.start_work("Nakładasz", TORTILLA_WAIT if is_tortilla else WAIT[ingredient])
	Sfx.play_at(self, "plop")
	return true

func get_prompt(player) -> String:
	if player.held and not player.held.is_in_group("rat"):
		return "Masz zajęte ręce"
	if not tortilla:
		return "Deska: najpierw tortilla"
	if player.held:
		return "[E] Włóż szczura do kebaba" if contents.size() < MAX_LAYERS else "Więcej się nie zmieści"
	var title: String = "[E] Zawiń kebaba (%s)" % KebabScript.SIZES[tortilla]
	if contents.is_empty():
		return title
	return title + "\nOd dołu: " + KebabScript.describe(contents)

func interact(player) -> void:
	if not tortilla:
		return
	if player.held:
		if player.held.is_in_group("rat") and contents.size() < MAX_LAYERS:
			player.discard()
			contents.append(&"rat")
			_refresh()
			player.start_work("Upychasz szczura", WAIT[&"rat"])
			Sfx.play_at(self, "squeak")
		return
	player.start_work("Zawijasz kebaba", WRAP_TIME, _hand_over.bind(player))
	Sfx.play_at(self, "wrap")

# Koniec zawijania: gotowy kebab trafia do ręki.
func _hand_over(player) -> void:
	var kebab = Kebab.instantiate()
	add_child(kebab)
	kebab.setup(tortilla, contents.duplicate())
	player.hold(kebab)
	Sfx.play_at(self, "wrap")
	tortilla = &""
	contents.clear()
	_refresh()

func _problem(ingredient: StringName, player) -> String:
	if player.held:
		return "Masz zajęte ręce"
	if KebabScript.SIZES.has(ingredient):
		# Pustą tortillę można podmienić na inny rozmiar.
		if not tortilla or (contents.is_empty() and tortilla != ingredient):
			return ""
		return "Tortilla już leży"
	if not tortilla:
		return "Najpierw połóż tortillę"
	return "Więcej się nie zmieści" if contents.size() >= MAX_LAYERS else ""

# Węzły tortilla/meat/salad/sauce/rat to wzory; warstwy są ich kopiami.
func _refresh() -> void:
	$tortilla.visible = not tortilla.is_empty()
	if tortilla:
		var width: float = KebabScript.SCALES[tortilla]
		$tortilla.scale = Vector3(width, 1.0, width)
	for layer in _layers:
		layer.queue_free()
	_layers.clear()
	var height := FIRST_LAYER_Y
	for i in contents.size():
		var id := contents[i]
		var real := id == &"real_meat"
		var layer: Node3D = get_node(NodePath(&"meat" if real else id)).duplicate()
		if real:
			KebabScript.paint_real(layer)
		layer.visible = true
		layer.position = Vector3(0, height + (0.07 if id == &"rat" else 0.0), 0)
		layer.rotate_y(i * 0.7)
		add_child(layer)
		_layers.append(layer)
		height += LAYER_HEIGHTS[id]
