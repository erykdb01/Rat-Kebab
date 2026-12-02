extends Node3D
# Kanały pod altaną śmietnikową: właz na podwórku, mały labirynt (nowy każdej nocy) z gniazdami
# szczurów i znaleziskami, nóż w ręce i wejścia w walkę (battle.gd). Labirynt leży daleko od
# lokalu; gracz jest tam przenoszony. Gra na górze toczy się dalej.

signal message(text: String)
signal gold_taken
signal loot_found(kind: StringName, amount: int) # &"coins" albo &"bandage"

const B = preload("res://Scripts/build.gd")
const Battle = preload("res://Scripts/battle.gd")
const Hotspot = preload("res://Scripts/hotspot.gd")
const Sfx = preload("res://Scripts/sfx.gd")
const Fade = preload("res://Scripts/fade.gd")
const MANHOLE := Vector3(-5.0, 0, 11.2) # w altanie, przed kontenerem
const YARD_SPOT := Vector3(-4.6, 0.05, 10.2) # tu stajesz po wyjściu
const ENTRY := Vector3(0, 0.05, 1.7)
const COLUMNS := 5
const ROWS := 5
const CELL := 3.2 # bok pola labiryntu w metrach
const HEIGHT := 3.0
const START := Vector2i(2, 0) # pole z drabiną
const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const EXTRA_PASSAGES := 3 # dodatkowe przebicia, żeby były pętle
const NEST_COUNT := 5
const NEST_BACK := 0.85 # tyle od środka pola gniazdo cofa się pod ścianę
const LAMPS := 4
const MAX_FINDS := 2
const COINS_MIN := 5
const COINS_MAX := 20
const BANDAGE_FIND_CHANCE := 0.3 # znalezisko to bandaż zamiast drobnych
const EYES := 4 # świecące oczy w ciemności
const EYES_FLEE := 3.5 # z tej odległości znikają
const SQUEAK_MIN := 5.0
const SQUEAK_MAX := 13.0
const SHARP_DAMAGE := 1.35
const SCRAWLS: Array[String] = ["NIE IDŹ\nDALEJ",
	"SŁYSZYSZ?", "NIE KARM", "WRACAJ"]
const MAX_GROUP := 3
const RESPAWN_TIME := 40.0 # po tylu sekundach w pustym gnieździe są nowe szczury
const FAT_CHANCE := 0.2
const BIG_CHANCE := 0.12 # zamiast grupy w gnieździe siedzi jeden wielki szczur
const LATE_GROUP := 2 # najwięcej tłustych w gnieździe zapełnionym ponownie
const LATE_BIG_CHANCE := 0.35 # i częściej siedzi tam wielki
const DEFEAT_HP := 3 # tyle zdrowia zostaje po pogryzieniu przez szczury
const FRAME_TIME := 0.25
const FIGHT_DISTANCE := 2.4 # tyle przed gniazdem staje gracz na czas walki
const FIGHT_PITCH := -0.35 # i tak pochyla widok (radiany)
const KNIFE_REST := Vector3(0.24, -0.22, -0.45)
const KNIFE_FIGHT := Vector3(0.28, -0.12, -0.5)

var occupied := false # gracz jest w kanałach
var gold_chance := 0.0 # szansa na złotego szczura w nowej grupie (ustawia game.gd)
var _player # player.gd
var _battle := Battle.new()
var _knife := Node3D.new()
var _tunnel := Node3D.new() # wszystko, co widać na dole
var _nests: Array[Dictionary] = []
var _fighting := {} # gniazdo, z którym trwa walka
# Zdrowie na całą noc (nowa noc = przeładowana scena). Leczą bandaż i kebab z mięsem (game.gd).
var hp := Battle.MAX_HP
var _trip_loot: Array[StringName] = [] # szczury ubite w tym zejściu
var _torch_before := false
var _time := 0.0
var _open := {} # pole -> lista sąsiednich pól, do których jest przejście
var _eyes: Array[Node3D] = []
var _flicker: OmniLight3D
var _squeak_left := SQUEAK_MIN

