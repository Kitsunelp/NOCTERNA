extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var demo = load("res://visuals/demo/lookdev.tscn").instantiate()
	root.add_child(demo)
	demo.set_process(false)
	var world = demo.terrain
	var player = demo.player
	player.set_physics_process(false)
	var dt := 1.0/60.0
	while not world.pending.is_empty():
		world.stream(player.position)
	assert(world.tiles.size() == 49)
	var first = world.tiles[Vector2i.ZERO]
	var vertices = first.get_child(0).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var neighbor = world.tiles[Vector2i.RIGHT].get_child(0).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for j in 41:
		assert(vertices[41*j+40] == neighbor[41*j])
	for key in [KEY_F1,KEY_F3]:
		var event := InputEventKey.new()
		event.pressed = true
		event.keycode = key
		demo._unhandled_input(event)
	assert(not demo.layer.visible and demo.fps.visible)
	var signs := []
	for node in demo.landscape.get_children():
		if node is Label3D:
			signs.append(node.text)
	assert("TWIN MOONS INN" in signs and "ASH & IRON" in signs)
	var tree = first.get_child(2).multimesh.get_instance_transform(0)
	await physics_frame
	await physics_frame
	var space = demo.get_world_3d().direct_space_state
	for site in [Vector3(-9,0,-4),Vector3(10,0,-5),Vector3(3.7,0,-5),Vector3(-62,0,-68)]:
		var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(site+Vector3.UP*60,site+Vector3.UP*0.3))
		assert(not hit.is_empty())
	for i in 1170:
		player.step_motion(dt,Vector2.UP,true,false)
		world.stream(player.position)
		assert(player.position.y > -0.15)
	assert(player.position.z < -124)
	for corner in [Vector2i(12,12),Vector2i(-12,-12),Vector2i(-12,12),Vector2i(12,-12)]:
		var x: float = corner.x*80
		var z: float = corner.y*80
		player.reset_at(Vector3(x,world.height_at(x,z)+1,z))
		world.update_center(player.position)
		assert(world.tiles.has(corner) and world.pending.size() == 15)
		await physics_frame
		await physics_frame
		for i in 90:
			player.step_motion(dt,Vector2.ZERO,false,false)
		assert(player.is_on_floor())
	var falls := InputEventKey.new()
	falls.pressed = true
	falls.keycode = KEY_B
	demo._unhandled_input(falls)
	await physics_frame
	await physics_frame
	for i in 60:
		player.step_motion(dt,Vector2.ZERO,false,false)
	assert(player.is_on_floor() and absf(player.position.y-11)<0.1)
	assert(demo.landscape.has_node("Veilwater"))
	for target in [-91,-182,-700,28]:
		demo._travel(target)
		await physics_frame
		await physics_frame
		for i in 60:
			player.step_motion(dt,Vector2.ZERO,false,false)
		assert(player.is_on_floor())
	demo._travel(-700)
	await physics_frame
	await physics_frame
	for i in 300:
		player.step_motion(dt,Vector2.UP,true,false)
	assert(player.position.z < -733 and player.is_on_floor())
	demo._reset_player()
	assert(tree == world.tiles[Vector2i.ZERO].get_child(2).multimesh.get_instance_transform(0))
	print("Verdant passed: seams, north road, bridge, four corners, travel and repeatable trees")
	quit()
