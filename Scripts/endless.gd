extends RefCounted
# Tryb Endless: noce bez końca i czynsz po każdej. Wszystkie liczby trudności są tutaj.
# Założenie: dobra noc to ok. 25 zł z klienta. Czynsz zostawia na początku spory zapas, a od
# ok. 11. nocy (gdy klientów już nie przybywa) przerasta zarobek i zjada oszczędności.

const RENT_START := 150
const RENT_STEP := 40
const CUSTOMERS_START := 8
const CUSTOMERS_STEP := 2
const CUSTOMERS_MAX := 20
const SECOND_SANEPID_NIGHT := 8
const OWNER_CHANCE := 0.5 # pani od Pimpka, od 2. nocy
const PACE_STEP := 0.05 # o tyle krótsze przerwy między klientami i szczurami co noc
const PACE_MIN := 0.6
const PATIENCE_STEP := 0.03
const PATIENCE_MIN := 0.7
const RAT_HP_STEP := 0.06
const RAT_HP_MAX := 2.0
const RAT_BITE_STEP := 0.05
const RAT_BITE_MAX := 1.8
# Limity leczenia: bez nich ostry nóż i zapas bandaży dawałyby nieśmiertelność.
const BANDAGE_LIMIT := 3 # użyć na noc
const KEBAB_LIMIT := 4 # zjedzonych kebabów na noc
const BANDAGE_PRICE := 20
const BANDAGE_PRICE_STEP := 5 # drożeje co noc

static func rent(night: int) -> int:
	return RENT_START + RENT_STEP * (night - 1)

static func bandage_price(night: int) -> int:
	return BANDAGE_PRICE + BANDAGE_PRICE_STEP * (night - 1)

# Mnożniki dla danej nocy.
static func pace(night: int) -> float:
	return maxf(1.0 - PACE_STEP * (night - 1), PACE_MIN)

static func patience(night: int) -> float:
	return maxf(1.0 - PATIENCE_STEP * (night - 1), PATIENCE_MIN)

static func rat_hp(night: int) -> float:
	return minf(1.0 + RAT_HP_STEP * (night - 1), RAT_HP_MAX)

static func rat_bite(night: int) -> float:
	return minf(1.0 + RAT_BITE_STEP * (night - 1), RAT_BITE_MAX)

# Kto przychodzi (bez Kaseko; kolejność losuje game.gd).
static func customers(night: int, pimpek_free: bool) -> Array[StringName]:
	var list: Array[StringName] = [&"student", &"smakosz"]
	if night % 2 == 1:
		list.append(&"babcia")
	if night >= 2:
		list.append(&"sanepid")
	if night >= SECOND_SANEPID_NIGHT:
		list.append(&"sanepid")
	if night >= 2 and pimpek_free and randf() < OWNER_CHANCE:
		list.append(&"wlasciciel")
	for i in mini(2 + night / 3, 4):
		list.append(&"charakter")
	var count := mini(CUSTOMERS_START + CUSTOMERS_STEP * (night - 1), CUSTOMERS_MAX)
	while list.size() < count:
		list.append(&"regular")
	return list
