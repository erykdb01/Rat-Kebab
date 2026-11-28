extends CanvasLayer
# Cutscenka przed pierwszą nocą: list od kierownika. Gra stoi, aż list się skończy albo gracz
# go pominie (przycisk lub Esc). Klik, Enter, spacja i E: dopisz stronę albo przejdź dalej.

const CHARS_PER_SECOND := 55.0
const PAPER_SIZE := Vector2(620, 500)
const PAPER := Color(0.78, 0.72, 0.6)
const INK := Color(0.14, 0.1, 0.08)
# Wstawki: {czynsz}, {noce}, {minuty}
const PAGES: Array[String] = [
	"""Nowy Pracowniku!

Przez następne parę dni będziesz tu pracować. Nocna zmiana, od 22:00 do czwartej, razem {noce} noce.

Czynsz za lokal to {czynsz} zł. Płacisz po ostatniej nocy.

Póki co nie stać nas na kupowanie mięsa. Dobra wiadomość: nasza franczyza znalazła lepsze i smaczniejsze sposoby.""",
	"""Sposoby biegają w kanałach. Właz jest w altanie śmietnikowej na podwórku, nóż leży pod drabiną.

Truchła zmielisz w maszynce (1 szczur = 2 porcje). Żywego schowasz do worka ([R] wyjmuje go i chowa). Niektórzy klienci po cichu o takiego proszą.

Reszta nie musi wiedzieć, co je.

Rany same się nie goją. W apteczce został jeden bandaż [H]. Kebab z mięsem [G] pomaga tylko odrobinę.""",
	"""Gdy będzie z czego kroić, obróć tabliczkę przy drzwiach. Po {minuty} min lokal otworzy się sam i wpadnie tłum. Pytaj o zamówienie i imię, zapisuj w notatniku [Tab].

Po nocy możesz u nas zamówić towar. Kurier przyniesie go następnej nocy.

Sanepid pozna szczura po smaku. Dla nich warto mieć prawdziwe mięso. Drogie.

Powodzenia. Nie dzwoń.
        Kierownik rejonu""",
]

# Pierwsza strona w trybie Endless. Wstawki: {czynsz}, {podwyzka}, {bandaze}, {kebaby}
const ENDLESS_PAGE := """Nowy Pracowniku!

Nocna zmiana, od 22:00 do czwartej. Do odwołania.

Czynsz płacisz po każdej nocy: na początek {czynsz} zł, potem co noc o {podwyzka} zł więcej. Nie zapłacisz – koniec.

Organizm też ma granice: w ciągu nocy najwyżej {bandaze} bandaże i {kebaby} kebaby na rany.

Mięsa nadal nie kupujemy. Nasza franczyza znalazła lepsze sposoby."""

var values := {} # wstawki do tekstu; ustawić przed dodaniem do sceny
var endless := false # ustawić przed dodaniem do sceny
var _page := 0
var _text := Label.new()
var _hint := Label.new()
var _tween: Tween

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
	var paper := PanelContainer.new()
	paper.custom_minimum_size = PAPER_SIZE
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER
	style.set_content_margin_all(36.0)
	style.shadow_color = Color(0, 0, 0, 0.7)
	style.shadow_size = 18
	paper.add_theme_stylebox_override("panel", style)
	center.add_child(paper)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_child(column)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Litery pojawiają się po kolei, ale układ wierszy od razu jest docelowy.
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_text.add_theme_color_override("font_color", INK)
	_text.add_theme_font_size_override("font_size", 19)
	column.add_child(_text)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_color_override("font_color", Color(INK, 0.6))
	_hint.add_theme_font_size_override("font_size", 15)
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
	paper.modulate.a = 0.0
	create_tween().tween_property(paper, "modulate:a", 1.0, 1.0)
	_show_page()

func _input(event: InputEvent) -> void:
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
	_text.text = (ENDLESS_PAGE if endless and _page == 0 else PAGES[_page]).format(values)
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

func _close() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	queue_free()
