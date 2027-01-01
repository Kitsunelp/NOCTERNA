extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var demo = load("res://visuals/demo/lookdev.tscn").instantiate()
	root.add_child(demo)
	var player = demo.player
	player.set_physics_process(false)
	await physics_frame
	await physics_frame
	var dt := 1.0 / 60.0
	for i in 60:
		player.step_motion(dt, Vector2.ZERO, false, false)
	assert(player.is_on_floor())
	var y: float = player.position.y
	for i in 30:
		player.step_motion(dt, Vector2.ZERO, false, i == 0)
	assert(player.position.y > y + 1.0)
	for i in 60:
		player.step_motion(dt, Vector2.ZERO, false, false)
	assert(player.is_on_floor())
	for i in 60:
		player.step_motion(dt, Vector2.UP, false, false)
	assert(player.position.z > 23 and player.position.z < 25)
	for i in 60:
		player.step_motion(dt, Vector2.UP, true, false)
	assert(player.position.z < 17)
	player.reset_at(Vector3(-5.4,1,14))
	for i in 120:
		player.step_motion(dt, Vector2.UP, true, false)
	assert(player.position.z > 10.5 and player.position.z < 11)
	player.reset_at(Vector3(demo._path_center(-24),1,-20))
	for i in 120:
		player.step_motion(dt, Vector2.UP, false, false)
	assert(player.position.z < -26 and player.is_on_floor())
	for side in [-1,1]:
		var start := Vector3(-4,0.2,-4) if side < 0 else Vector3(6.2,0.2,-5)
		player.reset_at(start)
		for i in 120:
			player.step_motion(dt,Vector2(side,0),false,false)
		var counter := -9.0 if side < 0 else 10.0
		assert(absf(player.position.x-counter)<0.5 and player.is_on_floor())
		for i in 90:
			player.step_motion(dt,Vector2(-side,0),false,false)
		assert(absf(player.position.x-counter)>3.0)
	demo._reset_player()
	assert(player.position.z == 28 and player.velocity == Vector3.ZERO)
	print("Player tests passed")
	quit()