func _ready() -> void:
	_dig_maze()
	_build_tunnel()
	_build_manhole()
	add_child(_battle)
	_battle.killed.connect(_on_killed)
	_battle.bagged.connect(_on_bagged)
	_battle.finished.connect(_on_finished)

# Wywołać raz na początku nocy.
func setup(player) -> void:
	_player = player
	_build_knife()
	# Gniazda i znaleziska najchętniej w ślepych zaułkach, z dala od drabiny.
	var cells: Array = _open.keys().filter(
		func(cell): return absi(cell.x - START.x) + absi(cell.y - START.y) > 1)
	cells.shuffle()
	var spots: Array = cells.filter(func(cell): return _open[cell].size() == 1) \
		+ cells.filter(func(cell): return _open[cell].size() > 1)
	for cell in spots.slice(0, NEST_COUNT):
		_add_nest(cell)
	for cell in spots.slice(NEST_COUNT, NEST_COUNT + randi_range(0, MAX_FINDS)):
		_add_find(cell)
	for cell in spots.slice(NEST_COUNT + MAX_FINDS, NEST_COUNT + MAX_FINDS + EYES):
		_add_eyes(cell)

func heal(amount: int) -> void:
	hp = mini(hp + amount, Battle.MAX_HP)

func sharpen_knife() -> void:
	_battle.damage_scale = SHARP_DAMAGE

# Mnożniki zdrowia i ugryzień szczurów (rosną co noc).
func set_difficulty(hp_scale: float, bite_scale: float) -> void:
	_battle.rat_hp_scale = hp_scale
	_battle.rat_bite_scale = bite_scale

# Koniec nocy: walka przepada, zdobyte truchła zostają.
func abort() -> void:
	_battle.abort()
	_fighting = {}

func _process(delta: float) -> void:
	_time += delta
	if occupied:
		_haunt(delta)
	var frame := int(_time / FRAME_TIME) % 2
	for nest in _nests:
		if occupied:
			for rat in nest["sprites"]:
				rat.texture = rat.get_meta("frames")[frame]
		if nest["rats"].is_empty():
			nest["wait"] -= delta
			if nest["wait"] <= 0.0:
				_fill(nest, true)

# Klimat: mrugająca lampa, piski z ciemności i oczy, które znikają, gdy podejdziesz.
func _haunt(delta: float) -> void:
	if _flicker:
		_flicker.visible = fmod(_time, 4.3) > 0.5 or fmod(_time, 0.14) < 0.07
	_squeak_left -= delta
	if _squeak_left <= 0.0:
		_squeak_left = randf_range(SQUEAK_MIN, SQUEAK_MAX)
		Sfx.play(_player, "squeak", randf_range(-24.0, -14.0))
	var here := to_local(_player.global_position)
	for eyes in _eyes:
		var flat := Vector2(eyes.position.x - here.x, eyes.position.z - here.z)
		if eyes.visible and flat.length() < EYES_FLEE:
			eyes.visible = false
		elif not eyes.visible and flat.length() > EYES_FLEE * 3.0:
			eyes.visible = true

# --- Wejście i wyjście ---

func _enter_prompt(player) -> String:
	if player.held:
		return "Właz do kanałów: potrzebne wolne ręce"
	return "[E] Zejdź do kanałów"

func _enter(player) -> void:
	if not player.held:
		_transition(_descend.bind(player))

# Zmiana miejsca "po ciemku": na czas ściemniania gracz stoi.
func _transition(action: Callable) -> void:
	_player.busy = true
	Fade.through(self, func():
		_player.busy = false
		action.call())

func _descend(player) -> void:
	occupied = true
	_tunnel.visible = true
	_trip_loot.clear()
	_torch_before = player.torch.visible
	player.torch.visible = true
	_knife.visible = true
	_move_player(to_global(ENTRY), PI)
	Sfx.play(player, "switch")

