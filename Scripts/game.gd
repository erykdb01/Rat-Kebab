extends Node3D
# Stan gry: noce (aż do pierwszego niezapłaconego czynszu), kasa,
# klienci (miejsca przy ladzie i przy stolikach), dostawy i szczury.

const Customer = preload("res://Objects/customer.tscn")
const CustomerScript = preload("res://Scripts/customer.gd")
const Rat = preload("res://Objects/rat.tscn")
const Sfx = preload("res://Scripts/sfx.gd")
const Dialogs = preload("res://Scripts/dialogs.gd")
const Battle = preload("res://Scripts/battle.gd")
const KebabScript = preload("res://Scripts/kebab.gd")
const Letter = preload("res://Scripts/letter.gd")
const Shop = preload("res://Scripts/shop.gd")
const SaveFile = preload("res://Scripts/save_file.gd")
const Endless = preload("res://Scripts/endless.gd")
const Rules = preload("res://Scripts/rules.gd")
const Rating = preload("res://Scripts/rating.gd")
const Fade = preload("res://Scripts/fade.gd")
const EAT_TIME := 3.0
const KEBAB_HEAL := 5 # zdrowie za zjedzenie kebaba z dowolnym mięsem
const BANDAGE_TIME := 2.5
const BANDAGE_HEAL := 30
# Zapas na start gry (porcje); potem liczby przechodzą z nocy na noc, a dokupuje się je w hurtowni.
# Starcza z zapasem na całą pierwszą noc.
const START_STOCK := {
	&"tortilla_s": 10, &"tortilla_m": 10, &"tortilla_l": 10, &"salad": 30, &"sauce": 30,
}
const START_BANDAGES := 1
# Kurier (w minutach zegara): dojazd z hurtowni i powrót. Zegar stoi przed otwarciem lokalu.
const SANEPID_GRACE := 7.0 # tyle sekund na złapanie szczura, zanim sanepid go zauważy
const COURIER_TRIP := Vector2(60, 120)
const COURIER_RETURN := Vector2(30, 60)
const DELIVERY_RETRY := 5.0 # gdy przy ladzie nie ma miejsca
const SPECIALS: Array[StringName] = [&"smakosz", &"sanepid"]
const KASEKO_TWICE_CHANCE := 0.5 # Kaseko przychodzi co noc, czasem dwa razy
const FINE := 90
const GOLD_BONUS := 50
const GOLD_CHANCE := 0.15 # od 2. nocy, przy każdej nowej grupie szczurów w kanałach
const NIGHT_LENGTH := 480.0 # tyle sekund zajmuje zegarowi dojście do 04:00
const CLOCK_START := 22 * 60 # minuty
const CLOCK_SPAN := 6 * 60
const PREP_TIME := 240.0 # tyle sekund na przygotowania, potem lokal otwiera się sam
const PREP_WARNINGS: Array[int] = [60, 15] # sekundy przed otwarciem
const RUSH_SIZE := 3 # grupa w tłoku po samoczynnym otwarciu
const RUSH_EXTRA := 2 # dodatkowi klienci, którzy wchodzą z pierwszą grupą
const RUSH_GROUPS := 2
const COUNTER_PLACES := 3 # zwykła kolejka przy ladzie; dalsze miejsca tylko w tłoku
const RUSH_DELAY := 15.0 # przerwa między grupami w tłoku
const FIRST_DELAY := 3.0
const MIN_DELAY := 28.0
const MAX_DELAY := 45.0
const PICKUP_SLOT := 5 # miejsce odbioru dla zawołanych (poza miejscami w counter_slots)
const PAIR_CHANCE := 0.3
const MAX_INSIDE := 5
const SIT_CHANCE := 0.6
const MIN_INVASION_DELAY := 140.0
const MAX_INVASION_DELAY := 240.0
const SNEAK_MIN_DISTANCE := 4.0 # szczur nie zakrada się przy graczu
const SALA_X := -1.0 # na prawo od tej linii jest sala
const REVIEWS_SHOWN := 1 # w podsumowaniu jest dużo liczb, więcej się nie mieści

# Stan na początek bieżącej nocy; przeżywa przeładowanie sceny, a od 2. nocy leży też na
# dysku (save_file.gd). Pusty = nowa gra.
static var save := {}

