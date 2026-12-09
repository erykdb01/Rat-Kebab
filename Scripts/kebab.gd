extends "res://Scripts/item.gd"
# Gotowy kebab. "size" to rozmiar tortilli, "contents" to jej składniki. Wygląd zależy od
# zapełnienia (liczba składników / LIMITS): im pełniejszy, tym szerszy i bardziej wypchany,
# a sos wycieka maleńkimi dziurkami (więcej porcji = więcej dziurek). Składniki wystają z
# otwartego końca w kupce, nie jeden na drugim.

const NAMES := {
	&"meat": "mięso", &"salad": "surówka", &"sauce": "sos",
	&"rat": "SZCZUR", &"real_meat": "PRAWDZIWE mięso",
}
# Rozmiar (nazwa tortilli) -> przymiotnik i skala modelu.
const SIZES := {&"tortilla_s": "mały", &"tortilla_m": "średni", &"tortilla_l": "duży"}
const SCALES := {&"tortilla_s": 0.78, &"tortilla_m": 1.0, &"tortilla_l": 1.22} # placek na desce
# Zwinięty kebab różni się mocniej, żeby rozmiar było widać w ręce.
const WRAP_SCALES := {&"tortilla_s": 0.68, &"tortilla_m": 1.0, &"tortilla_l": 1.42}
# Tyle składników mieści tortilla; każdy kolejny grozi rozwaleniem kebaba (burst_chance).
# Duży musi pomieścić gigantyczne zamówienie (customer.gd GIANT_LAYERS).
const LIMITS := {&"tortilla_s": 4, &"tortilla_m": 6, &"tortilla_l": 10}
const REAL_MEAT = preload("res://Materials/real_meat.tres")
const TORTILLA = preload("res://Materials/tortilla.tres")
const FILLING = preload("res://Materials/meat.tres") # wierzch zawiniątka, spod składników
const FILLING_Y := 0.19
const WRAP_HEIGHT := 0.2
const WRAP_TOP := 0.065
const WRAP_BOTTOM := 0.035
const WRAP_SIDES := 9
const WRAP_RINGS := 6
const CAP_DEPTH := 0.012 # wierzch farszu tyle poniżej brzegu tortilli
const MAX_HOLES := 9

var size := &"tortilla_m"
var contents: Array[StringName] = []

static func describe(ingredients: Array[StringName], separator := ", ") -> String:
	var listed: Array[String] = []
	for id in ingredients:
		listed.append(NAMES[id])
	return separator.join(listed)

# Szansa, że kolejny składnik rozwali kebaba z "count" składnikami: 0 do limitu,
# 50% przy pierwszym ponad limit, pewność przy drugim.
static func burst_chance(tortilla: StringName, count: int) -> float:
	return clampf(0.5 * (count + 1 - LIMITS[tortilla]), 0.0, 1.0)

# Prawdziwe mięso ma ten sam kształt co zwykłe, tylko inny kolor.
static func paint_real(node: Node) -> void:
	var meshes := node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for mesh in meshes:
		mesh.material_override = REAL_MEAT

# Promień zawiniątka na wysokości "f" (0 = dół, 1 = otwarty koniec).
static func _radius_at(f: float, width: float, belly: float) -> float:
	return lerpf(WRAP_BOTTOM, WRAP_TOP, f) * width * (1.0 + belly * sin(f * PI))

# Wywołać raz, po dodaniu do sceny.
func setup(new_size: StringName, ingredients: Array[StringName]) -> void:
	size = new_size
	contents = ingredients
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([size, contents])
	var full: float = minf(float(contents.size()) / LIMITS[size], 1.25)
	var width := 0.85 + 0.3 * full
	var belly := 0.22 * full
	# Przepełniony kebab jest lekko pofałdowany i wygląda, jakby miał zaraz pęknąć.
	$wrap.mesh = _wrap_mesh(width, belly, clampf((full - 0.8) * 0.15, 0.0, 0.06), rng)

	# $meat, $salad i $rat to ukryte wzory, kopiowane dla każdego składnika.
	for template in [$meat, $salad, $rat]:
		template.visible = false
	var reach := WRAP_TOP * width
	var k := 0
	for id in contents:
		if id == &"sauce":
			continue
		var real := id == &"real_meat"
		var layer: Node3D = get_node(NodePath(&"meat" if real else id)).duplicate()
		if real:
			paint_real(layer)
		layer.visible = true
		var angle := k * 2.4 + rng.randf() * 0.6
		var distance := reach * rng.randf_range(0.1, 0.6)
		var height := FILLING_Y + 0.003 * mini(k, 8) + rng.randf() * 0.012
		if id == &"rat":
			height = 0.23 + 0.006 * mini(k, 8)
			distance *= 0.4
		layer.position = Vector3(cos(angle) * distance, height, sin(angle) * distance)
		layer.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))
		layer.scale *= rng.randf_range(0.9, 1.15)
		add_child(layer)
		k += 1
	_setup_sauce(width, belly, rng)

	# Skala na dzieciach: sam węzeł dostaje czystą transformację, gdy trafia do ręki.
	for part in get_children():
		part.position *= WRAP_SCALES[size]
		part.scale *= WRAP_SCALES[size]

	item_name = "Kebab %s (%s)" % [SIZES[size], describe(contents) if contents else "pusty"]

