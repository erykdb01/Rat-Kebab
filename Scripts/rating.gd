extends RefCounted
# Ocena lokalu: średnia z ostatnich WINDOW opinii, więc liczy się obecna forma i złą passę da się
# odrobić. Im niższa, tym mniej klientów i dłuższe przerwy między nimi.

const WINDOW := 20
const START_STARS := 4 # nowy lokal zaczyna z kilkoma opiniami na start
const START_COUNT := 5
const NEUTRAL := 4.0 # przy tej ocenie ruch jest zwyczajny
const FEWEST := 0.55 # mnożnik liczby klientów przy 1 gwiazdce
const MOST := 1.15 # i przy 5
const SLOWEST := 1.6 # mnożnik przerw przy 1 gwiazdce
const FASTEST := 0.9 # i przy 5
const MIN_CUSTOMERS := 5 # tylu przyjdzie nawet do najgorszej budki

static func fresh() -> Array:
	var stars := []
	for i in START_COUNT:
		stars.append(START_STARS)
	return stars

static func add(stars: Array, value: int) -> void:
	stars.append(value)
	while stars.size() > WINDOW:
		stars.pop_front()

static func average(stars: Array) -> float:
	if stars.is_empty():
		return NEUTRAL
	var total := 0
	for value in stars:
		total += value
	return float(total) / stars.size()

# Skraca lub wydłuża listę gości nocy; najpierw ubywa (i przybywa) zwykłych.
static func resize_queue(queue: Array[StringName], rating: float) -> void:
	var wanted := maxi(roundi(queue.size() * _scale(rating, FEWEST, MOST)), MIN_CUSTOMERS)
	while queue.size() < wanted:
		queue.append(&"regular")
	while queue.size() > wanted:
		var index := queue.find(&"regular")
		if index < 0:
			index = queue.find(&"charakter")
		queue.remove_at(maxi(index, 0))

static func delay_factor(rating: float) -> float:
	return _scale(rating, SLOWEST, FASTEST)

# Wartość dla oceny: "worst" przy 1, 1.0 przy NEUTRAL, "best" przy 5.
static func _scale(rating: float, worst: float, best: float) -> float:
	if rating < NEUTRAL:
		return remap(rating, 1.0, NEUTRAL, worst, 1.0)
	return remap(rating, NEUTRAL, 5.0, 1.0, best)