var night := 1
var _rent := 0 # czynsz po bieżącej nocy
var _rule := &"" # zasada tej nocy (rules.gd)
var _next_rule := &""
var _rules_used: Array = [] # zasady od ostatniego pełnego kółka (rules.gd)
var _bandages_used := 0 # tej nocy
var _kebabs_eaten := 0
var money := 0
var _gold_seen := false
var _night_running := false
var _prep_left := PREP_TIME
var _rush_left := 0 # ile tłocznych grup jeszcze przyjdzie
var _elapsed := 0.0
var _queue: Array[StringName] = [] # klienci, którzy jeszcze nie przyszli
var _expected := 0 # klienci tej nocy
var _paid := 0
var _earned := 0
var _rats_ground := 0
var _night_fines := 0
var _reviews: Array[Dictionary] = []
var _ratings: Array = [] # ostatnie oceny w gwiazdkach (rating.gd); przechodzą między nocami
var _used_names: Array = []
var _used_characters: Array = []
var _upgrades: Array = [] # kupione i dostarczone: &"knife", &"grinder"
enum Courier { HOME, OUT, WAITING, BACK } # w hurtowni, jedzie, czeka przy ladzie, wraca
var _courier := Courier.HOME
var _courier_eta := 0.0 # minuta zegara (od otwarcia), gdy kurier dojedzie albo wróci
var _cart := {} # koszyk w hurtowni, jeszcze niezapłacony
var _trip := {} # zapłacone, wiezie je kurier
var _next_trip := {} # zapłacone, pojedzie następnym kursem
var _new_order := {} # przyjdzie następnej nocy
var _shop: Node # hurtownia otwarta w nocy
var _sanepid_alarm := 0.0 # ile sekund sanepid ma szczura pod nosem

# Kasuje zapis.
static func new_game() -> void:
	save = {}
	SaveFile.erase()

static func continue_game() -> void:
	save = SaveFile.read()

@onready var hud = $hud
@onready var overlay = $overlay

func _ready() -> void:
	Dialogs.reload()
	_load_state()
	_build_queue()
	$dialog_box.player = $player
	$dialog_box.notebook = $notebook
	$dialog_box.closed.connect(_on_talk_closed)
	$notebook.player = $player
	$notebook.dialog = $dialog_box
	$notebook.shouted.connect(_on_shout)
	hud.show_money(money, _rent)
	hud.show_rating(Rating.average(_ratings))
	_show_prep_clock()
	Fade.from_black(self)
	$grinder.meat_ground.connect($prep_station/source_meat.refill)
	$prep_station/board.burst.connect(func():
		hud.show_message("Kebab się rozwalił! Tortilla i składniki przepadły.", 5.0))
	$grinder.meat_ground.connect(func(portions): _rats_ground += portions)
	$player.sack_used.connect(_on_sack_used)
	$player.eat_pressed.connect(_on_eat_pressed)
	$player.bandage_pressed.connect(_on_bandage_pressed)
	$player.bandages = save.get("bandages", START_BANDAGES)
	$player.add_carcasses(save.get("carcasses", 0))
	$player.add_big_carcasses(save.get("big_carcasses", 0))
	# W worku może być tylko zwykły szczur (starsze zapisy znały też inne).
	$player.set_sack(&"szczur" if save.get("sack", &"") else &"")
	$sewer.message.connect(hud.show_message.bind(5.0))
	$sewer.gold_taken.connect(_on_gold_found)
	$sewer.gold_chance = GOLD_CHANCE if night > 1 and not _gold_seen else 0.0
	$sewer.loot_found.connect(_on_loot_found)
	$sewer.setup($player)
	$sewer.set_difficulty(Endless.rat_hp(night), Endless.rat_bite(night))
	_apply_upgrades()
	$open_sign.opened.connect(_start_night)
	Sfx.make_loop($ambient, "night")
	$ambient.play()
	if night == 1:
		var letter := Letter.new()
		letter.values = {"czynsz": _rent, "minuty": int(PREP_TIME / 60.0),
			"podwyzka": Endless.RENT_STEP, "bandaze": Endless.BANDAGE_LIMIT,
			"kebaby": Endless.KEBAB_LIMIT}
		add_child(letter)
	hud.show_rule(Rules.text(_rule))

func _process(delta: float) -> void:
	_show_inventory()
	hud.show_work($player.work_title, $player.work_progress())
	_watch_sanepid(delta)
	_watch_sala_rats(delta)
	_update_queue()
	if _night_running:
		_run_night(delta)
	elif not $open_sign.is_open:
		_run_prep(delta)

# --- Stan między nocami ---

func _load_state() -> void:
	night = save.get("night", 1)
	money = save.get("money", 0)
	_gold_seen = save.get("gold_seen", false)
	_rule = save.get("rule", &"")
	if not Rules.ALL.has(_rule): # starsze zapisy znały też inne zasady
		_rule = &""
	_rules_used = save.get("rules_used", []).duplicate()
	_ratings = save.get("ratings", Rating.fresh()).duplicate()
	_rent = Endless.rent(night)
	if save.has("meat"):
		$prep_station/source_meat.set_stock(save["meat"])
	$prep_station/source_realmeat.set_stock(save.get("real_meat", 0))
	var stock: Dictionary = save.get("stock", START_STOCK)
	for id in START_STOCK:
		_source(id).set_stock(stock.get(id, START_STOCK[id]))
	# Kopie: powtórzona noc ma zacząć od tego samego stanu.
	_upgrades = save.get("upgrades", []).duplicate()
	# Zamówienie z poprzedniej nocy kurier wiezie od otwarcia lokalu.
	_trip = save.get("order", {}).duplicate()
	if not _trip.is_empty():
		_courier = Courier.OUT
		_courier_eta = randf_range(COURIER_TRIP.x, COURIER_TRIP.y)