func _leave() -> void:
	occupied = false
	_tunnel.visible = false
	_player.torch.visible = _torch_before
	_knife.visible = false
	_move_player(YARD_SPOT, 0.0)
	Sfx.play(_player, "switch")

func _move_player(at: Vector3, yaw: float) -> void:
	_player.velocity = Vector3.ZERO
	_player.global_position = at
	_player.rotation.y = yaw
	_player.cam.rotation.x = 0.0

# --- Gniazda i walka ---

func _add_nest(cell: Vector2i) -> void:
	# "open" to kierunek korytarza, z którego się podchodzi.
	var toward: Vector2i = _open[cell].pick_random() - cell
	var open := Vector3(toward.x, 0, toward.y)
	var at := _center(cell) - open * NEST_BACK
	var spot := Hotspot.new()
	var nest := {"spot": spot, "open": open, "rats": [], "sprites": [], "wait": 0.0}
	spot.setup(at + Vector3(0, 0.45, 0), Vector3(1.4, 0.9, 1.4),
		_nest_prompt.bind(nest), _fight.bind(nest))
	add_child(spot)
	B.ball(_tunnel, at + Vector3(0, 0.05, 0), Vector3(1.1, 0.22, 0.9),
		B.mat("karton", Color(0.6, 0.55, 0.5), 3.0))
	_nests.append(nest)
	_fill(nest)

# "late": gniazdo zapełnia się ponownie. Małych szczurów już wtedy nie ma, tylko tłuste i wielkie.
func _fill(nest: Dictionary, late := false) -> void:
	var rats: Array[StringName] = []
	for i in randi_range(1, LATE_GROUP if late else MAX_GROUP):
		rats.append(&"tlusty" if late or randf() < FAT_CHANCE else &"zwykly")
	if randf() < (LATE_BIG_CHANCE if late else BIG_CHANCE):
		rats = [&"wielki"]
	elif randf() < gold_chance:
		gold_chance = 0.0
		rats[-1] = &"zloty"
		message.emit("W kanałach coś błysnęło na złoto...")
	nest["rats"] = rats
	_show_nest(nest)

# Sprite'y w gnieździe odpowiadają szczurom, które w nim zostały.
func _show_nest(nest: Dictionary) -> void:
	for sprite in nest["sprites"]:
		sprite.queue_free()
	nest["sprites"] = []
	var rats: Array = nest["rats"]
	var center: Vector3 = nest["spot"].position
	for i in rats.size():
		var kind: Dictionary = Battle.KINDS[rats[i]]
		var sprite := Sprite3D.new()
		var frames := [
			load("res://Textures/szczury/%s_0.png" % kind["texture"]),
			load("res://Textures/szczury/%s_1.png" % kind["texture"])]
		sprite.set_meta("frames", frames)
		sprite.texture = frames[0]
		sprite.pixel_size = 0.012 * kind["size"]
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.modulate = Color(0.75, 0.75, 0.7) * kind["tint"]
		sprite.flip_h = i % 2 == 1
		var open: Vector3 = nest["open"]
		var side := Vector3(open.z, 0, -open.x) # w poprzek korytarza
		sprite.position = Vector3(center.x, 0.22 + 0.03 * i, center.z) \
			+ side * (i - (rats.size() - 1) / 2.0) * 0.45 + open * (i % 2) * 0.3
		_tunnel.add_child(sprite)
		nest["sprites"].append(sprite)
	nest["spot"].collision_layer = 2 if rats else 0

func _nest_prompt(_who, nest: Dictionary) -> String:
	if &"wielki" in nest["rats"]:
		return "[E] Zaatakuj WIELKIEGO szczura"
	return "[E] Zaatakuj (szczury: %d)" % nest["rats"].size()

func _fight(_who, nest: Dictionary) -> void:
	_fighting = nest
	_player.set_busy(true)
	Fade.through(self, _begin_fight.bind(nest), 0.2)

