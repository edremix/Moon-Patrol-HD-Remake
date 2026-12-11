extends SceneTree
var failures = 0
func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + label)
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not game.assets_ready:
		printerr("Generate private GameData and pass --data-dir before this integration test")
		quit(2)
		return
	game.test_mode = true
	game.test_invulnerable = true
	game.achievements.casual("test")
	game._start_game()
	for pair in [[0,"0"],[1,"A"],[5,"E"],[10,"J"],[15,"O"],[20,"T"],[26,"Z"]]:
		check(game._checkpoint_name(pair[0])==pair[1], "checkpoint label "+str(pair[0]))
	game._add_score(9999)
	check(game.lives==3,"no early bonus")
	game._add_score(1)
	check(game.lives==4,"10k bonus")
	game._add_score(10000)
	check(game.lives==4,"no 20k bonus")
	game._add_score(10000)
	check(game.lives==5,"30k bonus")
	game._add_score(20000)
	check(game.lives==6 and game.achievements.emitted.has("arcade_three_bonus_lives"),"50k bonus and full fleet")
	game._add_score(50000)
	check(game.lives==6,"no later score bonuses")
	game._start_game()
	game._add_score(80000)
	check(game.lives==6,"one score increase crosses all three bonuses")
	# Exercise real checkpoint/course transitions without artificial collisions.
	game.lives=3
	for course in 3:
		for point in range(1,27):
			game.distance=point*1280.0+512
			game._update_game(0.001)
	check(game.course==3 and game.lives==3,"three full courses, no course-completion extra life")
	for name in ["arcade_beginner_clear","arcade_champion_1","arcade_champion_2"]:
		check(game.achievements.emitted.has(name),"real transition "+name)
	game._start_game()
	game._die()
	game.state="playing"
	game._add_score(50000)
	check(not game.achievements.emitted.has("arcade_three_bonus_lives"),"real death cancels no-death fleet")
	game._start_game()
	for count in [4,5]:
		game.groups[count]={"remaining":count,"total":count}
		for index in count:
			var enemy={"x":170.0,"y":60.0,"type":1,"phase":0.0,"group":count}
			game._kill_enemy(enemy)
			var score_after=game.score
			game._kill_enemy(enemy)
			check(game.score==score_after,"already-dead enemy ignored")
	check(game.achievements.emitted.has("arcade_squadron_4") and game.achievements.emitted.has("arcade_squadron_5"),"actual four/five squadron completion")
	check(game.achievements.emitted.has("arcade_interceptor"),"actual interceptor kill")
	for kind in ["rocket","plant"]:
		game._hit_ground({"x":180.0,"kind":kind,"w":26.0,"hp":1})
	check(game.achievements.emitted.has("arcade_hovercraft") and game.achievements.emitted.has("arcade_plant"),"actual ground kills")
	for dig in [false,true]:
		var position=Vector2(170,80)
		game.shots.assign([{"pos":position,"vel":Vector2.ZERO,"age":0.0}])
		game.bombs.assign([{"pos":position,"vel":Vector2.ZERO,"dig":dig}])
		game._update_game(0.0)
	check(game.achievements.emitted.has("arcade_projectile") and game.achievements.emitted.has("arcade_crater_prevented"),"actual projectile interception")
	game._start_game()
	for point in range(1,17):
		game.achievements.checkpoint(0,point)
	game._jump()
	game.achievements.checkpoint(0,17)
	game.achievements.checkpoint(0,18)
	check(not game.achievements.emitted.has("arcade_no_jump_pr"),"actual jump invalidates range")
	game._start_game()
	for point in range(1,23):
		game.achievements.checkpoint(0,point)
	game._fire()
	game.achievements.checkpoint(0,23)
	check(not game.achievements.emitted.has("arcade_no_fire_vw"),"actual shot invalidates range")
	# Native motion calibration: default full-right input produces display 058.
	var data=load("res://course_data.gd").DATA
	var motion=load("res://original_motion.gd").new(data)
	var distance=0.0
	var seconds=0.0
	var reached=false
	for tick in 6000:
		var change=motion.advance(1.0/60,1.0)
		distance+=change.x
		seconds+=1.0/60
		if int((distance+change.y-16-248)/1280)>=5:
			reached=true
			break
	check(reached and int(seconds)==58,"058 target reachable by native motion")
	print("Arcade native rules: ","PASS" if failures==0 else "FAIL","; full-throttle 0-E = ",seconds," seconds")
	game.music.stop();game.music.stream=null
	game.audio.stop();game.synth=null;game.audio.stream=null
	await create_timer(0.25).timeout
	game.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