# Pojemnik na składnik o tym id ze START_STOCK.
func _source(id: StringName) -> Node:
	return get_node("prep_station/source_" + id)

func _stock() -> Dictionary:
	var result := {}
	for id in START_STOCK:
		result[id] = _source(id).stock
	return result

func _next_state() -> Dictionary:
	return {
		"night": night + 1, "money": money, "gold_seen": _gold_seen,
		# Porcje z mielącej lub zaciętej maszynki też trafiają do zapasu.
		"meat": $prep_station/source_meat.stock + $grinder.unfinished(),
		"carcasses": $player.carcasses, "rule": _next_rule,
		"rules_used": (_rules_used if _rules_used.size() < Rules.ALL.size() else []) + [_next_rule],
		"sack": $player.sack, "big_carcasses": $player.big_carcasses,
		"bandages": $player.bandages, "real_meat": $prep_station/source_realmeat.stock,
		"upgrades": _upgrades, "order": _new_order, "ratings": _ratings,
		"stock": _stock(),
	}

# --- Noc ---

func _build_queue() -> void:
	_queue.assign(Endless.customers(night))
	# Słaba ocena to mniej gości.
	Rating.resize_queue(_queue, Rating.average(_ratings))
	_queue.shuffle()
	# Na początek zawsze ktoś zwyczajny.
	for i in _queue.size():
		if not _queue[i] in SPECIALS:
			var first := _queue[0]
			_queue[0] = _queue[i]
			_queue[i] = first
			break
	# Kaseko w pierwszej połowie nocy (nie jako pierwszy), drugi raz pod koniec.
	_queue.insert(randi_range(1, _queue.size() / 2), &"kaseko")
	if randf() < KASEKO_TWICE_CHANCE:
		_queue.insert(randi_range(_queue.size() - 3, _queue.size()), &"kaseko")
	_expected = _queue.size()

func _run_prep(delta: float) -> void:
	var before := ceili(_prep_left)
	_prep_left -= delta
	var now := ceili(_prep_left)
	if _prep_left <= 0.0:
		_rush_left = RUSH_GROUPS
		for i in RUSH_EXTRA:
			_queue.push_front(&"regular")
		_expected += RUSH_EXTRA
		hud.show_message("Czas minął! Klienci sami otworzyli drzwi.", 5.0)
		$open_sign.open()
		return
	_show_prep_clock()
	if now != before and now in PREP_WARNINGS:
		hud.show_message("Za %d s lokal otworzy się sam." % now, 4.0)

func _show_prep_clock() -> void:
	var seconds := ceili(_prep_left)
	_show_clock("Zamknięte, otwarcie za %d:%02d" % [seconds / 60, seconds % 60])

# Lokal otwarty: zaczyna się noc.
func _start_night() -> void:
	_night_running = true
	_schedule_customers(0.5 if _rush_left > 0 else FIRST_DELAY)
	_schedule_invasion()

# Zegar jest dekoracyjny; noc kończy się, gdy ostatni klient zniknie.
func _run_night(delta: float) -> void:
	_elapsed += delta
	var passed := minf(_elapsed / NIGHT_LENGTH, 1.0) * CLOCK_SPAN
	var minutes := CLOCK_START + int(passed / 10.0) * 10
	_show_clock("%02d:%02d" % [floori(minutes / 60.0) % 24, minutes % 60])
	_run_courier()
	# Bez dostawy noc się nie skończy: kurier musi jeszcze przyjść.
	if _queue.is_empty() and _courier != Courier.OUT and _courier != Courier.WAITING \
			and get_tree().get_nodes_in_group("customers").is_empty():
		_end_night()

func _show_clock(text: String) -> void:
	hud.show_clock("Noc %d · %s" % [night, text])

func _end_night() -> void:
	_night_running = false
	if _shop:
		_shop.queue_free()
		_shop = null
	Shop.merge(_new_order, _next_trip) # nie zdążyło wyjechać: przyjdzie jutro
	_next_trip = {}
	$sewer.abort()
	$dialog_box.close()
	$notebook.close()
	var text := "Zarobek tej nocy: %d zł\nKasa: %d zł (czynsz: %d zł)\nZapłacili: %d z %d\nZmielone porcje mięsa: %d" % [
		_earned, money, _rent, _paid, _expected, _rats_ground]
	if _night_fines > 0:
		text += "\nMandaty: %d zł" % (_night_fines * FINE)
	if money < _rent:
		_show_game_over(text)
		return
	money -= _rent
	hud.show_money(money, _rent)
	text += "\nCzynsz zapłacony, zostaje: %d zł (jutro czynsz: %d zł)" % [
		money, Endless.rent(night + 1)]
	_next_rule = Rules.pick(_rules_used)
	text += "\nZasada na jutro: " + Rules.text(_next_rule)
	text += "\n\n" + _review_text()
	Sfx.play(overlay, "win")
	overlay.show_summary("Koniec nocy %d" % night, text, "Do hurtowni",
		func(): Fade.through(self, _open_shop))