func _begin_fight(nest: Dictionary) -> void:
	if not is_same(_fighting, nest): # w trakcie ściemniania skończyła się noc
		return
	_battle.bag_free = _player.sack == &""
	# Gracz staje przodem do gniazda; walczący szczur pojawia się nad nim (battle.gd).
	var spot: Vector3 = nest["spot"].global_position
	var foot := Vector3(spot.x, 0.1, spot.z)
	var open: Vector3 = nest["open"]
	var stand := foot + open * FIGHT_DISTANCE
	_move_player(Vector3(stand.x, ENTRY.y, stand.z), atan2(open.x, open.z))
	_player.cam.rotation.x = FIGHT_PITCH
	for sprite in nest["sprites"]:
		sprite.hide()
	_knife.position = KNIFE_FIGHT
	_battle.knife = _knife
	_battle.start(nest["rats"], hp, foot)

func _on_killed(kind: StringName) -> void:
	_fighting["rats"].erase(kind)
	_trip_loot.append(kind)
	_add_loot(kind, 1)
	if kind == &"zloty":
		gold_taken.emit()

func _add_loot(kind: StringName, count: int) -> void:
	if kind == &"wielki":
		_player.add_big_carcasses(count)
	else:
		_player.add_carcasses(count)

# Żywy szczur ląduje w worku gracza (złoty i tak oddaje ząb).
func _on_bagged(kind: StringName) -> void:
	_fighting["rats"].erase(kind)
	_player.set_sack(&"szczur")
	if kind == &"zloty":
		gold_taken.emit()

func _on_finished(result: StringName) -> void:
	var nest := _fighting
	_fighting = {}
	hp = _battle.hp
	nest["wait"] = RESPAWN_TIME
	_show_nest(nest)
	_knife.position = KNIFE_REST
	_player.set_busy(false)
	if result == &"lost":
		hp = DEFEAT_HP
		# Przepada losowa połowa truchł z tego zejścia.
		_trip_loot.shuffle()
		var lost := ceili(_trip_loot.size() / 2.0)
		for kind in _trip_loot.slice(0, lost):
			_add_loot(kind, -1)
		_transition(_leave)
		message.emit("Szczury cię pogoniły! Zgubione truchła: %d" % lost)

# --- Budowa ---

func _build_manhole() -> void:
	var at := to_local(MANHOLE)
	var metal := B.mat("metal_brazowy", Color(0.8, 0.8, 0.8), 3.0)
	B.cyl(self, at + Vector3(0, 0.02, 0), 0.5, 0.03, metal, Vector3.ZERO, -1.0, 12)
	B.cyl(self, at + Vector3(0, 0.04, 0), 0.38, 0.02, B.mat("", Color(0.02, 0.02, 0.02)), Vector3.ZERO, -1.0, 12)
	for x in [-0.22, 0.0, 0.22]:
		B.box(self, at + Vector3(x, 0.056, 0), Vector3(0.06, 0.015, 0.7), metal)
	B.label(self, at + Vector3(0, 0.55, 0), "KANAŁY", 40, Color(0.7, 1, 0.6), 90, 0.0024).double_sided = true
	var spot := Hotspot.new()
	spot.setup(at + Vector3(0, 0.2, 0), Vector3(1.0, 0.4, 1.0), _enter_prompt, _enter)
	add_child(spot)

func _build_tunnel() -> void:
	add_child(_tunnel)
	_tunnel.visible = false # rysowany tylko, gdy gracz jest na dole
	_build_walls()
	_build_lamps()
	_build_details()
	# drabina do wyjścia
	var metal := B.mat("metal_ciemny", Color(1.4, 1.4, 1.4), 3.0)
	for x in [-0.28, 0.28]:
		B.box(_tunnel, Vector3(x, HEIGHT / 2, 0.12), Vector3(0.06, HEIGHT, 0.06), metal)
	for i in 9:
		B.box(_tunnel, Vector3(0, 0.25 + i * 0.32, 0.12), Vector3(0.56, 0.04, 0.04), metal)
	B.label(_tunnel, Vector3(0, 2.2, 0.17), "WYJŚCIE", 48, Color(0.9, 0.95, 0.7), 0, 0.0028)
	var ladder := Hotspot.new()
	ladder.setup(Vector3(0, 1.2, 0.25), Vector3(0.9, 2.0, 0.35), _ladder_prompt, _climb_out)
	add_child(ladder)

