extends Control
# Pięć gwiazdek z częściowym wypełnieniem (ocena lokalu).

const Ui = preload("res://Scripts/pixel_ui.gd")
const COUNT := 5
const SIZE := 13.0
const GAP := 2.0

var value := 0.0:
	set(new_value):
		value = new_value
		queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(COUNT * (SIZE + GAP) - GAP, SIZE)

func _draw() -> void:
	for i in COUNT:
		var star := _star(Vector2(i * (SIZE + GAP) + SIZE / 2.0, SIZE / 2.0 + 1.0))
		draw_colored_polygon(star, Ui.EMPTY.lightened(0.12))
		var fill := clampf(value - i, 0.0, 1.0)
		if fill <= 0.0:
			continue
		var left := i * (SIZE + GAP)
		var cut := PackedVector2Array([Vector2(left, -2), Vector2(left + SIZE * fill, -2),
			Vector2(left + SIZE * fill, SIZE + 2), Vector2(left, SIZE + 2)])
		for part in Geometry2D.intersect_polygons(star, cut):
			draw_colored_polygon(part, Ui.ACCENT)

func _star(center: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10:
		var radius := SIZE * (0.54 if i % 2 == 0 else 0.25)
		points.append(center + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * radius)
	return points
