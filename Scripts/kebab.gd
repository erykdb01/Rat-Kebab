extends "res://Scripts/item.gd"
# Gotowy kebab. "size" to rozmiar tortilli, "contents" to warstwy w niej od dołu.

const NAMES := {
	&"meat": "mięso", &"salad": "surówka", &"sauce": "sos",
	&"rat": "SZCZUR", &"real_meat": "PRAWDZIWE mięso",
}
# Rozmiar (nazwa tortilli) -> przymiotnik i skala modelu.
const SIZES := {&"tortilla_s": "mały", &"tortilla_m": "średni", &"tortilla_l": "duży"}
const SCALES := {&"tortilla_s": 0.78, &"tortilla_m": 1.0, &"tortilla_l": 1.22} # placek na desce
# Zwinięty kebab różni się mocniej, żeby rozmiar było widać w ręce.
const WRAP_SCALES := {&"tortilla_s": 0.68, &"tortilla_m": 1.0, &"tortilla_l": 1.42}
const REAL_MEAT = preload("res://Materials/real_meat.tres")
const FILLING_Y := 0.19
const LAYER_STEP := 0.018

var size := &"tortilla_m"
var contents: Array[StringName] = []

static func describe(ingredients: Array[StringName], separator := ", ") -> String:
	var listed: Array[String] = []
	for id in ingredients:
		listed.append(NAMES[id])
	return separator.join(listed)

# Prawdziwe mięso ma ten sam kształt co zwykłe, tylko inny kolor.
static func paint_real(node: Node) -> void:
	var meshes := node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for mesh in meshes:
		mesh.material_override = REAL_MEAT

# Wywołać raz, po dodaniu do sceny.
func setup(new_size: StringName, ingredients: Array[StringName]) -> void:
	size = new_size
	contents = ingredients
	$sauce.visible = &"sauce" in contents

	# $meat, $salad i $rat to ukryte wzory, kopiowane w kolejności składników.
	for template in [$meat, $salad, $rat]:
		template.visible = false
	var height := FILLING_Y
	for i in contents.size():
		var id := contents[i]
		if id == &"sauce":
			continue
		var real := id == &"real_meat"
		var layer: Node3D = get_node(NodePath(&"meat" if real else id)).duplicate()
		if real:
			paint_real(layer)
		layer.visible = true
		layer.position.y = height + (0.04 if id == &"rat" else 0.0)
		layer.rotate_y(i * 1.3)
		add_child(layer)
		height += LAYER_STEP

	# Skala na dzieciach: sam węzeł dostaje czystą transformację, gdy trafia do ręki.
	for part in get_children():
		part.position *= WRAP_SCALES[size]
		part.scale *= WRAP_SCALES[size]

	item_name = "Kebab %s (%s)" % [SIZES[size], describe(contents) if contents else "pusty"]
