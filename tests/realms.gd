extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var demo = load("res://visuals/demo/lookdev.tscn").instantiate()
	root.add_child(demo)
	demo.set_process(false)
	var player = demo.player
	player.set_physics_process(false)
	var heights := []
	var count := 0
	for i in [1,2,3,4,5,0]:
		var old = demo.landscape
		var event := InputEventKey.new()
		event.keycode = KEY_1+i
		event.pressed = true
		demo._unhandled_input(event)
		assert(demo.realm_index == i and not old.is_inside_tree())
		assert(demo.landscape.name == demo.LOOKS[i].title)
		var height: float = demo.ground_height(168,-277)
		assert(not heights.has(height))
		heights.append(height)
		await physics_frame
		await physics_frame
		for j in 60:
			player.step_motion(1.0/60,Vector2.ZERO,false,false)
		assert(player.is_on_floor())
		if i == 0:
			assert(is_instance_valid(demo._windmill))
			break
		assert(demo.landscape.has_node("Home4"))
		for child in demo.landscape.get_children():
			if not child is Marker3D:
				continue
			var door: Transform3D = child.transform
			player.reset_at(door*Vector3(0,0.2,4.9))
			player.basis = door.basis
			for j in 80:
				player.step_motion(1.0/60,Vector2.UP,false,false)
			var interior: Vector3 = door.affine_inverse()*player.position
			assert(interior.z < 0 and interior.z > -2.9 and player.is_on_floor())
			demo.climate.tick(0.02,player.position,demo.renderer)
			assert(demo.climate.sheltered)
			for j in 80:
				player.step_motion(1.0/60,Vector2.DOWN,false,false)
			assert((door.affine_inverse()*player.position).z > 3)
			count += 1
		demo._reset_player()
		for j in 360:
			player.step_motion(1.0/60,Vector2.UP,true,false)
		assert(player.position.z < -17)
	print("Realm switches, arrivals, roads, shelter and ",count," house entrances passed")
	quit()