# Zabrakło na czynsz: koniec gry.
func _show_game_over(text: String) -> void:
	var nights := night - 1
	var new_record := SaveFile.save_record(nights)
	SaveFile.erase()
	text += "\n\nZabrakło %d zł na czynsz.\nOpłacone noce: %d\n%s" % [_rent - money, nights,
		"NOWY REKORD!" if new_record else "Rekord: %d" % SaveFile.record()]
	Sfx.play(overlay, "lose")
	overlay.show_finale("Eksmisja", text)

# Zakupy na następną noc (gra nadal stoi po podsumowaniu).
func _open_shop() -> void:
	overlay.hide()
	var shop := Shop.new()
	shop.money = money
	shop.rent = Endless.rent(night + 1)
	shop.bandage_price = Endless.bandage_price(night)
	shop.owned = _owned()
	shop.cart = _cart
	shop.ordered.connect(func(order: Dictionary, cost: int):
		Shop.merge(_new_order, order)
		money -= cost
		Fade.through(self, _next_night))
	add_child(shop)

func _next_night() -> void:
	save = _next_state()
	SaveFile.write(save)
	get_tree().paused = false
	get_tree().reload_current_scene()

# Ocena lokalu i kilka losowych komentarzy z tej nocy.
func _review_text() -> String:
	var lines: Array[String] = ["Ocena lokalu: %.1f / 5" % Rating.average(_ratings)]
	if _reviews.is_empty():
		lines.append("Tej nocy bez opinii.")
		return "\n".join(lines)
	var total := 0
	for review in _reviews:
		total += review["stars"]
	lines[0] += " (ta noc: %.1f)" % (float(total) / _reviews.size())
	var picked := _reviews.duplicate()
	picked.shuffle()
	for review in picked.slice(0, REVIEWS_SHOWN):
		var stars: int = review["stars"]
		lines.append("%d/5  %s: \"%s\"" % [stars, review["author"], review["text"]])
	return "\n".join(lines)

# --- Szczury ---

func _spawn_rat():
	var rat = Rat.instantiate()
	add_child(rat)
	var areas := {}
	for area in $rat_areas.get_children():
		areas[StringName(area.name)] = _marker_positions(area)
	rat.start(areas, $player)
	return rat

# [R]: szczur z worka do ręki albo z ręki do worka.
func _on_sack_used() -> void:
	var player = $player
	if player.held and player.held.is_in_group("rat") and player.sack == &"":
		player.set_sack(&"szczur")
		player.discard()
	elif not player.held and player.sack != &"":
		var rat = _spawn_rat()
		player.set_sack(&"")
		rat.grab(player)
	else:
		return
	Sfx.play(player, "squeak")

# [G]: kebab z mięsem leczy odrobinę.
func _on_eat_pressed() -> void:
	var player = $player
	if not _holds_meat_kebab() or not _is_hurt():
		return
	if _kebabs_eaten >= Endless.KEBAB_LIMIT:
		hud.show_message("Więcej kebabów dziś nie przełkniesz.", 3.0)
		return
	player.start_work("Jesz kebaba", EAT_TIME, func():
		_kebabs_eaten += 1
		player.discard()
		_heal(KEBAB_HEAL, "plop"))

# [H]: bandaż leczy dużo więcej.
func _on_bandage_pressed() -> void:
	var player = $player
	if player.bandages <= 0:
		hud.show_message("Nie masz bandaży.", 3.0)
		return
	if not _is_hurt():
		return
	if _bandages_used >= Endless.BANDAGE_LIMIT:
		hud.show_message("Dość bandaży na tę noc.", 3.0)
		return
	player.start_work("Bandażujesz rany", BANDAGE_TIME, func():
		_bandages_used += 1
		player.bandages -= 1
		_heal(BANDAGE_HEAL, "wrap"))

func _is_hurt() -> bool:
	if $sewer.hp < Battle.MAX_HP:
		return true
	hud.show_message("Nic ci nie dolega.", 3.0)
	return false

func _heal(amount: int, sound: String) -> void:
	$sewer.heal(amount)
	Sfx.play($player, sound)
	hud.show_message("Od razu lepiej. Zdrowie: %d/%d" % [$sewer.hp, Battle.MAX_HP], 4.0)

