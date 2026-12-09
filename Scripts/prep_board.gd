extends Area3D
# Deska: najpierw tortilla, potem dowolne składniki, na końcu zawinięcie w kebaba.
# Każda czynność chwilę trwa (stałe WAIT i WRAP_TIME, zawijanie najdłużej) i na ten czas
# unieruchamia gracza. Tortilla mieści tylko tyle składników, ile mówi kebab.gd LIMITS;
# kolejny może rozwalić kebaba (burst_chance): znika tortilla i wszystko, co na niej leżało.

signal burst

const Kebab = preload("res://Objects/kebab.tscn")
const KebabScript = preload("res://Scripts/kebab.gd")
const Sfx = preload("res://Scripts/sfx.gd")
# Ile sekund trwa dołożenie składnika.
const WAIT := {&"meat": 1.6, &"salad": 1.2, &"sauce": 1.0, &"rat": 1.6, &"real_meat": 1.6}
const TORTILLA_WAIT := 1.0
const WRAP_TIME := 3.0
const FIRST_LAYER_Y := 0.038
# Składniki leżą wymieszane, a nie warstwami: wysokość rośnie tylko o ułamek grubości.
const LAYER_HEIGHTS := {
	&"meat": 0.016, &"salad": 0.014, &"sauce": 0.006, &"rat": 0.03, &"real_meat": 0.016,
}
const TORTILLA_RADIUS := 0.19 # przy skali 1.0 (średnia tortilla)
const PILE_SCALE := 0.7 # kupki składników są mniejsze niż wzory, żeby było widać wszystkie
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
	if problem:
		return problem
	var prompt: String = "[E] " + ADD_PROMPTS[ingredient]
	var warning := "" if KebabScript.SIZES.has(ingredient) else _warning()
	return prompt + ("\n" + warning if warning else "")

func add(ingredient: StringName, player) -> bool:
	if _problem(ingredient, player):
		return false
	var is_tortilla := KebabScript.SIZES.has(ingredient)
	if is_tortilla:
		tortilla = ingredient
	elif _bursts():
		_fall_apart(player) # składnik przepadł razem z resztą
		return true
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
		var rat_prompt := "[E] Włóż szczura do kebaba"
		return rat_prompt + ("\n" + _warning() if _warning() else "")
	var title: String = "[E] Zawiń kebaba (%s)" % KebabScript.SIZES[tortilla]
	if contents.is_empty():
		return title
	return "%s\nW środku (%d/%d): %s" % [title, contents.size(), KebabScript.LIMITS[tortilla],
		KebabScript.describe(contents)]

func interact(player) -> void:
	if not tortilla:
		return
	if player.held:
		if player.held.is_in_group("rat"):
			player.discard()
			if _bursts():
				_fall_apart(player)
				return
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

# Ostrzeżenie, gdy kolejny składnik grozi rozwaleniem kebaba; puste, gdy jest miejsce.
func _warning() -> String:
	var chance := KebabScript.burst_chance(tortilla, contents.size())
	if chance <= 0.0:
		return ""
	if chance >= 1.0:
		return "UWAGA: kolejny składnik na pewno rozwali kebaba!"
	return "UWAGA: kolejny składnik grozi rozwaleniem kebaba!"

func _bursts() -> bool:
	return randf() < KebabScript.burst_chance(tortilla, contents.size())

# Kebab się rozwalił: tortilla i składniki do wyrzucenia.
func _fall_apart(player) -> void:
	tortilla = &""
	contents.clear()
	_refresh()
	player.start_work("Sprzątasz rozwalonego kebaba", WRAP_TIME / 2.0)
	Sfx.play_at(self, "trash")
	burst.emit()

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
	return ""

# Węzły tortilla/meat/salad/sauce/rat to wzory; składniki są ich kopiami, rozrzuconymi po
# tortilli (to samo ułożenie po każdym odświeżeniu, bo losowanie ma stałe ziarno).
func _refresh() -> void:
	$tortilla.visible = not tortilla.is_empty()
	var spread := 0.0
	if tortilla:
		var width: float = KebabScript.SCALES[tortilla]
		$tortilla.scale = Vector3(width, 1.0, width)
		spread = TORTILLA_RADIUS * width * 0.45
	for layer in _layers:
		layer.queue_free()
	_layers.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var height := FIRST_LAYER_Y
	for i in contents.size():
		var id := contents[i]
		var real := id == &"real_meat"
		var layer: Node3D = get_node(NodePath(&"meat" if real else id)).duplicate()
		if real:
			KebabScript.paint_real(layer)
		layer.visible = true
		var angle := i * 2.4 + rng.randf() * 0.5
		var distance := spread * minf(0.3 + 0.15 * i, 1.0) * rng.randf_range(0.8, 1.0)
		layer.position = Vector3(cos(angle) * distance, height + (0.07 if id == &"rat" else 0.0),
			sin(angle) * distance)
		layer.rotation.y = rng.randf() * TAU
		if id != &"rat":
			layer.scale *= PILE_SCALE
		add_child(layer)
		_layers.append(layer)
		height += LAYER_HEIGHTS[id]
