extends CanvasLayer
# Walka ze szczurami na refleks, w stylu Punch-Out!! i Sekiro: szczur zapowiada atak (zmienia
# pozę), a ty musisz zrobić właściwy unik w ostatniej chwili. Udany unik ogłusza go i wtedy
# tniesz nożem (kolejne cięcia z rzędu bolą bardziej); unik w ostatniej chwili ogłusza dłużej.
# Zwinny szczur (złoty) czasem zwodzi: zmienia stronę w trakcie zapowiedzi.
# Żywcem łapie się do worka tylko ogłuszonego (minigra qte.gd).
# Tłem jest sam kanał (3D) i nóż trzymany przed kamerą; interfejs przechodzi przez ten sam
# filtr pikseli co świat.
#
# Sterowanie: A/D (strzałki) unik w bok, S schylenie, W parowanie, Spacja albo klik cięcie
# (tylko ogłuszonego), R worek, X ucieczka.

signal killed(kind: StringName)
signal bagged(kind: StringName)
signal finished(result: StringName) # &"won", &"fled" albo &"lost"

enum Phase { INTRO, IDLE, TELL, STRIKE, STUN, RECOVER, BAG, END }

const Sfx = preload("res://Scripts/sfx.gd")
const Qte = preload("res://Scripts/qte.gd")
const Ui = preload("res://Scripts/pixel_ui.gd")
const PixelShader = preload("res://Materials/pixel.gdshader")
const MAX_HP := 50
const INTRO_TIME := 0.5
const STRIKE_TIME := 0.22 # skok szczura w stronę kamery
const RECOVER_TIME := 0.6 # po trafieniu gracza
const STUN_TIME := 1.4 # ogłuszenie po uniku
const PERFECT_STUN := 2.1 # po uniku w ostatniej chwili
const STUN_SPREAD := 0.4 # czas ogłuszenia jest losowy: ±40% (liczby powyżej to średnia)
const PERFECT := 0.12 # unik zrobiony tak niedawno przed atakiem jest "perfekcyjny"
const STANCE_LOCK := 0.25 # po uniku tyle jeszcze nie można zrobić kolejnego (koniec z klepaniem)
const WHIFF_LOCK := 0.45 # cięcie w powietrze też blokuje
const HIT_COOLDOWN := 0.28
const HIT_DAMAGE := [3, 5]
const PERFECT_BONUS := 1.5 # pierwsze cięcie po perfekcyjnym uniku
const FEINT_AT := 0.3 # moment zapowiedzi, w którym zwodnik zmienia stronę
const BAG_KEYS_MIN := 4
const BAG_KEYS_HURT := 3 # tyle klawiszy więcej przy zdrowym szczurze
# Jak długo trzyma się unik (parowanie jest najkrótsze, więc najtrudniejsze).
const STANCE_TIME := {&"left": 0.35, &"right": 0.35, &"duck": 0.35, &"parry": 0.22}
const ATTACKS: Array[StringName] = [&"left", &"right", &"leap", &"bite"]
const POWER := {&"left": 1.0, &"right": 1.0, &"leap": 1.6, &"bite": 1.3}
const TELLS := {&"left": "Rzuca się w LEWO!", &"right": "Rzuca się w PRAWO!",
	&"leap": "Szykuje SKOK!", &"bite": "Szczerzy zęby!"}
# Podpowiedź tylko w pierwszej nocy.
const HINTS := {&"left": "Uskocz w prawo [D]", &"right": "Uskocz w lewo [A]",
	&"leap": "Schyl się [S]", &"bite": "Zaparuj nożem [W]"}
