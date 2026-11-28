extends RefCounted
# Zapis na dysku: osobno dla fabuły i trybu Endless (stan na początek nocy) oraz rekord Endless.

const PATH := "user://zapis_%s.dat"
const RECORD_PATH := "user://rekord_endless.dat"

# Pusty słownik = brak zapisu (albo uszkodzony).
static func read(endless: bool) -> Dictionary:
	var data = _load(_path(endless))
	if data is Dictionary and data.has("night"):
		return data
	return {}

static func write(endless: bool, state: Dictionary) -> void:
	_store(_path(endless), state)

static func erase(endless: bool) -> void:
	if FileAccess.file_exists(_path(endless)):
		DirAccess.remove_absolute(_path(endless))

# Najwięcej opłaconych nocy w trybie Endless.
static func record() -> int:
	var data = _load(RECORD_PATH)
	return data if data is int else 0

# Zwraca true, gdy to nowy rekord.
static func save_record(nights: int) -> bool:
	if nights <= record():
		return false
	_store(RECORD_PATH, nights)
	return true

static func _path(endless: bool) -> String:
	return PATH % ("endless" if endless else "fabula")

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
