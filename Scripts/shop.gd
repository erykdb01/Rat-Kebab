extends CanvasLayer
# Hurtownia: zamówienie płacone ze wspólnej kasy. W nocy ([P], "live") koszyk wysyła się
# kurierem; po nocy zamówienie przyjdzie następnej nocy. Stan kuriera opisuje game.gd ("status").

signal ordered(order: Dictionary, cost: int) # po nocy; order = {id: liczba}
signal sent(cost: int) # w nocy: "Wyślij kuriera"
signal closed

const Ui = preload("res://Scripts/pixel_ui.gd")
# "once" = ulepszenie kupowane raz na grę; "pack" = porcje składnika w jednej sztuce zamówienia.
const ITEMS := {
	&"bandage": {"name": "Bandaż", "price": 20, "once": false,
		"info": "Opatrunek [H]: dużo zdrowia."},
	&"real_meat": {"name": "Prawdziwe mięso (porcja)", "price": 60, "once": false,
		"info": "Dla sanepidu: tylko za nie nie wlepi mandatu."},
	&"tortilla_s": {"name": "Małe tortille (5 szt.)", "price": 10, "once": false, "pack": 5,
		"info": "Zapas przechodzi na kolejne noce."},
	&"tortilla_m": {"name": "Średnie tortille (5 szt.)", "price": 15, "once": false, "pack": 5,
		"info": "Zapas przechodzi na kolejne noce."},
	&"tortilla_l": {"name": "Duże tortille (5 szt.)", "price": 20, "once": false, "pack": 5,
		"info": "Zapas przechodzi na kolejne noce."},
	&"salad": {"name": "Surówka (10 porcji)", "price": 10, "once": false, "pack": 10,
		"info": "Zapas przechodzi na kolejne noce."},
	&"sauce": {"name": "Sos (10 porcji)", "price": 10, "once": false, "pack": 10,
		"info": "Zapas przechodzi na kolejne noce."},
	&"knife": {"name": "Ostrzejszy nóż", "price": 80, "once": true,
		"info": "Mocniejsze ciosy w kanałach."},
	&"grinder": {"name": "Szybsza maszynka", "price": 60, "once": true,
		"info": "Mieli dużo szybciej i rzadziej się zacina."},
}

var money := 0 # ustawić przed dodaniem do sceny
var rent := 0
var bandage_price: int = ITEMS[&"bandage"]["price"] # drożeje co noc
var owned: Array = [] # kupione (albo już zamówione) ulepszenia
var cart := {} # koszyk; game.gd podaje swój, więc przetrwa zamknięcie sklepu
var live := false # w trakcie nocy
var status := Callable() # zwraca opis kuriera (tylko "live")
var courier_home := true # "live": kurier w hurtowni, więc wyjedzie od razu
var _status := Label.new()
var _send: Button
var _rows := {} # id -> [minus, liczba, plus]
var _total := Label.new()

# Nazwy i liczby, np. "Bandaż ×2, Ostrzejszy nóż".
static func describe(order: Dictionary) -> String:
	var listed: Array[String] = []
	for id in order:
		var amount: int = order[id]
		listed.append(ITEMS[id]["name"] + (" ×%d" % amount if amount > 1 else ""))
	return ", ".join(listed)

# Dolicza "order" do "into".
static func merge(into: Dictionary, order: Dictionary) -> void:
	for id in order:
		into[id] = into.get(id, 0) + order[id]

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
	column.add_child(_centered(Ui.label(15, "Zamówienie przywiezie kurier." if live
		else "Dostawa przyjdzie w trakcie następnej nocy.")))
	# Lista jest długa, więc przewija się kółkiem myszy.
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 300.0 if live else 340.0
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	for id in ITEMS:
		_add_row(list, id)
	column.add_child(_centered(_total))
	_total.add_theme_font_size_override("font_size", 18)
	if live:
		_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_status.add_theme_font_size_override("font_size", 14)
		_status.add_theme_color_override("font_color", Ui.ACCENT)
		column.add_child(_centered(_status))
		var buttons := HBoxContainer.new()
		buttons.add_theme_constant_override("separation", 12)
		column.add_child(buttons)
		_send = Ui.button("")
		_send.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_send.pressed.connect(func(): sent.emit(cost()))
		buttons.add_child(_send)
		var close := Ui.button("Zamknij [P]")
		close.pressed.connect(_close)
		buttons.add_child(close)
	else:
		var done := Ui.button("Zatwierdź i zacznij następną noc")
		done.pressed.connect(func(): ordered.emit(cart, cost()), CONNECT_ONE_SHOT)
		column.add_child(done)
	refresh()

func _input(event: InputEvent) -> void:
	if live and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("shop")):
		get_viewport().set_input_as_handled()
		_close()

func _close() -> void:
	closed.emit()
	queue_free()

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
	var amount: int = cart.get(id, 0) + step
	if amount <= 0:
		cart.erase(id)
	else:
		cart[id] = amount
	refresh()

func cost() -> int:
	var total := 0
	for id in cart:
		total += _price(id) * cart[id]
	return total

func _price(id: StringName) -> int:
	return bandage_price if id == &"bandage" else ITEMS[id]["price"]

func refresh() -> void:
	var left := money - cost()
	for id in _rows:
		var item: Dictionary = ITEMS[id]
		var amount: int = cart.get(id, 0)
		# Kupione ulepszenie znika z listy; resztę ogranicza tylko kasa.
		var bought: bool = item["once"] and id in owned
		_rows[id][0].get_parent().visible = not bought
		var limit: int = 1 if item["once"] else 1 << 30
		_rows[id][0].disabled = amount == 0
		_rows[id][1].text = str(amount)
		_rows[id][2].disabled = bought or amount >= limit or _price(id) > left
	_total.text = "Kasa: %d zł · zamówienie: %d zł · zostaje: %d zł\nCzynsz po %s nocy: %d zł" % [
		money, cost(), left, "tej" if live else "następnej", rent]
	if live:
		_status.text = status.call()
		_send.text = "Wyślij kuriera" if courier_home else "Zamów na następny kurs"
		_send.disabled = cart.is_empty()

func _small_button(text: String) -> Button:
	var button := Ui.button(text)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size = Vector2(40, 36)
	return button

func _centered(label: Label) -> Label:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label