func _holds_meat_kebab() -> bool:
	var held = $player.held
	return held is KebabScript and held.contents.any(
		func(id): return id in [&"meat", &"real_meat", &"rat"])

func _show_inventory() -> void:
	var player = $player
	var lines: Array[String] = []
	if $sewer.hp < Battle.MAX_HP:
		lines.append("Zdrowie: %d/%d" % [$sewer.hp, Battle.MAX_HP])
	if player.bandages > 0:
		var used := " (dziś %d/%d)" % [_bandages_used, Endless.BANDAGE_LIMIT]
		lines.append("Bandaże: %d%s%s" % [player.bandages, used,
			"  [H] opatrz rany" if $sewer.hp < Battle.MAX_HP else ""])
	if $sewer.hp < Battle.MAX_HP and _holds_meat_kebab():
		lines.append("[G] zjedz kebaba (leczy odrobinę)")
	if player.carcasses > 0:
		lines.append("Truchła szczurów: %d" % player.carcasses)
	if player.big_carcasses > 0:
		lines.append("Wielkie truchła: %d" % player.big_carcasses)
	if player.sack != &"":
		lines.append("W worku: żywy szczur  [R] wyjmij")
	elif player.held and player.held.is_in_group("rat"):
		lines.append("[R] schowaj szczura do worka")
	hud.show_inventory("\n".join(lines))

func _on_gold_found() -> void:
	_gold_seen = true
	_add_money(GOLD_BONUS)
	hud.show_message("Złoty szczur miał złoty ząb! +%d zł" % GOLD_BONUS, 5.0)

func _schedule_invasion() -> void:
	var delay := randf_range(MIN_INVASION_DELAY, MAX_INVASION_DELAY) * _pace()
	get_tree().create_timer(delay, false).timeout.connect(_on_invasion_time)

func _on_invasion_time() -> void:
	_schedule_invasion()
	_invade()

# Obcy szczur zakrada się z zewnątrz przez kuchnię na salę (najwyżej jeden naraz).
func _invade() -> void:
	for rat in get_tree().get_nodes_in_group("rat"):
		if rat.zone == &"sala" or rat.state == rat.State.TRAVEL:
			return
	var route := _marker_positions($invasion_route)
	if route[0].distance_to($player.global_position) <= SNEAK_MIN_DISTANCE:
		return
	var intruder = _spawn_rat()
	intruder.global_position = route[0]
	intruder.invade(route)
	Sfx.play_at(intruder, "squeak")

# Sanepidowi w lokalu wystarczy chwila: mandat od razu, gdy w środku jest szczur.
# Sanepid zauważa szczura dopiero po SANEPID_GRACE s: jest chwila, żeby go złapać.
func _watch_sanepid(delta: float) -> void:
	var inspectors := get_tree().get_nodes_in_group("customers").filter(
		func(customer): return customer.kind == &"sanepid" and customer.can_see_rat())
	if inspectors.is_empty() or not _rat_inside():
		_sanepid_alarm = 0.0
		return
	if _sanepid_alarm == 0.0:
		hud.show_message("Szczur w lokalu, a ktoś tu wygląda na kontrolę! Złap go, szybko!", 4.0)
	_sanepid_alarm += delta
	if _sanepid_alarm >= SANEPID_GRACE:
		_sanepid_alarm = 0.0
		for inspector in inspectors:
			inspector.see_rat()

# Szczur biegający po kuchni lub sali albo niesiony w ręce po sali.
func _rat_inside() -> bool:
	var player = $player
	if player.held and player.held.is_in_group("rat"):
		var at: Vector3 = player.global_position
		if at.x >= SALA_X and _in_building(at):
			return true
	return get_tree().get_nodes_in_group("rat").any(func(rat):
		return rat.state != rat.State.HELD and _in_building(rat.global_position))

func _in_building(at: Vector3) -> bool:
	return absf(at.x) < 4.0 and absf(at.z) < 5.0

# --- Kolejka ---

# Klienci są w grupie w kolejności przyjścia: za pierwszym głodnym wszyscy stoją w kolejce.
func _update_queue() -> void:
	var ahead := false
	for customer in get_tree().get_nodes_in_group("customers"):
		customer.queued = ahead
		if customer.is_hungry():
			ahead = true

# Klienci zauważają szczura na sali po chwili i wychodzą.
func _watch_sala_rats(delta: float) -> void:
	var witnesses := get_tree().get_nodes_in_group("customers").filter(
		func(customer): return customer.can_see_rat())
	var warning := ""
	for rat in get_tree().get_nodes_in_group("rat"):
		if rat.zone != &"sala":
			continue
		if witnesses.is_empty():
			warning = "Szczur na sali!"
			continue
		rat.notice_left -= delta
		if rat.notice_left > 0.0:
			warning = "Szczur na sali! Złap go: %d s" % ceili(rat.notice_left)
			continue
		for customer in witnesses:
			customer.see_rat()
		witnesses.clear()
		rat.escape(_front_exit())
	if warning.is_empty() and $sewer.occupied and _customers_inside() > 0:
		warning = "Klienci na górze: %d" % _customers_inside()
	hud.show_warning(warning)

