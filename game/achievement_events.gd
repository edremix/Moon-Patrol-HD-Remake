extends RefCounted
## Native adaptation of the 26-goal arcade set; see docs/ACHIEVEMENTS.md.
## Session frame, Casual state and evidence are never saved or rewound.
var enabled = OS.get_name() == "Windows" and OS.get_environment("MPATROL_ACH_EVENTS") == "1"
var sink: Callable
var frame: int = 0
var tainted = false
var emitted: Dictionary = {}
var submitted = false
var deaths = 0
var bonus_lives = 0
var unassisted_run = true
var current_course = 0
var last_point = 0
var course_valid = true
var rebase = false
var active: Dictionary = {}
var sampled_motion: Dictionary = {}
const CHALLENGES = [
	{"event":"arcade_fast_0e", "course":0, "start":0, "end":5},
	{"event":"arcade_no_jump_pr", "course":0, "start":16, "end":18},
	{"event":"arcade_no_fire_vw", "course":0, "start":22, "end":23},
	{"event":"arcade_full_jk", "course":1, "start":10, "end":11},
	{"event":"arcade_min_jm", "course":0, "start":10, "end":13}
]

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
	active.clear()
	sampled_motion.clear()
	submitted = false
	deaths = 0
	bonus_lives = 0
	unassisted_run = true
	current_course = 0
	last_point = 0
	course_valid = true
	rebase = false
	_open_ranges()

func _open_ranges() -> void:
	for challenge in CHALLENGES:
		if (0 if current_course == 0 else 1) == challenge.course and last_point == challenge.start:
			active[challenge.event] = true
			sampled_motion[challenge.event] = false

func casual(reason: String) -> void:
	if not tainted:
		tainted = true
		send({"t":"casual", "reason":reason})
	# Even a Casual session must not invent evidence from before a restoration.
	active.clear()
	unassisted_run = false
	course_valid = false
	rebase = true

func loaded() -> void:
	casual("save_state")
	send({"t":"save_loaded", "frame":frame})

func score_changed(old: int, current: int) -> void:
	for target in [20000, 40000, 80000]:
		if old < target and current >= target:
			event("arcade_score_" + str(target))

func extra_life() -> void:
	bonus_lives += 1
	if bonus_lives == 3 and deaths == 0 and unassisted_run:
		event("arcade_three_bonus_lives")

func died() -> void:
	deaths += 1
	active.clear()

func aircraft(kind: int) -> void:
	# The remake's type-1 violet interceptor does not yet perform a true dive.
	if kind == 1:
		event("arcade_interceptor")

func squadron(count: int) -> void:
	if count in [4, 5]:
		event("arcade_squadron_" + str(count))

func ground_destroyed(kind: String) -> void:
	if kind == "rocket":
		event("arcade_hovercraft")
	elif kind == "plant":
		event("arcade_plant")

func projectile(digs_crater: bool) -> void:
	event("arcade_crater_prevented" if digs_crater else "arcade_projectile")

func jumped() -> void:
	active.erase("arcade_no_jump_pr")

func fired() -> void:
	active.erase("arcade_no_fire_vw")

func movement(direction: float, airborne: bool) -> void:
	for name in ["arcade_full_jk", "arcade_min_jm"]:
		if active.has(name):
			sampled_motion[name] = true
	if direction < 0.95:
		active.erase("arcade_full_jk")
	if direction > -0.95:
		active.erase("arcade_min_jm")
	if airborne:
		active.erase("arcade_no_jump_pr")

func time_bonus(points: int) -> void:
	if points > 0:
		event("arcade_time_bonus")

func checkpoint(course: int, point: int, sector_seconds: float = 999.0) -> void:
	if course < 0 or point < 1 or point > 26:
		return
	if course == current_course and point == last_point and not rebase:
		return
	var consecutive = not rebase and course == current_course and point == last_point + 1
	if not consecutive:
		active.clear()
		course_valid = false
		unassisted_run = false
		rebase = false
	current_course = course
	last_point = point
	for challenge in CHALLENGES:
		if active.has(challenge.event) and point == challenge.end:
			var witnessed = challenge.event not in ["arcade_full_jk", "arcade_min_jm"] or sampled_motion.get(challenge.event, false)
			if witnessed and (challenge.event != "arcade_fast_0e" or (sector_seconds >= 0.0 and int(sector_seconds) <= 58)):
				event(challenge.event)
			active.erase(challenge.event)
	if course == 0 and point == 5 and course_valid:
		event("arcade_beginner_e")
	if course > 0 and point in [5, 10, 15, 20, 26] and deaths == 0 and unassisted_run and course_valid:
		event("arcade_deathless_" + {5:"0e",10:"ej",15:"jo",20:"ot",26:"tz"}[point])
	if point == 26:
		if course_valid:
			if course == 0:
				event("arcade_beginner_clear")
			elif course == 1:
				event("arcade_champion_1")
			elif course == 2:
				event("arcade_champion_2")
		current_course = course + 1
		last_point = 0
		course_valid = true
	_open_ranges()

func game_over(score: int) -> void:
	if not submitted:
		submitted = true
		send({"t":"lboard", "id":1, "value":clampi(score,0,2147483647), "frame":frame})
