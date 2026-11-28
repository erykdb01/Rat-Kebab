extends RefCounted
# Zasada nocy z kartki od kierownika: od 2. nocy losowa, inna niż poprzednia. Klient o niej
# nie mówi. Działanie: customer.gd (ocena kebaba) i game.gd (cierpliwość). Kaseko nie dotyczy.

const ALL := {
	&"surowka": "Surówka w każdym kebabie,\nnawet niezamówiona.",
	&"tortilla": "Każdy kebab w dodatkowej\ntortilli.",
	&"sos_na_wierzchu": "Jeśli jest sos, to na samym\nwierzchu.",
	&"mieso_na_spodzie": "Mięso zawsze na samym\nspodzie.",
	&"napiwki": "Noc wypłat: napiwki ×2,\nklienci niecierpliwi.",
	&"drozyzna": "Drożyzna: kebab +5 zł,\nbłąd kosztuje 2×.",
}
# Zasady o składzie kebaba: wtedy klienci nie dyktują własnej kolejności.
const RECIPE: Array[StringName] = [&"surowka", &"tortilla", &"sos_na_wierzchu", &"mieso_na_spodzie"]
const RUSHED_PATIENCE := 0.8 # przy "napiwki"
const TIP_FACTOR := 2 # przy "napiwki"
const PRICE_BONUS := 5 # przy "drozyzna"
const MISTAKE_FACTOR := 2 # przy "drozyzna"

static func pick(previous: StringName) -> StringName:
	return ALL.keys().filter(func(id): return id != previous).pick_random()

# Treść w jednej linii; pusta, gdy zasady nie ma.
static func line(id: StringName) -> String:
	return str(ALL.get(id, "")).replace("\n", " ")