# --- Labirynt ---

# Losowy labirynt: kopie korytarze w głąb, aż odwiedzi wszystkie pola, i dobija kilka pętli.
func _dig_maze() -> void:
	for x in COLUMNS:
		for y in ROWS:
			_open[Vector2i(x, y)] = []
	var seen := {START: true}
	var path: Array[Vector2i] = [START]
	while not path.is_empty():
		var cell: Vector2i = path.back()
		var fresh := _neighbours(cell).filter(func(other): return not seen.has(other))
		if fresh.is_empty():
			path.pop_back()
			continue
		var next: Vector2i = fresh.pick_random()
		_connect(cell, next)
		seen[next] = true
		path.append(next)
	var cells: Array = _open.keys()
	cells.shuffle()
	var extra := EXTRA_PASSAGES
	for cell in cells:
		var shut := _neighbours(cell).filter(func(other): return not other in _open[cell])
		if extra > 0 and not shut.is_empty():
			_connect(cell, shut.pick_random())
			extra -= 1

func _neighbours(cell: Vector2i) -> Array:
	return SIDES.map(func(side): return cell + side).filter(func(other): return _open.has(other))

func _connect(a: Vector2i, b: Vector2i) -> void:
	_open[a].append(b)
	_open[b].append(a)

# Środek pola na podłodze.
func _center(cell: Vector2i) -> Vector3:
	return Vector3((cell.x - START.x) * CELL, 0, (cell.y + 0.5) * CELL)

func _build_walls() -> void:
	var wall := B.mat("cegla_szara", Color(0.34, 0.4, 0.34), 0.8)
	var floor_mat := B.mat("beton", Color(0.25, 0.27, 0.23), 0.7)
	var size := Vector3(COLUMNS * CELL, 0.2, ROWS * CELL)
	var middle := Vector3(0, 0, size.z / 2)
	B.box(_tunnel, middle + Vector3(0, -0.1, 0), size, floor_mat)
	B.solid(_tunnel, middle + Vector3(0, -0.1, 0), size)
	B.box(_tunnel, middle + Vector3(0, HEIGHT + 0.1, 0), size, wall)
	for cell in _open:
		for side in SIDES:
			var other: Vector2i = cell + side
			# Ściana wewnętrzna jest wspólna, więc stawia ją tylko jedno z dwóch pól.
			if other in _open[cell] or (_open.has(other) and side.x + side.y < 0):
				continue
			var at := _center(cell) + Vector3(side.x, 0, side.y) * CELL / 2 + Vector3(0, HEIGHT / 2, 0)
			var shape := Vector3(0.2, HEIGHT, CELL) if side.x != 0 else Vector3(CELL, HEIGHT, 0.2)
			B.box(_tunnel, at, shape, wall)
			B.solid(_tunnel, at, shape)
	# słupy w narożnikach zakrywają łączenia ścian
	for x in COLUMNS + 1:
		for y in ROWS + 1:
			B.box(_tunnel, Vector3((x - START.x - 0.5) * CELL, HEIGHT / 2, y * CELL),
				Vector3(0.28, HEIGHT, 0.28), wall)

