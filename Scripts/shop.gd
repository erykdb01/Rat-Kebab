extends CanvasLayer
# Sklep po nocy: zamówienie płacone ze wspólnej kasy. Kurier przynosi je następnej nocy.

signal ordered(order: Dictionary, cost: int) # order = {id: liczba}

const Ui = preload("res://Scripts/pixel_ui.gd")
const MAX_COUNT := 9
# "once" = ulepszenie kupowane raz na grę.
const ITEMS := {
	&"bandage": {"name": "Bandaż", "price": 20, "once": false,
		"info": "Opatrunek [H]: dużo zdrowia."},
	&"real_meat": {"name": "Prawdziwe mięso (porcja)", "price": 60, "once": false,
		"info": "Dla sanepidu: tylko za nie nie wlepi mandatu."},
	&"knife": {"name": "Ostrzejszy nóż", "price": 80, "once": true,
		"info": "Mocniejsze ciosy w kanałach."},
	&"grinder": {"name": "Szybsza maszynka", "price": 60, "once": true,
		"info": "Mieli dużo szybciej i rzadziej się zacina."},
}

var money := 0 # ustawić przed dodaniem do sceny
var rent := 0
var rent_label := "Czynsz po ostatniej nocy"
var bandage_price: int = ITEMS[&"bandage"]["price"] # w trybie Endless drożeje
var owned: Array = [] # kupione już ulepszenia
var _order := {}
var _rows := {} # id -> [minus, liczba, plus]
var _total := Label.new()

# Nazwy i liczby, np. "Bandaż ×2, Ostrzejszy nóż".
static func describe(order: Dictionary) -> String:
	var listed: Array[String] = []
	for id in order:
		var amount: int = order[id]
		listed.append(ITEMS[id]["name"] + (" ×%d" % amount if amount > 1 else ""))
	return ", ".join(listed)

func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	var back := ColorRect.new()
	back.color = Color(0.015, 0.018, 0.012, 0.97)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.theme = Ui.theme()
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Ui.frame(Ui.BACK, Ui.BORDER, 22.0))
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 680.0
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	column.add_child(_centered(Ui.label(28, "HURTOWNIA FRANCZYZY")))
	column.add_child(_centered(Ui.label(15, "Dostawa przyjdzie w trakcie następnej nocy.")))
	for id in ITEMS:
		_add_row(column, id)
	column.add_child(_centered(_total))
	_total.add_theme_font_size_override("font_size", 18)
	var done := Ui.button("Zatwierdź i zacznij następną noc")
	done.pressed.connect(func(): ordered.emit(_order, _cost()), CONNECT_ONE_SHOT)
	column.add_child(done)
	_refresh()

func _add_row(parent: Node, id: StringName) -> void:
	var item: Dictionary = ITEMS[id]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	texts.add_child(Ui.label(18, "%s  –  %d zł" % [item["name"], _price(id)]))
	var info := Ui.label(13, item["info"])
	info.modulate = Color(0.65, 0.65, 0.6)
	texts.add_child(info)
	var minus := _small_button("-")
	var count := _centered(Ui.label(18))
	count.custom_minimum_size.x = 76.0
	var plus := _small_button("+")
	minus.pressed.connect(_change.bind(id, -1))
	plus.pressed.connect(_change.bind(id, 1))
	for node in [minus, count, plus]:
		row.add_child(node)
	_rows[id] = [minus, count, plus]

func _change(id: StringName, step: int) -> void:
	var amount: int = _order.get(id, 0) + step
	if amount <= 0:
		_order.erase(id)
	else:
		_order[id] = amount
	_refresh()

func _cost() -> int:
	var cost := 0
	for id in _order:
		cost += _price(id) * _order[id]
	return cost

func _price(id: StringName) -> int:
	return bandage_price if id == &"bandage" else ITEMS[id]["price"]

func _refresh() -> void:
	var left := money - _cost()
	for id in _rows:
		var item: Dictionary = ITEMS[id]
		var amount: int = _order.get(id, 0)
		var bought: bool = id in owned
		var limit := 1 if item["once"] else MAX_COUNT
		_rows[id][0].disabled = amount == 0
		_rows[id][1].text = "masz" if bought else str(amount)
		_rows[id][2].disabled = bought or amount >= limit or _price(id) > left
	_total.text = "Kasa: %d zł · zamówienie: %d zł · zostaje: %d zł\n%s: %d zł" % [
		money, _cost(), left, rent_label, rent]

func _small_button(text: String) -> Button:
	var button := Ui.button(text)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size = Vector2(40, 36)
	return button

func _centered(label: Label) -> Label:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label
