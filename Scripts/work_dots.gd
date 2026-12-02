extends Control
# Postęp trwającej czynności: rząd małych kropek pod celownikiem. Zapalają się po kolei,
# a ta, na którą przyszła kolej, podskakuje.

const Ui = preload("res://Scripts/pixel_ui.gd")
const COUNT := 5
const DOT := 4.0 # bok kropki
const STEP := 9.0
const TOP := 16.0 # tyle pod środkiem ekranu

var progress := 0.0
var _time := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Same kotwice: set_anchors_preset w drzewie zostawiłby węzeł w lewym górnym rogu.
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var current := int(progress * COUNT)
	for i in COUNT:
		var at := Vector2((i - (COUNT - 1) / 2.0) * STEP - DOT / 2.0, TOP)
		if i == current:
			at.y -= roundf(absf(sin(_time * 9.0)) * 4.0)
		draw_rect(Rect2(at - Vector2.ONE, Vector2.ONE * (DOT + 2.0)), Ui.OUTLINE)
		draw_rect(Rect2(at, Vector2.ONE * DOT),
			Ui.ACCENT if i < current else (Ui.TEXT if i == current else Ui.DIM))