# Tylko kilka słabych lamp (jedna mruga); resztę musi oświetlić latarka.
func _build_lamps() -> void:
	var cells: Array = _open.keys().filter(func(cell): return cell != START)
	cells.shuffle()
	var lit: Array = [START] + cells.slice(0, LAMPS - 1)
	for cell in lit:
		var at := _center(cell)
		B.box(_tunnel, at + Vector3(0, HEIGHT - 0.04, 0), Vector3(0.2, 0.08, 0.2),
			B.glow(Color(0.36, 0.5, 0.26)))
		var lamp := B.light(_tunnel, at + Vector3(0, HEIGHT - 0.4, 0), Color(0.6, 0.8, 0.4), 0.35, 3.6)
		if cell != START:
			_flicker = lamp

# Losowe drobiazgi: kałuże i ściek na podłodze, rzeczy przy ścianach. Nic nie blokuje przejścia.
func _build_details() -> void:
	var water := B.mat("", Color(0.04, 0.1, 0.06))
	var drawn := 0
	for cell in _open:
		var at := _center(cell)
		for other in _open[cell]:
			# rynsztok między częścią pól
			if other > cell and randf() < 0.55:
				var along: bool = other.x != cell.x
				drawn += 1
				B.box(_tunnel, (at + _center(other)) / 2 + Vector3(0, 0.002 + drawn % 5 * 0.0006, 0),
					Vector3(CELL, 0.006, 0.55) if along else Vector3(0.55, 0.006, CELL), water)
		if randf() < 0.7:
			B.on_floor(_tunnel, ["kaluza", "brud", "tluszcz", "smieci"].pick_random(),
				at + Vector3(randf_range(-0.9, 0.9), 0.014, randf_range(-0.9, 0.9)),
				randf_range(0.7, 1.5), randf() * 360.0)
		for side in SIDES:
			# ściana z drabiną zostaje pusta
			if not cell + side in _open[cell] and not (cell == START and side == Vector2i(0, -1)):
				_decorate_wall(at, Vector3(side.x, 0, side.y))
	for i in 4:
		_add_drip(_center(_open.keys().pick_random())
			+ Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8)))