# "tell" = czas zapowiedzi, "idle" = przerwa między atakami, "feint" = szansa na zwód,
# "key_time" = czas na klawisz przy łapaniu do worka (0 = nie mieści się w worku).
const KINDS := {
	&"zwykly": {"name": "Szczur kanałowy", "hp": 18, "bite": [4, 6], "tell": 0.8,
		"idle": [0.7, 1.4], "feint": 0.0, "texture": "rat", "size": 1.0,
		"tint": Color.WHITE, "key_time": 0.85},
	&"tlusty": {"name": "Tłusty szczur", "hp": 28, "bite": [6, 9], "tell": 0.95,
		"idle": [0.9, 1.5], "feint": 0.0, "texture": "rat", "size": 1.35,
		"tint": Color.WHITE, "key_time": 0.75},
	&"wielki": {"name": "Wielki szczur", "hp": 46, "bite": [6, 9], "tell": 0.7,
		"idle": [0.5, 1.0], "feint": 0.0, "texture": "rat", "size": 1.8,
		"tint": Color(0.75, 0.55, 0.5), "key_time": 0.0},
	&"zloty": {"name": "Złoty szczur", "hp": 22, "bite": [5, 7], "tell": 0.7,
		"idle": [0.5, 1.0], "feint": 0.4, "texture": "golden_rat", "size": 1.0,
		"tint": Color.WHITE, "key_time": 0.65},
}
const SPRITE_SIZE := Vector2(288, 156)
const SPRITE_TINT := Color(0.82, 0.82, 0.74) # szczur w półmroku kanału
const PANEL_HEIGHT := 178.0
const INTENT_SIZE := 30 # czcionka zapowiedzi ataku
const FILTER_PIXELS := 2.0 # wielkość piksela interfejsu walki
const LEGEND := "A/D uniki · S schylenie · W parowanie · Spacja lub klik: cięcie ogłuszonego"

var hp := MAX_HP
var bag_free := true # czy worek jest pusty (ustawia sewer.gd)
var knife: Node3D # nóż przed kamerą (ustawia sewer.gd)
var damage_scale := 1.0 # ostrzejszy nóż z hurtowni daje więcej
var rat_hp_scale := 1.0 # szczury z nocy na noc są twardsze
var rat_bite_scale := 1.0 # i gryzą mocniej (oraz szybciej się zapowiadają)
var enemies: Array[StringName] = [] # pierwszy walczy, reszta czeka
var _enemy_hp := 0
var _phase := Phase.END
var _phase_time := 0.0
var _phase_len := 0.0
var _attack := &"" # bieżący atak: left, right, leap albo bite
var _last_attack := &""
var _feint_at := -1.0 # sekunda zapowiedzi, w której szczur zmienia stronę
var _stance := &"" # aktualny unik gracza (left, right, duck, parry) albo pusty
var _stance_age := 0.0
var _lock_left := 0.0
var _hit_cd := 0.0
var _combo := 0
var _perfect_stun := false
var _evaded := false
var _tween: Tween
var _qte # trwająca minigra (qte.gd)
var _time := 0.0
var _foot := Vector3.ZERO # punkt w kanale, na którym stoi walczący szczur
var _offset := Vector2.ZERO # pozycja szczura względem miejsca startu (wygładzana)
var _scale := Vector2.ONE
var _view := Vector2.ZERO # przesunięcie widoku przy uniku
var _tilt := 0.0
var _enemy_flash := 0.0
var _hints := true # podpowiedzi w pierwszej nocy

var _stage := Control.new()
var _shadow := TextureRect.new()
var _enemy := TextureRect.new()
var _flash := ColorRect.new()
var _enemy_box: PanelContainer
var _player_box: PanelContainer
var _enemy_name := Label.new()
var _enemy_intent := Label.new()
var _enemy_bar := ProgressBar.new()
var _enemy_hp_text := Label.new()
var _player_bar := ProgressBar.new()
var _player_hp_text := Label.new()
var _combo_label := Label.new()
var _message := Label.new()
var _bag_button: Button
var _flee_button: Button
var _enemy_home := Vector2.ZERO
var _shadow_home := Vector2.ZERO
var _knife_home := Vector3.ZERO

func _ready() -> void:
	layer = 8
	_build()
	hide()

# "foot" to miejsce w świecie, gdzie ma stać szczur; nóż powinien być już uniesiony.
func start(group: Array[StringName], start_hp: int, foot: Vector3) -> void:
	enemies = group.duplicate()
	hp = start_hp
	_foot = foot
	_knife_home = knife.position
	_hints = rat_bite_scale <= 1.0
	_combo = 0
	_stance = &""
	_lock_left = 0.0
	show()
	_layout()
	_refresh_player(false)
	_next_enemy()

# Przerywa walkę bez wyniku (koniec nocy).
func abort() -> void:
	_phase = Phase.END
	if _tween:
		_tween.kill()
	if is_instance_valid(_qte):
		_qte.queue_free()
	hide()

