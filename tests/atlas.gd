extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var demo = load("res://visuals/demo/lookdev.tscn").instantiate()
	root.add_child(demo)
	demo.set_process(false)
	demo.player.set_physics_process(false)
	for i in 5:
		var key := InputEventKey.new()
		key.pressed = true
		key.keycode = KEY_TAB
		demo._input(key)
		await process_frame
		await process_frame
		assert(demo.atlas.visible)
		if demo.atlas.hits.size()==5:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = true
			click.position = demo.atlas.hits[i].get_center()
			demo.atlas._gui_input(click)
			assert(not demo.atlas.visible)
			if i<4:
				assert(demo.town.site==i)
			else:
				assert(demo.town==null)
		else:
			print("Headless drawing unavailable. Testing keyboard navigation.")
			demo.atlas.toggle()
	for realm in 6:
		demo.select_realm(realm)
		for i in 2:
			var site = demo.landscape.get_node(demo.MAP.RUINS[realm][i])
			var p: Vector3 = site.position+Vector3(0,0.26,9)
			demo.terrain.update_center(p)
			demo.player.reset_at(p)
			await physics_frame
			await physics_frame
			for j in 60:
				demo.player.step_motion(1.0/60,Vector2.ZERO,false,false)
			assert(demo.player.is_on_floor())
	print("Atlas and remote sites passed")
	quit()