func _front_exit() -> Array[Vector3]:
	return [$customer_route/door.global_position, $customer_route/street.global_position]

# --- Klienci ---

func _schedule_customers(delay: float) -> void:
	get_tree().create_timer(delay, false).timeout.connect(_spawn_group)

# Przychodzi jedna osoba albo para (w tłoku więcej), o ile jest miejsce.
func _spawn_group() -> void:
	var wanted := 2 if randf() < PAIR_CHANCE else 1
	var crowd := _rush_left > 0
	if crowd:
		wanted = RUSH_SIZE + (RUSH_EXTRA if _rush_left == RUSH_GROUPS else 0)
		_rush_left -= 1
	for i in mini(wanted, _queue.size()):
		_spawn_customer(i, crowd)
	if not _queue.is_empty():
		_schedule_customers(RUSH_DELAY if _rush_left > 0
			else randf_range(MIN_DELAY, MAX_DELAY) * _pace()
				* Rating.delay_factor(Rating.average(_ratings)))

# Mnożnik przerw: noc od nocy gęstsza.
func _pace() -> float:
	return Endless.pace(night)

func _spawn_customer(place_in_group: int, crowd: bool) -> void:
	var slot := _free_index($counter_slots, &"slot")
	if slot < 0 or (slot >= COUNTER_PLACES and not crowd) or _customers_inside() >= MAX_INSIDE \
			or _queue.is_empty():
		return
	# Kaseko jest jeden: dopóki jest w lokalu, jego druga wizyta czeka na końcu kolejki.
	if _queue[0] == &"kaseko" and get_tree().get_nodes_in_group("customers").any(
			func(other): return other.giant):
		_queue.push_back(_queue.pop_front())
		if _queue[0] == &"kaseko":
			return
	var customer = Customer.instantiate()
	add_child(customer)
	customer.served.connect(_on_served)
	customer.fined.connect(_on_fined)
	customer.reviewed.connect(_on_reviewed)
	# Druga osoba z pary idzie krok za pierwszą.
	var street: Vector3 = $customer_route/street.global_position + Vector3(0, 0, -0.9 * place_in_group)
	customer.talk_requested.connect($dialog_box.open)
	var type_id: StringName = _queue.pop_front()
	# Zwykli klienci (i sanepid) nie mają postaci: mówią teksty ze wspólnej puli.
	var character: String = _pick_unused(
		Dialogs.characters_of(type_id), _used_characters, type_id)
	var gender: String = Dialogs.character(character).get("plec", _regular_gender())
	var first_name: String = Dialogs.character(character).get("stale_imie", "")
	if first_name.is_empty():
		first_name = _pick_unused(Dialogs.names(gender), _used_names, "Alex")
	customer.rule = _rule
	customer.start(type_id, character, gender, first_name, slot, street,
		$customer_route/door.global_position, $counter_slots.get_child(slot).global_position)
	customer.patience *= Endless.patience(night) * Rules.patience(customer.rule)
	Sfx.play_at($open_sign, "bell")

# Płeć zwykłego klienta: kobiety przychodzą, gdy są dla nich zdjęcia w extra/female.
func _regular_gender() -> String:
	return ["m", "k"].pick_random() if CustomerScript.extra_photos("k") else "m"

# Losuje coś, czego tej nocy jeszcze nie było (a gdy wszystko było, cokolwiek).
func _pick_unused(options: Array, used: Array, fallback: String) -> String:
	if options.is_empty():
		return fallback
	var fresh := options.filter(func(option): return not option in used)
	var picked: String = (fresh if fresh else options).pick_random()
	used.append(picked)
	return picked

# --- Hurtownia, kurier i ulepszenia ---

# Minuty zegara od otwarcia (dalej rosną po 04:00, gdy noc się przeciąga).
func _clock() -> float:
	return _elapsed / NIGHT_LENGTH * CLOCK_SPAN

func _run_courier() -> void:
	if _clock() < _courier_eta:
		return
	if _courier == Courier.OUT:
		_courier = Courier.WAITING
		_spawn_courier()
	elif _courier == Courier.BACK:
		_courier = Courier.HOME
		if not _next_trip.is_empty():
			var order := _next_trip
			_next_trip = {}
			_dispatch(order)
	_refresh_shop()

# [P]: hurtownia w każdej chwili nocy; gra stoi, dopóki jest otwarta.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("shop") and not _shop and not get_tree().paused \
			and not $player.busy and not overlay.visible:
		get_viewport().set_input_as_handled()
		_open_live_shop()