func _process(delta: float) -> void:
	if not visible:
		return
	# Po pauzie mysz znów musi być wolna.
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_time += delta
	_phase_time += delta
	_stance_age += delta
	_lock_left = maxf(_lock_left - delta, 0.0)
	_hit_cd = maxf(_hit_cd - delta, 0.0)
	_enemy_flash = maxf(_enemy_flash - delta * 4.0, 0.0)
	if _stance != &"" and _stance_age >= STANCE_TIME[_stance]:
		_stance = &""
	match _phase:
		Phase.INTRO:
			if _phase_time >= INTRO_TIME:
				_idle()
		Phase.IDLE:
			if _phase_time >= _phase_len:
				_begin_tell()
		Phase.TELL:
			_tick_tell()
		Phase.STRIKE:
			if _phase_time >= STRIKE_TIME:
				_end_strike()
		Phase.STUN:
			if _phase_time >= _phase_len:
				_recover()
		Phase.RECOVER:
			if _phase_time >= RECOVER_TIME:
				_idle()
	_animate(delta)

func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event.is_echo() \
			or _phase == Phase.END or _phase == Phase.BAG:
		return
	var handled := true
	match event.keycode:
		KEY_A, KEY_LEFT:
			_press(&"left")
		KEY_D, KEY_RIGHT:
			_press(&"right")
		KEY_S, KEY_DOWN:
			_press(&"duck")
		KEY_W, KEY_UP:
			_press(&"parry")
		KEY_SPACE:
			_cut()
		KEY_R:
			_bag()
		KEY_X:
			_flee()
		_:
			handled = false
	if handled:
		get_viewport().set_input_as_handled()

