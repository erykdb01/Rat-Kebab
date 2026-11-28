extends Control
# Menu główne: lokal nocą w tle, biegające szczury i przyciski.

const Game = preload("res://Scripts/game.gd")
const Sfx = preload("res://Scripts/sfx.gd")
const Settings = preload("res://Scripts/settings.gd")
const SaveFile = preload("res://Scripts/save_file.gd")
const GAME_SCENE := "res://Scenes/game.tscn"
const RAT_SIZE := Vector2(144, 78)
const FRAME_TIME := 0.12

var _time := 0.0
var _rats: Array[Dictionary] = []
var _settings := Settings.new()
var _armed: Button # "nowa gra" czekająca na potwierdzenie skasowania zapisu
var _armed_text := ""

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	%Play.pressed.connect(_new_game.bind(%Play, false))
	%Endless.pressed.connect(_new_game.bind(%Endless, true))
	%Continue.pressed.connect(_continue.bind(false))
	%ContinueEndless.pressed.connect(_continue.bind(true))
	%Controls.pressed.connect(func(): _show_help(not %Help.visible))
	%Quit.pressed.connect(get_tree().quit)
	Settings.apply_saved()
	add_child(_settings)
	%Settings.pressed.connect(func():
		$Box.hide()
		_show_help(false)
		_blur_all(true)
		_settings.open())
	_settings.closed.connect(func():
		$Box.show()
		_blur_all(false)
		%Settings.grab_focus())
	_show_continue(%Continue, "Kontynuuj fabułę", false)
	_show_continue(%ContinueEndless, "Kontynuuj Endless", true)
	if SaveFile.record() > 0:
		%Endless.text += " (rekord: %d)" % SaveFile.record()
	if %Continue.visible:
		%Continue.grab_focus()
	elif %ContinueEndless.visible:
		%ContinueEndless.grab_focus()
	else:
		%Play.grab_focus()
	Sfx.make_loop($radio, "radio")
	$radio.play()
	_add_rat("szczur", -200.0, 130.0)
	_add_rat("pimpek", -700.0, 95.0)
	_add_rat("szczur", 1900.0, -160.0)

func _unhandled_input(event: InputEvent) -> void:
	if _settings.visible and event.is_action_pressed("ui_cancel"):
		_settings.close()

func _process(delta: float) -> void:
	_time += delta
	# Kamera lekko się kołysze, tytuł mruga jak stary neon.
	%Camera.look_at(Vector3(1.8 + sin(_time * 0.25) * 0.35, 2.0 + sin(_time * 0.4) * 0.08, -5.0))
	var flicker := fmod(_time, 6.0) < 0.3 and fmod(_time, 0.1) < 0.05
	%Title.modulate.a = 0.55 if flicker else 1.0
	for rat in _rats:
		var node: TextureRect = rat["node"]
		var speed: float = rat["speed"]
		node.position.x += speed * delta
		node.position.y = size.y - RAT_SIZE.y - 6.0
		# Po wybiegnięciu za ekran wraca z drugiej strony.
		if speed > 0.0 and node.position.x > size.x + 250.0:
			node.position.x = -400.0
		elif speed < 0.0 and node.position.x < -450.0:
			node.position.x = size.x + 600.0
		var frames: Array = rat["frames"]
		node.texture = frames[int(_time / FRAME_TIME) % 2]

func _add_rat(variant: String, x: float, speed: float) -> void:
	var node := TextureRect.new()
	var frames := [
		load("res://Textures/szczury/%s_0.png" % variant),
		load("res://Textures/szczury/%s_1.png" % variant)]
	node.texture = frames[0]
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.size = RAT_SIZE
	node.position.x = x
	node.flip_h = speed < 0.0
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	%Rats.add_child(node)
	_rats.append({"node": node, "speed": speed, "frames": frames})

func _show_help(on: bool) -> void:
	%Help.visible = on
	_blur_all(on)

# Pod pomocą i ustawieniami rozmywa się cały ekran, inaczej tylko pas za napisami.
func _blur_all(on: bool) -> void:
	%Blur.material.set_shader_parameter("full", 1.0 if on else 0.0)

# Przycisk widać tylko, gdy w tym trybie jest zapis.
func _show_continue(button: Button, text: String, endless: bool) -> void:
	var state := SaveFile.read(endless)
	button.visible = not state.is_empty()
	if button.visible:
		button.text = "%s (noc %d)" % [text, state["night"]]

func _continue(endless: bool) -> void:
	Game.continue_game(endless)
	get_tree().change_scene_to_file(GAME_SCENE)

# Nowa gra kasuje zapis, więc wtedy trzeba kliknąć drugi raz.
func _new_game(button: Button, endless: bool) -> void:
	if button != _armed and not SaveFile.read(endless).is_empty():
		if _armed:
			_armed.text = _armed_text
		_armed = button
		_armed_text = button.text
		button.text = "Na pewno? Skasuje zapis"
		return
	Game.new_game(endless)
	get_tree().change_scene_to_file(GAME_SCENE)
