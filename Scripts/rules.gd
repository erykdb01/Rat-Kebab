extends RefCounted
# Zasada nocy z kartki od kierownika: od 2. nocy losowana z tych, których jeszcze nie było
# (po wyczerpaniu wszystkich od nowa). Klient o niej nie mówi. Działanie: customer.gd
# (zamówienie i ocena kebaba) i game.gd (cierpliwość). Kaseko nie dotyczy.

const ALL := {
	&"surowka": "Promocja franczyzy: surówka w każdym kebabie. Nawet gdy ktoś chce „bez”.",
	&"sos_zwazony": "Sos się zważył. Nie dawaj go nikomu, nawet jak prosi. Tłumacz się alergią.",
	&"sos_gratis": "Promocja sosowa: kto chce sos, dostaje podwójny. Za darmo, nie dyskutuj.",
	&"skapstwo": "Oszczędzamy: sos i surówka najwyżej po jednej porcji, nawet jak proszą o więcej.",
	&"wyplata": "Noc wypłat: klienci mają kasę, ale się spieszą. Napiwki ×2, cierpliwość mniejsza.",
	&"inflacja": "Inflacja: kebab +5 zł. Za to za pomyłkę klient odlicza sobie podwójnie.",
	&"glodomory": "Za ścianą zjazd kulturystów. Każdy weźmie dużego.",
	&"miesozercy": "Noc mięsożerców: każdy chce podwójne mięso. Dopłata jak zwykle.",
	&"tajniak": "Uwaga: przyjdzie tajemniczy klient z centrali. Dziś każda pomyłka to 1★.",
	&"recenzent": "Dobra prasa: bezbłędny kebab zawsze daje 5★, nawet podany powoli.",
	&"mecz": "Mecz w telewizji: klienci są cierpliwi, ale napiwków nie dają.",
	&"zbiorka": "Zbiórka na nowy szyld: z każdego kebaba 3 zł idzie do puszki kierownika.",
	&"rozmiar": "Tortille są na wagę: za kebab w złym rozmiarze klient nie płaci wcale.",
}
const RUSHED_PATIENCE := 0.8 # "wyplata"
const TIP_FACTOR := 2 # "wyplata"
const PRICE_BONUS := 5 # "inflacja"
const MISTAKE_FACTOR := 2 # "inflacja"
const CALM_PATIENCE := 1.5 # "mecz"
const CHARITY := 3 # "zbiorka"

# Zasada spoza "used"; gdy były już wszystkie, od nowa (byle nie ta sama co ostatnio).
static func pick(used: Array) -> StringName:
	var fresh := ALL.keys().filter(func(id): return not id in used)
	if fresh.is_empty():
		fresh = ALL.keys().filter(func(id): return used.is_empty() or id != used[-1])
	return fresh.pick_random()

static func text(id: StringName) -> String:
	return ALL.get(id, "")

# Mnożnik cierpliwości klienta.
static func patience(id: StringName) -> float:
	return {&"wyplata": RUSHED_PATIENCE, &"mecz": CALM_PATIENCE}.get(id, 1.0)

# Czego zasada wymaga zamiast zamówienia, o którym mówi klient.
static func wanted(id: StringName, order: Array[StringName]) -> Array[StringName]:
	var result: Array[StringName] = order.duplicate()
	match id:
		&"surowka":
			if not &"salad" in result:
				result.append(&"salad")
		&"sos_zwazony":
			result.erase(&"sauce")
			result.erase(&"sauce")
		&"sos_gratis":
			if result.count(&"sauce") == 1:
				result.append(&"sauce")
		&"skapstwo":
			for item in [&"salad", &"sauce"]:
				while result.count(item) > 1:
					result.erase(item)
	return result