func _on_click(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and _phase != Phase.END and _phase != Phase.BAG:
		_cut()

# --- Przebieg walki ---

func _set_phase(phase: Phase, length := 0.0) -> void:
	_phase = phase
	_phase_time = 0.0
	_phase_len = length
	_refresh_buttons()

func _next_enemy() -> void:
	var kind: Dictionary = KINDS[enemies[0]]
	_enemy_hp = ceili(kind["hp"] * rat_hp_scale)
	_enemy.texture = load("res://Textures/rats/%s_0.png" % kind["texture"])
	_enemy.size = SPRITE_SIZE * kind["size"]
	_enemy_name.text = kind["name"] if enemies.size() == 1 \
		else "%s (w gnieździe: %d)" % [kind["name"], enemies.size()]
	_enemy_intent.text = " "
	_enemy_bar.max_value = _enemy_hp
	_refresh_enemy(false)
	_layout()
	_offset = Vector2(500, 0)
	_scale = Vector2.ONE
	_enemy.modulate = _tint()
	_enemy.rotation = 0.0
	Sfx.play(self, "squeak")
	_tell("%s wyskakuje z gniazda!" % kind["name"])
	_set_phase(Phase.INTRO)

func _idle() -> void:
	var kind: Dictionary = KINDS[enemies[0]]
	_attack = &""
	_enemy_intent.text = "Krąży"
	_enemy_intent.modulate = Color.WHITE
	_tell("Czekaj na jego ruch..." if _hints else "")
	_set_phase(Phase.IDLE, randf_range(kind["idle"][0], kind["idle"][1]))

# Szczur wybiera atak i zmienia pozę; gracz ma czas zapowiedzi, żeby zareagować.
func _begin_tell() -> void:
	var kind: Dictionary = KINDS[enemies[0]]
	_attack = ATTACKS.pick_random()
	if _attack == _last_attack and randf() < 0.7:
		_attack = ATTACKS.pick_random()
	_last_attack = _attack
	# Wyższe noce: krótsza zapowiedź.
	var pace := clampf(1.0 - (rat_bite_scale - 1.0) * 0.25, 0.7, 1.0)
	_feint_at = -1.0
	if (_attack == &"left" or _attack == &"right") and randf() < kind["feint"]:
		_feint_at = FEINT_AT
	_show_tell()
	Sfx.play(self, "wrap", -10.0)
	_set_phase(Phase.TELL, kind["tell"] * pace)

func _show_tell() -> void:
	_enemy_intent.text = TELLS[_attack]
	_enemy_intent.modulate = Ui.DANGER
	_tell(HINTS[_attack] if _hints else "")

func _tick_tell() -> void:
	if _feint_at >= 0.0 and _phase_time >= _phase_len * _feint_at:
		_feint_at = -1.0
		_attack = &"right" if _attack == &"left" else &"left"
		_show_tell()
		_float_text("zwód!", Ui.WARN, _enemy_center())
	if _phase_time >= _phase_len:
		_strike()

# Czy bieżący atak został wyminięty.
func _is_evaded() -> bool:
	match _attack:
		&"left":
			return _stance == &"right"
		&"right":
			return _stance == &"left"
		&"leap":
			return _stance == &"duck"
		_:
			return _stance == &"parry"

func _strike() -> void:
	_evaded = _is_evaded()
	var perfect := _evaded and _stance_age < PERFECT
	_perfect_stun = perfect
	_set_phase(Phase.STRIKE)
	if _evaded:
		Sfx.play(self, "wrap")
		var text := "PERFEKT!" if perfect else "unik!"
		_float_text(text, Ui.ACCENT if perfect else Ui.GOOD, _enemy_center() + Vector2(0, 90))
		if _stance == &"parry":
			_swing(Vector3(-0.2, 0.08, 0.02), 1.2)
	else:
		_take_hit(_attack)

func _end_strike() -> void:
	if hp <= 0:
		return
	if _evaded:
		_stun()
	else:
		_recover()

func _stun() -> void:
	_combo = 0
	var stun := PERFECT_STUN if _perfect_stun else STUN_TIME
	_set_phase(Phase.STUN, stun * randf_range(1.0 - STUN_SPREAD, 1.0 + STUN_SPREAD))
	_enemy_intent.text = "OSZOŁOMIONY!"
	_enemy_intent.modulate = Ui.ACCENT
	_tell("Tnij! [Spacja / klik]" + ("  albo worek [R]" if _can_bag() else ""))
	Sfx.play(self, "plop", -4.0)

func _recover() -> void:
	_enemy_intent.text = " "
	_set_phase(Phase.RECOVER)

# --- Ruchy gracza ---

func _press(stance: StringName) -> void:
	if _lock_left > 0.0:
		return
	_stance = stance
	_stance_age = 0.0
	_lock_left = STANCE_TIME[stance] + STANCE_LOCK
	if stance == &"parry" and _phase != Phase.STRIKE:
		_swing(Vector3(-0.2, 0.08, 0.02), 1.2)

func _cut() -> void:
	if _phase != Phase.STUN:
		# Cięcie w powietrze: chwila bezbronności (nie klep przycisku).
		if _lock_left <= 0.0:
			_lock_left = WHIFF_LOCK
			_stance = &""
			_swing(Vector3(-0.34, 0.05, -0.05), 0.7)
			Sfx.play(self, "wrap", -6.0)
		return
	if _hit_cd > 0.0:
		return
	_hit_cd = HIT_COOLDOWN
	var damage := randi_range(HIT_DAMAGE[0], HIT_DAMAGE[1]) + _combo
	if _combo == 0 and _perfect_stun:
		damage = ceili(damage * PERFECT_BONUS)
	damage = ceili(damage * damage_scale)
	_combo += 1
	_combo_label.text = "Seria x%d" % _combo if _combo > 1 else " "
	_enemy_hp = maxi(_enemy_hp - damage, 0)
	_refresh_enemy(true)
	_swing(Vector3(-0.34, 0.05, -0.05), 0.7)
	Sfx.play(self, "plop")
	_float_text("-%d" % damage, Ui.ACCENT, _enemy_center() + Vector2(randf_range(-40, 40), 0))
	_enemy_flash = 1.0
	if _enemy_hp == 0:
		_enemy_down()

# Czy walczący teraz szczur zmieści się do (wolnego) worka.
func _can_bag() -> bool:
	return bag_free and not enemies.is_empty() and KINDS[enemies[0]]["key_time"] > 0.0

func _tint() -> Color:
	return SPRITE_TINT * KINDS[enemies[0]]["tint"]

func _bag() -> void:
	if _phase != Phase.STUN or not _can_bag():
		return
	_set_phase(Phase.BAG)
	var kind: Dictionary = KINDS[enemies[0]]
	var health := _enemy_hp / _enemy_bar.max_value # max_value to pełne zdrowie
	_tell("Otwierasz worek...")
	_qte = Qte.new()
	add_child(_qte)
	_qte.done.connect(_on_bag_done)
	_qte.start("Zagoń go do worka!", BAG_KEYS_MIN + roundi(BAG_KEYS_HURT * health), kind["key_time"])

func _on_bag_done(success: bool) -> void:
	if not success:
		_tell("Wymyka się z worka i gryzie!")
		_attack = &"bite"
		_take_hit(&"bite")
		if hp > 0:
			_evaded = false
			_set_phase(Phase.STRIKE)
		return
	var kind: StringName = enemies.pop_front()
	_tell("%s siedzi w worku. Żywy!" % KINDS[kind]["name"])
	Sfx.play(self, "squeak")
	_enemy.modulate.a = 0.0
	_phase = Phase.END
	bag_free = false
	bagged.emit(kind)
	_later(0.9, _finish.bind(&"won") if enemies.is_empty() else _next_enemy)

func _flee() -> void:
	if _phase == Phase.END or _phase == Phase.BAG:
		return
	_phase = Phase.END
	_tell("Uciekasz!")
	_later(0.7, _finish.bind(&"fled"))

func _take_hit(attack: StringName) -> void:
	var kind: Dictionary = KINDS[enemies[0]]
	var damage := ceili(randi_range(kind["bite"][0], kind["bite"][1]) * rat_bite_scale * POWER[attack])
	hp = maxi(hp - damage, 0)
	_refresh_player(true)
	Sfx.play(self, "angry", -6.0)
	_hurt(damage)
	_tell("%s %s: -%d" % [kind["name"], "rzuca ci się do gardła" if attack == &"leap" else "gryzie",
		damage])
	_combo_label.text = " "
	if hp == 0:
		_phase = Phase.END
		_later(0.9, _finish.bind(&"lost"))

func _enemy_down() -> void:
	var kind: StringName = enemies.pop_front()
	_phase = Phase.END
	_tell("%s pada! Truchło ląduje w torbie." % KINDS[kind]["name"])
	_enemy_intent.text = " "
	_combo_label.text = " "
	var fall := create_tween().set_parallel()
	fall.tween_property(_enemy, "position", _enemy_home + Vector2(0, 30), 0.4)
	fall.tween_property(_enemy, "modulate", Color(0.5, 0.05, 0.05, 0.0), 0.6)
	Sfx.play(self, "trash")
	killed.emit(kind)
	_later(0.9, _finish.bind(&"won") if enemies.is_empty() else _next_enemy)

func _finish(result: StringName) -> void:
	hide()
	finished.emit(result)

# Po chwili wykonuje krok (tween należy do tego węzła, więc pauza go zatrzymuje).
func _later(time: float, step: Callable) -> void:
	_tween = create_tween()
	_tween.tween_interval(time)
	_tween.tween_callback(step)

# --- Animacja szczura ---

# Poza szczura zależy od fazy; ruch jest wygładzany, więc przejścia są płynne.
func _animate(delta: float) -> void:
	if _phase == Phase.END:
		return
	var target := Vector2.ZERO
	var scale_to := Vector2.ONE
	var tilt := 0.0
	var side := -1.0 if _attack == &"left" else (1.0 if _attack == &"right" else 0.0)
	var smooth := 1.0 - exp(-delta * 18.0)
	match _phase:
		Phase.INTRO:
			var left := 1.0 - _phase_time / INTRO_TIME
			target = Vector2(500.0 * left * left, 0)
			smooth = 1.0
		Phase.IDLE, Phase.RECOVER:
			target = Vector2(sin(_time * 1.7) * 40.0, 0)
			scale_to = Vector2(1.0 + sin(_time * 5.0) * 0.015, 1.0 - sin(_time * 5.0) * 0.03)
		Phase.TELL:
			var p := _phase_time / _phase_len
			var shake := sin(_time * 70.0) * 5.0 * p
			match _attack:
				&"left", &"right":
					target = Vector2(side * 150.0 * p + shake, 0)
					tilt = side * 0.12 * p
				&"leap":
					target = Vector2(shake, 20.0 * p)
					scale_to = Vector2(1.0 + 0.18 * p, 1.0 - 0.3 * p)
				_:
					target = Vector2(shake, 0)
					scale_to = Vector2.ONE * (1.0 + 0.2 * p)
			smooth = 1.0 - exp(-delta * 30.0)
		Phase.STRIKE:
			var q := minf(_phase_time / STRIKE_TIME, 1.0)
			match _attack:
				&"left", &"right":
					target = Vector2(side * 150.0, 110.0 * q)
					scale_to = Vector2.ONE * (1.0 + 0.35 * q)
					tilt = side * 0.3
				&"leap":
					target = Vector2(0, 150.0 * q)
					scale_to = Vector2.ONE * (1.0 + 0.6 * q)
				_:
					target = Vector2(0, 80.0 * q)
					scale_to = Vector2.ONE * (1.0 + 0.5 * q)
			smooth = 1.0 - exp(-delta * 40.0)
		Phase.STUN:
			target = Vector2(side * 60.0, 40.0)
			tilt = sin(_time * 9.0) * 0.1 + side * 0.15
			scale_to = Vector2(1.0, 0.92)
	_offset = _offset.lerp(target, smooth)
	_scale = _scale.lerp(scale_to, smooth)
	_tilt = lerpf(_tilt, tilt, smooth)
	# Widok kołysze się przy uniku: świat przesuwa się w przeciwną stronę.
	var view_to := Vector2.ZERO
	match _stance:
		&"left":
			view_to = Vector2(70, 0)
		&"right":
			view_to = Vector2(-70, 0)
		&"duck":
			view_to = Vector2(0, -50)
		&"parry":
			view_to = Vector2(0, 14)
	_view = _view.lerp(view_to, 1.0 - exp(-delta * 25.0))
	_enemy.pivot_offset = Vector2(_enemy.size.x / 2.0, _enemy.size.y)
	_enemy.position = _enemy_home + _offset + _view
	_enemy.scale = _scale
	_enemy.rotation = _tilt
	_shadow.position = _shadow_home + _view + Vector2(_offset.x * 0.5, 0)
	var color := _tint()
	if _phase == Phase.STUN:
		color *= Color(0.75, 0.85, 1.15)
	_enemy.modulate = color.lerp(Color(2.5, 2.5, 2.5), _enemy_flash)

# --- Efekty ---

func _tell(text: String) -> void:
	_message.text = text

# Zamach nożem: przesunięcie i obrót, potem powrót.
func _swing(offset: Vector3, roll: float) -> void:
	var rest := knife.rotation.z
	var tween := create_tween()
	tween.tween_property(knife, "position", _knife_home + offset, 0.12)
	tween.parallel().tween_property(knife, "rotation:z", rest + roll, 0.12)
	tween.tween_property(knife, "position", _knife_home, 0.28)
	tween.parallel().tween_property(knife, "rotation:z", rest, 0.28)

# Czerwony błysk i wstrząs ekranu.
func _hurt(damage: int) -> void:
	_flash.color.a = 0.4
	create_tween().tween_property(_flash, "color:a", 0.0, 0.45)
	var tween := create_tween()
	for offset in [Vector2(16, -8), Vector2(-12, 10), Vector2(8, -4), Vector2(-4, 2), Vector2.ZERO]:
		tween.tween_property(_stage, "position", offset, 0.05)
	_float_text("-%d" % damage, Ui.DANGER, _player_box.position + Vector2(90, -50))

func _float_text(text: String, color: Color, at: Vector2) -> void:
	var label := Ui.label(34, text)
	label.modulate = color
	label.position = at
	_stage.add_child(label)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", at.y - 70.0, 0.8)
	tween.tween_property(label, "modulate:a", 0.0, 0.8).set_delay(0.25)
	tween.chain().tween_callback(label.queue_free)

func _enemy_center() -> Vector2:
	return _enemy_home + Vector2(_enemy.size.x / 2.0 - 30.0, 0.0)

func _refresh_enemy(animate: bool) -> void:
	_set_bar(_enemy_bar, _enemy_hp, animate)
	_enemy_hp_text.text = "Zdrowie %d/%d" % [_enemy_hp, int(_enemy_bar.max_value)]

func _refresh_player(animate: bool) -> void:
	_set_bar(_player_bar, hp, animate)
	_player_hp_text.text = "Zdrowie %d/%d" % [hp, MAX_HP]

# Pasek zmienia kolor: zielony, żółty, czerwony.
func _set_bar(bar: ProgressBar, value: int, animate: bool) -> void:
	var ratio := value / bar.max_value
	var fill: StyleBoxFlat = bar.get_theme_stylebox("fill")
	fill.bg_color = Ui.GOOD if ratio > 0.5 else (Ui.WARN if ratio > 0.2 else Ui.BAD)
	if animate:
		create_tween().tween_property(bar, "value", float(value), 0.35)
	else:
		bar.value = value

func _refresh_buttons() -> void:
	if not _bag_button:
		return
	_bag_button.disabled = _phase != Phase.STUN or not _can_bag()
	_flee_button.disabled = _phase == Phase.END or _phase == Phase.BAG

# --- Wygląd ---

func _build() -> void:
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.theme = Ui.theme()
	add_child(_stage)
	# lekkie przyciemnienie kanału, żeby szczur i napisy się odcinały; łapie też kliknięcia
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.02, 0.01, 0.3)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(_on_click)
	_stage.add_child(shade)

	_shadow.texture = load("res://Textures/world/cien.png")
	_sharp(_shadow)
	_shadow.stretch_mode = TextureRect.STRETCH_SCALE
	_stage.add_child(_shadow)
	_sharp(_enemy)
	_enemy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_enemy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_enemy)

	_enemy_box = _info_box()
	var enemy_column := _enemy_box.get_child(0)
	_add_label(enemy_column, _enemy_name, 18)
	Ui.bar(enemy_column, _enemy_bar)
	_add_label(enemy_column, _enemy_hp_text, 14)

	_player_box = _info_box()
	var player_column := _player_box.get_child(0)
	_add_label(player_column, Ui.label(18, "Ty i twój nóż"), 18)
	_player_bar.max_value = MAX_HP
	Ui.bar(player_column, _player_bar)
	_add_label(player_column, _player_hp_text, 14)
	_combo_label.text = " "
	_combo_label.modulate = Ui.ACCENT
	_add_label(player_column, _combo_label, 18)

	var bottom := PanelContainer.new()
	bottom.add_theme_stylebox_override("panel", Ui.frame())
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -PANEL_HEIGHT
	_stage.add_child(bottom)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	bottom.add_child(column)
	_add_label(column, _message, 22)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var legend := Ui.label(14, LEGEND)
	legend.modulate = Ui.DIM
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(legend)
	# Zapowiedź ataku: duża, tuż nad przyciskami. Kolor daje "modulate", stąd biała czcionka.
	_enemy_intent.add_theme_color_override("font_color", Color.WHITE)
	_enemy_intent.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_add_label(column, _enemy_intent, INTENT_SIZE)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	_bag_button = Ui.button("Worek – ogłuszonego (R)")
	_bag_button.pressed.connect(_bag)
	row.add_child(_bag_button)
	_flee_button = Ui.button("Ucieczka (X)")
	_flee_button.pressed.connect(_flee)
	row.add_child(_flee_button)

	_flash.color = Color(0.6, 0.02, 0.0, 0.0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_add_filter()
	# Dopiero teraz: układanie potrzebuje wszystkich elementów.
	_stage.resized.connect(_layout)

# Ten sam filtr pikseli co na świecie, nałożony także na interfejs walki.
func _add_filter() -> void:
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)
	var filter := ColorRect.new()
	var material := ShaderMaterial.new()
	material.shader = PixelShader
	material.set_shader_parameter("pixel_size", FILTER_PIXELS)
	material.set_shader_parameter("levels", 32.0)
	filter.material = material
	filter.set_anchors_preset(Control.PRESET_FULL_RECT)
	filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(filter)

# Szczur stoi tam, gdzie w kanale leży jego gniazdo.
func _layout() -> void:
	var area := _stage.size
	var feet := Vector2(area.x * 0.5, area.y * 0.66)
	var camera := get_viewport().get_camera_3d()
	if camera and not camera.is_position_behind(_foot):
		feet = camera.unproject_position(_foot)
	feet.y = clampf(feet.y, area.y * 0.45, area.y - PANEL_HEIGHT - 20.0)
	_enemy_home = Vector2(feet.x - _enemy.size.x / 2.0, feet.y - _enemy.size.y * 0.85)
	_enemy.position = _enemy_home
	_shadow.size = Vector2(_enemy.size.x * 0.9, 46)
	_shadow_home = feet - _shadow.size / 2.0
	_shadow.position = _shadow_home
	_enemy_box.position = Vector2(20, 20)
	_player_box.position = Vector2(20, area.y - PANEL_HEIGHT - 134.0)

func _sharp(rect: TextureRect) -> void:
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE

func _info_box() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Ui.frame())
	panel.custom_minimum_size.x = 286
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	panel.add_child(column)
	_stage.add_child(panel)
	return panel

func _add_label(parent: Node, label: Label, size: int) -> void:
	label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)
