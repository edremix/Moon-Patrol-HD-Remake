extends RefCounted
## Session metadata deliberately excluded from saves and rewind snapshots.
var enabled = OS.get_name() == "Windows" and OS.get_environment("MPATROL_ACH_EVENTS") == "1"
var sink: Callable
var frame: int = 0
var tainted = false
var emitted: Dictionary = {}
var frontier = 0
var kills = 0
var clean = true
var submitted = false

func send(message: Dictionary) -> void:
	if sink.is_valid():
		sink.call(message.duplicate(true))
	elif enabled:
		print("MPATROL_ACH " + JSON.stringify(message))

func tick() -> void:
	frame += 1

func event(name: String) -> void:
	if emitted.has(name):
		return
	emitted[name] = true
	send({"t":"event", "name":name, "frame":frame})

func new_run() -> void:
	emitted.clear()
	frontier = 0
	kills = 0
	clean = true
	submitted = false

func casual(reason: String) -> void:
	if not tainted:
		tainted = true
		send({"t":"casual", "reason":reason})
	clean = false

func loaded() -> void:
	casual("save_state")
	send({"t":"save_loaded", "frame":frame})

func score_changed(old: int, current: int) -> void:
	for target in [10000, 25000, 50000]:
		if old < target and current >= target:
			event("score_" + str(target))

func aircraft() -> void:
	kills += 1
	event("first_aircraft")
	if kills >= 20:
		event("aircraft_20")

func checkpoint(course: int, point: int) -> void:
	var position = course * 26 + point
	if position <= frontier:
		return
	# Skipped checkpoints (including loaded progress) cannot earn a clean section.
	if clean and position == frontier + 1:
		event("clean_section")
	frontier = position
	clean = true
	if course == 0:
		if point == 1:
			event("checkpoint_b")
		if point in [5, 10, 15, 20]:
			event("normal_" + {5:"f",10:"k",15:"p",20:"u"}[point])
		if point == 26:
			event("normal_course_clear")
	else:
		if point in [5, 15]:
			event("champion_" + {5:"f",15:"p"}[point])
		if point == 26:
			event("champion_course_clear")

func game_over(score: int) -> void:
	if not submitted:
		submitted = true
		send({"t":"lboard", "id":1, "value":clampi(score,0,2147483647), "frame":frame})