# Kałuże sosu na wierzchu i dziurki z wyciekającym sosem; więcej porcji = więcej sosu.
func _setup_sauce(width: float, belly: float, rng: RandomNumberGenerator) -> void:
	var portions := contents.count(&"sauce")
	$sauce.visible = portions > 0
	if portions == 0:
		return
	var drop_mesh: Mesh = $sauce/drop0.mesh
	var drip_mesh: Mesh = $sauce/drip0.mesh
	for node in $sauce.get_children():
		if node.name.begins_with("drip") or node.name.begins_with("drop"):
			node.visible = false # zastąpione dziurkami poniżej
	var pools := [$sauce/pool0, $sauce/pool1, $sauce/pool2]
	for i in pools.size():
		pools[i].visible = portions > i
		pools[i].scale.x *= width
		pools[i].scale.z *= width
	$sauce/lip.position.z = WRAP_TOP * width - 0.007
	for i in mini(1 + 2 * portions, MAX_HOLES):
		var f := rng.randf_range(0.2, 0.85)
		var angle := rng.randf() * TAU
		var length := rng.randf_range(0.25, 0.8)
		var out := _radius_at(f, width, belly) + 0.003
		var blob := MeshInstance3D.new()
		blob.mesh = drop_mesh
		blob.scale = Vector3.ONE * rng.randf_range(0.7, 1.0) * (1.0 + 0.1 * portions)
		blob.position = Vector3(cos(angle) * out, f * WRAP_HEIGHT, sin(angle) * out)
		$sauce.add_child(blob)
		var drip := MeshInstance3D.new()
		drip.mesh = drip_mesh
		drip.scale = Vector3(0.45, length, 0.45)
		var low := _radius_at(maxf(f - 0.25 * length, 0.02), width, belly) + 0.004
		drip.position = Vector3(cos(angle) * low, f * WRAP_HEIGHT - 0.05 * length, sin(angle) * low)
		$sauce.add_child(drip)

# Zawiniątko: ścięty stożek poszerzony w środku, z nierównościami przy przepełnieniu.
# Boki z gładkim cieniowaniem, denko z tortilli i wierzch z farszem (bez nich widać wnętrze).
func _wrap_mesh(width: float, belly: float, lumps: float, rng: RandomNumberGenerator) -> ArrayMesh:
	var points: Array = []
	for r in WRAP_RINGS + 1:
		var f := float(r) / WRAP_RINGS
		var row: Array[Vector3] = []
		for s in WRAP_SIDES:
			var angle := TAU * s / WRAP_SIDES
			var radius := _radius_at(f, width, belly)
			if r > 0 and r < WRAP_RINGS:
				radius *= 1.0 + rng.randf_range(-lumps, lumps)
			row.append(Vector3(cos(angle) * radius, (f - 0.5) * WRAP_HEIGHT, sin(angle) * radius))
		points.append(row)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(TORTILLA)
	surface.set_smooth_group(0)
	for r in WRAP_RINGS:
		for s in WRAP_SIDES:
			var next := (s + 1) % WRAP_SIDES
			var a: Vector3 = points[r][s]
			var b: Vector3 = points[r][next]
			var c: Vector3 = points[r + 1][next]
			var d: Vector3 = points[r + 1][s]
			for vertex in [a, b, c, a, c, d]:
				surface.add_vertex(vertex)
	# Denko.
	var bottom := Vector3(0, -0.5 * WRAP_HEIGHT, 0)
	for s in WRAP_SIDES:
		surface.add_vertex(bottom)
		surface.add_vertex(points[0][(s + 1) % WRAP_SIDES])
		surface.add_vertex(points[0][s])
	surface.index()
	surface.generate_normals()
	var mesh := surface.commit()
	# Wierzch z farszem, lekko zagłębiony (osobna powierzchnia z innym materiałem).
	var cap := SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	cap.set_material(FILLING)
	var top: Array[Vector3] = []
	for s in WRAP_SIDES:
		top.append(points[WRAP_RINGS][s] * Vector3(0.97, 1.0, 0.97) - Vector3(0, CAP_DEPTH * 0.3, 0))
	var center := Vector3(0, 0.5 * WRAP_HEIGHT - CAP_DEPTH, 0)
	for s in WRAP_SIDES:
		cap.add_vertex(center)
		cap.add_vertex(top[s])
		cap.add_vertex(top[(s + 1) % WRAP_SIDES])
	cap.generate_normals()
	return cap.commit(mesh)
