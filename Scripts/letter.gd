extends CanvasLayer
# Cutscenka przed pierwszą nocą: list od kierownika. Gra stoi, aż list się skończy albo gracz
# go pominie (przycisk lub Esc). Klik, Enter, spacja i E: dopisz stronę albo przejdź dalej.
# Kartka jest rysowana w PIXEL razy mniejszej rozdzielczości i powiększana bez wygładzania.

const Fade = preload("res://Scripts/fade.gd")
const CHARS_PER_SECOND := 55.0
const PIXEL := 2
const PAPER_SIZE := Vector2i(350, 290) # w pikselach kartki
const PAPER := Color(0.8, 0.74, 0.6)
const STAIN := Color(0.55, 0.4, 0.24)
const INK := Color(0.12, 0.13, 0.3)
const TILT := -1.5 # stopnie
# Pismo odręczne z systemu; gdy żadnego nie ma, Godot weźmie zastępcze.
const HAND_FONTS: Array[String] = ["Segoe Print", "Comic Sans MS", "Comic Neue", "Purisa",
	"Z003", "URW Chancery L", "cursive"]
# Wstawki: {czynsz}, {podwyzka}, {bandaze}, {kebaby}, {minuty}
const PAGES: Array[String] = [
	"""Nowy Pracowniku!

Nocna zmiana, od 22:00 do 04:00. Do odwołania.

Czynsz płacisz po każdej nocy: na początek {czynsz} zł, potem co noc o {podwyzka} zł więcej. Nie zapłacisz – koniec.

Organizm też ma granice: w ciągu nocy najwyżej {bandaze} bandaże i {kebaby} kebaby na rany.

Zwykly kebab: mięso, surówka i sos, po jednej porcji. Klient mówi tylko o rozmiarze i zmianach.

Mięsa nadal nie kupujemy. Nasza franczyza znalazła lepsze sposoby.""",
	"""Biegają one w kanałach. Właz jest w altanie śmietnikowej na podwórku.

Ich truchła zmielisz w maszynce (1 szczur = 1 porcja). Żywego schowasz do worka ([R] wyjmuje go i chowa). Niektórzy klienci po cichu o takiego poproszą.

Reszta nie musi wiedzieć, co je.

Rany same się nie goją. W apteczce został jeden bandaż [H].""",
	"""Gdy będzie z czego kroić, obróć tabliczkę przy drzwiach. Po {minuty} min lokal otworzy się sam i wpadnie tłum. Pytaj o zamówienie i imię, zapisuj w notatniku [Tab].

Towar zamawiasz u nas w każdej chwili [P]. Kurier jedzie godzinę, dwie. Za późno w nocy – przywiezie jutro.

Sanepid pozna szczura po smaku. Dla nich warto mieć prawdziwe mięso. Drogie.

Powodzenia. Nie dzwoń.
		Kierownik rejonu""",
]

var values := {} # wstawki do tekstu; ustawić przed dodaniem do sceny
var _page := 0
var _text := Label.new()
var _hint := Label.new()
var _tween: Tween
var _closing := false

func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var back := ColorRect.new()
	back.color = Color(0.015, 0.012, 0.015, 0.97)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.gui_input.connect(_on_click)
	add_child(back)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.stretch_shrink = PIXEL
	holder.custom_minimum_size = Vector2(PAPER_SIZE * PIXEL)
	holder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.pivot_offset = holder.custom_minimum_size / 2.0
	holder.rotation_degrees = TILT
	center.add_child(holder)
	var view := SubViewport.new()
	view.transparent_bg = true
	view.gui_disable_input = true
	holder.add_child(view)

	var paper := TextureRect.new()
	paper.texture = _paper_texture()
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.add_child(paper)
	var margins := MarginContainer.new()
	margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margins.add_theme_constant_override("margin_" + side, 20)
	for side in ["top", "bottom"]:
		margins.add_theme_constant_override("margin_" + side, 14)
	view.add_child(margins)
	var column := VBoxContainer.new()
	margins.add_child(column)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(HAND_FONTS)
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Litery pojawiają się po kolei, ale układ wierszy od razu jest docelowy.
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_text.add_theme_font_override("font", font)
	_text.add_theme_color_override("font_color", INK)
	_text.add_theme_font_size_override("font_size", 11)
	_text.add_theme_constant_override("line_spacing", -1)
	column.add_child(_text)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_override("font", font)
	_hint.add_theme_color_override("font_color", Color(INK, 0.55))
	_hint.add_theme_font_size_override("font_size", 9)
	column.add_child(_hint)

	var skip := Button.new()
	skip.text = "Pomiń [Esc]"
	skip.flat = true
	skip.focus_mode = Control.FOCUS_NONE
	skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	skip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	skip.offset_left = -24.0
	skip.offset_top = -20.0
	skip.offset_right = -24.0
	skip.offset_bottom = -20.0
	skip.pressed.connect(_close)
	add_child(skip)

	# Kartka wyłania się z ciemności.
	holder.modulate.a = 0.0
	create_tween().tween_property(holder, "modulate:a", 1.0, 1.0)
	_show_page()

# Pikselowa kartka: przybrudzone, poszarpane brzegi, zgięcie w pół i ślad po kubku.
func _paper_texture() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 66
	var image := Image.create(PAPER_SIZE.x, PAPER_SIZE.y, false, Image.FORMAT_RGBA8)
	var fold := int(PAPER_SIZE.y / 2.0)
	var cup := Vector2(PAPER_SIZE.x - 62, 52)
	for y in PAPER_SIZE.y:
		for x in PAPER_SIZE.x:
			var edge := mini(mini(x, PAPER_SIZE.x - 1 - x), mini(y, PAPER_SIZE.y - 1 - y))
			if edge < 3 and rng.randf() < 0.55 - edge * 0.2:
				continue # poszarpany brzeg zostaje przezroczysty
			var color := PAPER.darkened(rng.randf() * 0.05)
			if edge < 10:
				color = color.darkened((10 - edge) * 0.018)
			if y == fold:
				color = color.darkened(0.12)
			elif y == fold + 1:
				color = color.lightened(0.08)
			var ring := absf(Vector2(x, y).distance_to(cup) - 22.0)
			if ring < 2.0 and rng.randf() < 0.75:
				color = color.lerp(STAIN, 0.35 - ring * 0.1)
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)

func _input(event: InputEvent) -> void:
	if _closing:
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
	elif event.is_action_pressed("ui_accept") \
			or (event is InputEventKey and event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		_advance()

func _on_click(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()

func _show_page() -> void:
	_text.text = PAGES[_page].format(values)
	_text.visible_ratio = 0.0
	_hint.text = "%d/%d · kliknij, by %s" % [_page + 1, PAGES.size(),
		"czytać dalej" if _page < PAGES.size() - 1 else "zacząć zmianę"]
	_tween = create_tween()
	_tween.tween_property(_text, "visible_ratio", 1.0, _text.text.length() / CHARS_PER_SECOND)

func _advance() -> void:
	if _text.visible_ratio < 1.0:
		_tween.kill()
		_text.visible_ratio = 1.0
	elif _page < PAGES.size() - 1:
		_page += 1
		_show_page()
	else:
		_close()

# Kartka gaśnie w czerni, a z czerni wyłania się lokal.
func _close() -> void:
	if _closing:
		return
	_closing = true
	Fade.through(get_parent(), _finish, 0.5)

func _finish() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	queue_free()
