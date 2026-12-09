extends CanvasLayer
# Interfejs w grze, na szyldach: u góry po prawej zegar, kasa i ocena lokalu, u dołu po prawej
# zdrowie i zapasy, po lewej zasada nocy, na środku celownik, podpowiedź i kropki postępu.

const Ui = preload("res://Scripts/pixel_ui.gd")
const Stars = preload("res://Scripts/stars.gd")
const WorkDots = preload("res://Scripts/work_dots.gd")
const Fade = preload("res://Scripts/fade.gd")
const AIM_COLOR := Color(1, 1, 1, 0.8)
const AIM_ACTIVE := Color(1, 0.62, 0.15)
const CORNER_WIDTH := 340.0
const MARGIN := 3.0 # wewnętrzny odstęp szyldów
const RULE_WIDTH := 210.0
const RULE_TOP := 0.3 # wysokość szyldu z zasadą (część ekranu)

var _clock := Ui.label(12)
var _money := Ui.label(12)
var _stars := Stars.new()
var _rating := Ui.label(12)
var _payment := Ui.label(14)
var _inventory := Ui.label(11)
var _prompt := Ui.label(12)
var _warning := Ui.label(14)
var _message := Ui.label(13)
var _rule := Ui.label(11)
var _dots := WorkDots.new()
var _payment_plate: PanelContainer
var _inventory_plate: PanelContainer
var _prompt_plate: PanelContainer
var _warning_plate: PanelContainer
var _message_plate: PanelContainer
var _rule_plate: PanelContainer
var _payment_tween: Tween
var _message_tween: Tween

@onready var crosshair: ColorRect = $Crosshair

func _ready() -> void:
	var top := _corner(false)
	var status := _plate(top)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	status.add_child(column)
	for label in [_clock, _money]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		column.add_child(label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	_stars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_stars)
	row.add_child(_rating)
	_payment_plate = _plate(top, _payment)

	_inventory_plate = _plate(_corner(true), _inventory)
	_inventory.add_theme_color_override("font_color", Color(1, 0.8, 0.68))

	_prompt_plate = _plate(_strip(0.5, 30.0, false), _prompt, Ui.PLATE_BORDER, 1.0)
	_warning_plate = _plate(_strip(1.0, -52.0, true), _warning, Ui.DANGER)
	_warning.add_theme_color_override("font_color", Color(1, 0.5, 0.4))
	_message_plate = _plate(_strip(0.0, 108.0, false), _message, Ui.ACCENT)
	_message.add_theme_color_override("font_color", Color(1, 0.85, 0.45))
	_rule_plate = _plate(_side(), _rule, Ui.ACCENT)
	_rule_plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_rule.custom_minimum_size.x = RULE_WIDTH
	_rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rule.add_theme_color_override("font_color", Color(1, 0.85, 0.45))
	for label in [_prompt, _warning, _message]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_dots)
	_dots.hide()

# Pusta nazwa chowa kropki; "progress" 0..1.
func show_work(title: String, progress: float) -> void:
	_dots.visible = not title.is_empty()
	_dots.progress = progress

func show_prompt(text: String) -> void:
	_fill(_prompt_plate, _prompt, text)
	# Celownik zmienia kolor, gdy pod [E] coś naprawdę da się zrobić.
	crosshair.color = AIM_ACTIVE if text.begins_with("[E]") else AIM_COLOR

func show_money(amount: int, rent: int) -> void:
	_money.text = "Kasa: %d zł / czynsz: %d zł" % [amount, rent]

func show_rating(value: float) -> void:
	_stars.value = value
	_rating.text = "%.1f" % value

# Ważna wiadomość na górze ekranu, znika po "time" sekundach.
func show_message(text: String, time: float) -> void:
	_fill(_message_plate, _message, text)
	if _message_tween:
		_message_tween.kill()
	Fade.pop(_message_plate)
	_message_tween = create_tween()
	_message_tween.tween_property(_message_plate, "modulate:a", 0.0, 0.8).set_delay(time)

# Zasada nocy na szyldzie po lewej; pusta chowa szyld.
func show_rule(text: String) -> void:
	_fill(_rule_plate, _rule, "" if text.is_empty() else "ZASADA NOCY\n" + text)
	if _rule_plate.visible:
		Fade.pop(_rule_plate)

func show_clock(text: String) -> void:
	_clock.text = text

# Zdrowie, bandaże, truchła i worek.
func show_inventory(text: String) -> void:
	_fill(_inventory_plate, _inventory, text)

func show_warning(text: String) -> void:
	_fill(_warning_plate, _warning, text)

# "+X zł" (albo mandat na czerwono) pod kasą, znika po chwili.
func show_payment(amount: int) -> void:
	_payment.text = "%+d zł" % amount
	_payment.add_theme_color_override("font_color",
		Color(0.55, 1, 0.5) if amount >= 0 else Color(1, 0.4, 0.32))
	_payment_plate.modulate.a = 1.0
	_payment_plate.show()
	if _payment_tween:
		_payment_tween.kill()
	_payment_tween = create_tween()
	_payment_tween.tween_property(_payment_plate, "modulate:a", 0.0, 0.6).set_delay(1.8)
	_payment_tween.tween_callback(_payment_plate.hide)

# Szyld z napisem; pusty napis go chowa.
func _fill(plate: PanelContainer, label: Label, text: String) -> void:
	if label.text == text and plate.visible == not text.is_empty():
		return
	label.text = text
	plate.visible = not text.is_empty()

func _plate(parent: Control, content: Control = null, border := Ui.PLATE_BORDER,
		margin := MARGIN) -> PanelContainer:
	var plate := PanelContainer.new()
	plate.theme = Ui.theme()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", Ui.plate(border, margin))
	if parent is VBoxContainer:
		plate.size_flags_horizontal = Control.SIZE_SHRINK_END
	parent.add_child(plate)
	if content:
		plate.add_child(content)
		plate.hide()
	return plate

# Prawy róg ekranu, górny albo dolny; szyldy układają się jeden pod drugim.
func _corner(bottom: bool) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.anchor_left = 1.0
	box.anchor_right = 1.0
	box.offset_left = -CORNER_WIDTH - 16.0
	box.offset_right = -16.0
	if bottom:
		box.anchor_top = 1.0
		box.anchor_bottom = 1.0
		box.offset_top = -16.0
		box.offset_bottom = -16.0
		box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	else:
		box.offset_top = 16.0
		box.offset_bottom = 16.0
	add_child(box)
	return box

# Lewa krawędź ekranu, na wysokości RULE_TOP.
func _side() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.anchor_top = RULE_TOP
	box.anchor_bottom = RULE_TOP
	box.offset_left = 16.0
	box.offset_right = 16.0 + RULE_WIDTH
	add_child(box)
	return box

# Pas przez całą szerokość, w którym szyld stoi na środku. "upward": rośnie w górę.
func _strip(anchor: float, offset: float, upward: bool) -> CenterContainer:
	var strip := CenterContainer.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.anchor_right = 1.0
	strip.anchor_top = anchor
	strip.anchor_bottom = anchor
	strip.offset_top = offset
	strip.offset_bottom = offset
	if upward:
		strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(strip)
	return strip
