extends RefCounted
# Zapis na dysku (stan na początek nocy) oraz rekord opłaconych nocy.

const PATH := "user://zapis_endless.dat"
const RECORD_PATH := "user://rekord_endless.dat"

# Pusty słownik = brak zapisu (albo uszkodzony).
static func read() -> Dictionary:
	var data = _load(PATH)
	if data is Dictionary and data.has("night"):
		return data
	return {}

static func write(state: Dictionary) -> void:
	_store(PATH, state)

static func erase() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)

# Najwięcej opłaconych nocy.
static func record() -> int:
	var data = _load(RECORD_PATH)
	return data if data is int else 0

# Zwraca true, gdy to nowy rekord.
static func save_record(nights: int) -> bool:
	if nights <= record():
		return false
	_store(RECORD_PATH, nights)
	return true

static func _load(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	return file.get_var() if file else null

static func _store(path: String, value: Variant) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_var(value)
	else:
		push_error("Nie udało się zapisać: " + path)
