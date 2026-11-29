@static_unload
extends RefCounted
## Data tables extracted from the user's verified ROM; natively consumed.
const LENGTH = 1280.0
const COUNT = 26
const SOURCE = "https://www.computerarcheology.com/Arcade/MoonPatrol/Code.html"
static var DATA: Dictionary = {}

static func ensure_loaded() -> bool:
	if not DATA.is_empty():
		return true
	var filename = preload("res://asset_source.gd").path("original_course.json")
	if not FileAccess.file_exists(filename):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(filename))
	if not parsed is Dictionary or not parsed.has("courses") or not parsed.has("controller"):
		return false
	DATA = parsed
	return true

static func build(champion: bool) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for event in DATA.courses[1 if champion else 0].events:
		result.append(event.duplicate(true))
	return result

static func stage(section: int) -> int:
	return mini(4, int(section / 5))

static func height(world_x: float, champion: bool) -> float:
	var samples: Array = DATA.courses[1 if champion else 0].terrain
	var index = clampi(int(world_x / 4), 0, samples.size() - 1)
	return float(samples[index]) - 10.0