# "out" wskazuje od środka pola w stronę ściany.
func _decorate_wall(center: Vector3, out: Vector3) -> void:
	var side := Vector3(out.z, 0, -out.x) # wzdłuż ściany
	var yaw := rad_to_deg(atan2(-out.x, -out.z))
	var face := center + out * (CELL / 2 - 0.11)
	var near := center + out * (CELL / 2 - 0.35) # tuż przed ścianą
	var offset := side * randf_range(-0.9, 0.9)
	var rust := B.mat("metal_brazowy", Color(0.6, 0.6, 0.6), 2.0)
	var lying := Vector3(0, yaw, 90) # walec leżący wzdłuż ściany
	match randi() % 11:
		0:
			B.on_wall(_tunnel, "grzyb", face + offset + Vector3(0, randf_range(0.6, 1.8), 0),
				Vector2(1.5, 1.2), yaw)
		1:
			B.on_wall(_tunnel, "pajeczyna", face + side * 1.0 + Vector3(0, HEIGHT - 0.5, 0),
				Vector2(0.9, 0.9), yaw)
		2: # rury poziome
			var height := randf_range(1.7, 2.5)
			for i in randi_range(1, 2):
				B.cyl(_tunnel, center + out * (CELL / 2 - 0.2) + Vector3(0, height - i * 0.24, 0),
					0.08, CELL - 0.3, rust, lying)
		3: # rura pionowa z zaciekiem
			B.cyl(_tunnel, center + out * (CELL / 2 - 0.22) + offset + Vector3(0, HEIGHT / 2, 0),
				0.1, HEIGHT, rust)
			B.on_floor(_tunnel, "kaluza", near + offset + Vector3(0, 0.017, 0), 0.8, randf() * 360.0)
		4: # kartony
			var box := B.mat("karton", Color(0.55, 0.5, 0.45), 3.0)
			for i in randi_range(1, 3):
				var height := randf_range(0.22, 0.4)
				B.box(_tunnel, near + offset + side * (i * 0.3 - 0.4) + Vector3(0, height / 2, 0),
					Vector3(0.34, height, 0.3), box, Vector3(0, randf() * 90.0, 0))
		5: # beczka
			var metal := B.mat(["metal_zielony", "metal_czerwony", "metal_zolty"].pick_random(),
				Color(0.45, 0.45, 0.4), 2.0)
			B.cyl(_tunnel, near + offset + Vector3(0, 0.42, 0), 0.26, 0.84, metal, Vector3.ZERO, -1.0, 9)
		6: # kości
			var bone := B.mat("", Color(0.55, 0.52, 0.42))
			for i in 5:
				B.cyl(_tunnel, near + offset + side * randf_range(-0.35, 0.35) + Vector3(0, 0.03, 0),
					0.022, randf_range(0.16, 0.34), bone, Vector3(0, randf() * 180.0, 90))
			B.ball(_tunnel, near + offset + Vector3(0, 0.09, 0), Vector3(0.2, 0.17, 0.2), bone)
		7: # napis
			var scrawl := B.label(_tunnel, face + offset + Vector3(0, randf_range(1.1, 1.7), 0),
				SCRAWLS.pick_random(), 64, Color(0.55, 0.08, 0.05) if randf() < 0.5
				else Color(0.6, 0.62, 0.55), yaw, 0.0036)
			scrawl.shaded = true
			scrawl.rotation_degrees.z = randf_range(-9.0, 9.0)
		8: # wylot rury ze szlamem
			var hole := face + offset + Vector3(0, 0.7, 0)
			B.cyl(_tunnel, hole - out * 0.04, 0.28, 0.14, rust, Vector3(90, yaw, 0), -1.0, 9)
			B.cyl(_tunnel, hole - out * 0.1, 0.2, 0.05, B.mat("", Color(0.01, 0.01, 0.01)),
				Vector3(90, yaw, 0), -1.0, 9)
			B.on_wall(_tunnel, "sos_plama", face + offset + Vector3(0, 0.3, 0), Vector2(0.35, 0.7),
				yaw).transparency = 0.3
		9: # zwisające łańcuchy
			var chain := B.mat("metal_ciemny", Color.WHITE, 4.0)
			for i in randi_range(1, 3):
				var length := randf_range(0.5, 1.3)
				B.box(_tunnel, near + offset + side * i * 0.18 + Vector3(0, HEIGHT - length / 2, 0),
					Vector3(0.025, length, 0.025), chain)
		_: # goła ściana
			pass

# Kropla spadająca z sufitu, w kółko.
func _add_drip(at: Vector3) -> void:
	var drop := B.box(_tunnel, at + Vector3(0, HEIGHT, 0), Vector3(0.025, 0.07, 0.025),
		B.glow(Color(0.25, 0.4, 0.32)))
	var tween := drop.create_tween().set_loops()
	tween.tween_interval(randf_range(1.0, 3.5))
	tween.tween_property(drop, "position:y", 0.03, 0.55).from(HEIGHT).set_ease(Tween.EASE_IN) \
		.set_trans(Tween.TRANS_QUAD)

# --- Znaleziska i oczy ---

# Drobniaki albo bandaż leżące w zaułku; raz na noc.
func _add_find(cell: Vector2i) -> void:
	var at := _center(cell)
	var bandage := randf() < BANDAGE_FIND_CHANCE
	var model := B.group(_tunnel, at, randf() * 360.0)
	if bandage:
		B.cyl(model, Vector3(0, 0.07, 0), 0.07, 0.12, B.glow(Color(0.5, 0.5, 0.45)))
		B.box(model, Vector3(0, 0.07, 0.072), Vector3(0.02, 0.07, 0.005), B.glow(Color(0.5, 0.05, 0.03)))
	else:
		var gold := B.glow(Color(0.55, 0.42, 0.1))
		for i in 6:
			B.cyl(model, Vector3(randf_range(-0.14, 0.14), 0.02 + i * 0.006, randf_range(-0.14, 0.14)),
				0.05, 0.014, gold)
	var spot := Hotspot.new()
	spot.setup(at + Vector3(0, 0.2, 0), Vector3(0.7, 0.4, 0.7),
		func(_who): return "[E] Weź: " + ("bandaż" if bandage else "drobniaki"),
		func(_who):
			model.queue_free()
			spot.queue_free()
			loot_found.emit(&"bandage" if bandage else &"coins",
				1 if bandage else randi_range(COINS_MIN, COINS_MAX)))
	add_child(spot)