func _open_live_shop() -> void:
	_shop = Shop.new()
	_shop.live = true
	_shop.money = money
	_shop.rent = _rent
	_shop.bandage_price = Endless.bandage_price(night)
	_shop.owned = _owned()
	_shop.cart = _cart
	_shop.status = _courier_status
	_shop.courier_home = _courier == Courier.HOME
	_shop.sent.connect(_send_order)
	_shop.closed.connect(func():
		_shop = null
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	add_child(_shop)

func _refresh_shop() -> void:
	if not _shop:
		return
	_shop.money = money
	_shop.owned = _owned()
	_shop.courier_home = _courier == Courier.HOME
	_shop.refresh()

# Ulepszenia kupione albo już zamówione (żeby nie kupić drugi raz).
func _owned() -> Array:
	var result := _upgrades.duplicate()
	for order in [_trip, _next_trip, _new_order]:
		for id in order:
			if Shop.ITEMS[id]["once"]:
				result.append(id)
	return result

func _send_order(cost: int) -> void:
	money -= cost
	hud.show_money(money, _rent)
	var order := _cart.duplicate()
	_cart.clear() # ten sam słownik ma sklep
	if _courier == Courier.HOME:
		_dispatch(order)
	else:
		Shop.merge(_next_trip, order)
	Sfx.play($player, "cash")
	_refresh_shop()

# Kurier wyjeżdża z zamówieniem; za późno w nocy, to przyjdzie dopiero jutro.
func _dispatch(order: Dictionary) -> void:
	if _clock() + COURIER_TRIP.y > CLOCK_SPAN:
		Shop.merge(_new_order, order)
		return
	_trip = order
	_courier = Courier.OUT
	_courier_eta = _clock() + randf_range(COURIER_TRIP.x, COURIER_TRIP.y)

# Kiedy kurier mógłby wyjechać z kolejnym zamówieniem (minuta zegara).
func _next_departure() -> float:
	match _courier:
		Courier.OUT:
			return _courier_eta + COURIER_RETURN.y
		Courier.WAITING:
			return _clock() + COURIER_RETURN.y
		Courier.BACK:
			return _courier_eta
	return _clock()

func _clock_text(minute: float) -> String:
	var at := CLOCK_START + int(minute / 10.0) * 10
	return "%02d:%02d" % [floori(at / 60.0) % 24, at % 60]

func _courier_status() -> String:
	var lines: Array[String] = []
	match _courier:
		Courier.HOME:
			lines.append("Kurier jest w hurtowni. Po wysłaniu dojedzie w 1–2 godziny.")
		Courier.OUT:
			lines.append("Kurier jedzie do ciebie (%s), będzie ok. %s." % [
				Shop.describe(_trip), _clock_text(_courier_eta)])
		Courier.WAITING:
			lines.append("Kurier czeka przy ladzie z paczką.")
		Courier.BACK:
			lines.append("Kurier wraca do hurtowni, będzie tam ok. %s." % _clock_text(_courier_eta))
	if not _next_trip.is_empty():
		lines.append("Następnym kursem: " + Shop.describe(_next_trip))
	if not _new_order.is_empty():
		lines.append("Na jutro: " + Shop.describe(_new_order))
	if _next_departure() + COURIER_TRIP.y > CLOCK_SPAN:
		lines.append("UWAGA: kurier nie zdąży przed końcem nocy – nowe zamówienie przyjdzie dopiero następnej nocy.")
	return "\n".join(lines)

func _schedule_delivery(delay: float) -> void:
	get_tree().create_timer(delay, false).timeout.connect(_spawn_courier)

# Kurier staje przy ladzie i czeka, aż gracz odbierze od niego paczkę.
func _spawn_courier() -> void:
	var slot := _free_index($counter_slots, &"slot")
	if slot < 0:
		_schedule_delivery(DELIVERY_RETRY)
		return
	var courier = Customer.instantiate()
	add_child(courier)
	courier.talk_requested.connect($dialog_box.open)
	courier.delivered.connect(_on_delivered)
	var character: String = Dialogs.characters_of("kurier").pick_random()
	var data := Dialogs.character(character)
	courier.start(&"kurier", character, data.get("plec", "m"), data.get("stale_imie", "Kurier"),
		slot, $customer_route/street.global_position, $customer_route/door.global_position,
		$counter_slots.get_child(slot).global_position)
	Sfx.play_at($open_sign, "bell")
	hud.show_message("Dostawa! Odbierz paczkę od kuriera.", 5.0)

func _on_delivered() -> void:
	var received := _trip
	_trip = {}
	_courier = Courier.BACK
	_courier_eta = _clock() + randf_range(COURIER_RETURN.x, COURIER_RETURN.y)
	for id in received:
		match id:
			&"bandage":
				$player.bandages += received[id]
			&"real_meat":
				$prep_station/source_realmeat.refill(received[id])
			&"tortilla_s", &"tortilla_m", &"tortilla_l", &"salad", &"sauce":
				_source(id).refill(received[id] * Shop.ITEMS[id]["pack"])
			_:
				_upgrades.append(id)
	_apply_upgrades()
	hud.show_message("W paczce: " + Shop.describe(received), 6.0)
	Sfx.play($player, "ding")

func _apply_upgrades() -> void:
	if &"knife" in _upgrades:
		$sewer.sharpen_knife()
	if &"grinder" in _upgrades:
		$grinder.upgrade()

func _on_loot_found(kind: StringName, amount: int) -> void:
	if kind == &"bandage":
		$player.bandages += amount
		hud.show_message("Znaleziony bandaż. Prawie czysty.", 4.0)
	else:
		_add_money(amount)
		hud.show_message("Drobniaki ze ścieku: +%d zł" % amount, 4.0)
	Sfx.play($player, "cash")

# Po przyjęciu zamówienia klient idzie czekać do stolika (jeśli jest wolny).
func _on_talk_closed(customer: Node) -> void:
	if customer.ordered and not customer.fed and not customer.called and customer.seat < 0 \
			and customer.state == customer.State.WAITING:
		_seat_customer(customer)

func _seat_customer(customer: Node) -> void:
	# Losowe wolne krzesło, żeby klienci siadali przy różnych stolikach.
	var taken := get_tree().get_nodes_in_group("customers").map(
		func(other): return other.seat)
	var empty := range($seats.get_child_count()).filter(
		func(index): return not index in taken)
	if empty:
		var seat: int = empty.pick_random()
		customer.sit(seat, $seats.get_child(seat).global_position)

# --- Wołanie po imieniu ---

func _on_shout(text: String) -> void:
	if $sewer.occupied:
		hud.show_message("Z kanałów nikt cię nie usłyszy.", 3.0)
		return
	var wanted := _plain(text)
	for customer in get_tree().get_nodes_in_group("customers"):
		if not customer.is_hungry() or _plain(customer.first_name) != wanted:
			continue
		hud.show_message("Wołasz: \"%s!\"" % customer.first_name, 2.0)
		if customer.seat < 0:
			customer.say_already_here()
		else:
			_call_to_counter(customer)
		return
	hud.show_message("Wołasz: \"%s!\"\nNikt się nie odzywa." % text, 3.0)

func _call_to_counter(customer: Node) -> void:
	var taken := get_tree().get_nodes_in_group("customers").map(
		func(other): return other.slot)
	if not PICKUP_SLOT in taken:
		customer.come_to_counter(PICKUP_SLOT, $pickup.global_position)
		return
	var slot := _free_index($counter_slots, &"slot")
	if slot < 0:
		hud.show_message("Przy ladzie tłok, nie ma gdzie podejść.", 3.0)
		return
	customer.come_to_counter(slot, $counter_slots.get_child(slot).global_position)

# Imię bez wielkości liter, polskich znaków i wykrzykników.
func _plain(text: String) -> String:
	var plain := text.to_lower().replace("!", "").strip_edges()
	for pair in ["ąa", "ćc", "ęe", "łl", "ńn", "óo", "śs", "źz", "żz"]:
		plain = plain.replace(pair[0], pair[1])
	return plain

func _on_served(customer: Node, payment: int, may_sit: bool) -> void:
	if payment > 0:
		_paid += 1
		_add_money(payment)
		Sfx.play($player, "cash")
	# Obsłużony przy ladzie czasem idzie zjeść do stolika.
	if may_sit and customer.seat < 0 and randf() < SIT_CHANCE:
		_seat_customer(customer)

func _add_money(amount: int) -> void:
	money += amount
	_earned += amount
	hud.show_money(money, _rent)
	hud.show_payment(amount)

func _on_fined() -> void:
	_night_fines += 1
	money -= FINE
	hud.show_money(money, _rent)
	hud.show_payment(-FINE)
	hud.show_message("To był SANEPID! Mandat: %d zł" % FINE, 5.0)
	Sfx.play($player, "whistle")

func _on_reviewed(stars: int, text: String, author: String) -> void:
	_reviews.append({"stars": stars, "text": text, "author": author})
	Rating.add(_ratings, stars)
	hud.show_rating(Rating.average(_ratings))

# Pierwszy marker, którego numeru nie zajmuje żaden klient (-1 = brak).
func _free_index(markers: Node, property: StringName) -> int:
	var taken := get_tree().get_nodes_in_group("customers").map(
		func(customer): return customer.get(property))
	for i in markers.get_child_count():
		if not i in taken:
			return i
	return -1

func _customers_inside() -> int:
	return get_tree().get_nodes_in_group("customers").filter(
		func(customer): return customer.state != customer.State.LEAVING).size()

func _marker_positions(parent: Node) -> Array[Vector3]:
	var positions: Array[Vector3] = []
	for marker in parent.get_children():
		positions.append(marker.global_position)
	return positions