func _add_eyes(cell: Vector2i) -> void:
	var toward: Vector2i = _open[cell].pick_random() - cell
	var open := Vector3(toward.x, 0, toward.y)
	var eyes := B.group(_tunnel, _center(cell) - open * 1.25 + Vector3(0, randf_range(0.15, 0.5), 0),
		rad_to_deg(atan2(open.x, open.z)))
	for x in [-0.07, 0.07]:
		B.box(eyes, Vector3(x, 0, 0), Vector3(0.035, 0.025, 0.01), B.glow(Color(0.9, 0.15, 0.05)))
	_eyes.append(eyes)

func _ladder_prompt(_who) -> String:
	return "[E] Wyjdź na górę"

func _climb_out(_who) -> void:
	_transition(_leave)

# Low-poly ręka z nożem w prawym dolnym rogu widoku. Kolory są płaskie (bez cieniowania),
# bo latarka tuż przy kamerze prześwietlałaby bryły; ściany mają ciemniejsze odcienie.
func _build_knife() -> void:
	_player.cam.add_child(_knife)
	_knife.position = KNIFE_REST
	_knife.rotation_degrees = Vector3(15, 25, 0)
	var skin := B.glow(Color(0.34, 0.23, 0.17))
	var skin_dark := B.glow(Color(0.23, 0.15, 0.12))
	var sleeve := B.glow(Color(0.07, 0.09, 0.1))
	var cuff := B.glow(Color(0.12, 0.13, 0.12))
	var grip := B.glow(Color(0.13, 0.08, 0.05))
	var steel := B.glow(Color(0.33, 0.36, 0.38))
	var edge := B.glow(Color(0.58, 0.62, 0.62))
	var guard := B.glow(Color(0.2, 0.17, 0.09))
	# rękaw i mankiet
	B.box(_knife, Vector3(0.045, -0.09, 0.2), Vector3(0.095, 0.095, 0.2), sleeve, Vector3(24, 14, 0))
	B.box(_knife, Vector3(0.024, -0.052, 0.105), Vector3(0.088, 0.088, 0.035), cuff, Vector3(24, 14, 0))
	# dłoń, palce wokół rękojeści i kciuk
	B.box(_knife, Vector3(0.014, -0.018, 0.045), Vector3(0.055, 0.07, 0.085), skin, Vector3(12, 8, 0))
	for i in 3:
		B.box(_knife, Vector3(-0.018, -0.03, 0.012 + i * 0.026), Vector3(0.045, 0.028, 0.023),
			skin if i != 1 else skin_dark, Vector3(0, 0, -14))
	B.box(_knife, Vector3(-0.002, 0.032, 0.018), Vector3(0.028, 0.022, 0.065), skin_dark, Vector3(-8, 12, 0))
	# rękojeść, jelec, ostrze ze szlifem i czubek
	B.box(_knife, Vector3(0, 0, 0.0), Vector3(0.026, 0.038, 0.12), grip)
	B.box(_knife, Vector3(0, 0.004, -0.068), Vector3(0.026, 0.092, 0.018), guard)
	B.box(_knife, Vector3(0, 0.008, -0.165), Vector3(0.009, 0.05, 0.18), steel)
	B.box(_knife, Vector3(0, -0.014, -0.165), Vector3(0.011, 0.012, 0.18), edge)
	var tip := B.cyl(_knife, Vector3(0, 0.008, -0.29), 0.025, 0.07, steel, Vector3(-90, 0, 0), 0.0, 4)
	tip.scale.x = 0.25
	_knife.visible = false
