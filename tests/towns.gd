extends SceneTree
var failures := 0
func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		printerr(msg)

func _run() -> void:
	var demo = load("res://visuals/demo/lookdev.tscn").instantiate()
	root.add_child(demo)
	demo.set_process(false)
	var player = demo.player
	player.set_physics_process(false)
	var dt := 1.0/60
	var total := 0
	var open := 0
	for realm in 6:
		demo.select_realm(realm)
		var crossroads = demo.landscape.get_node("Crossroads")
		total += crossroads.get_meta("houses")
		open += crossroads.get_meta("doors").size()
		demo.terrain.update_center(Vector3(0,0,80))
		demo.terrain.build(Vector2i(1,1))
		demo.terrain.build(Vector2i(-1,1))
		await physics_frame
		await physics_frame
		for door in crossroads.get_meta("doors"):
			player.reset_at(door*Vector3(0,0.2,4.65))
			player.basis = door.basis
			for j in 76:
				player.step_motion(dt,Vector2.UP,false,false)
			check((door.affine_inverse()*player.position).z<0 and player.is_on_floor(),"crossroads entry")
			demo.climate.tick(dt,player.position,demo.renderer)
			check(demo.climate.sheltered,"crossroads shelter")
		demo.atlas.toggle()
		await process_frame
		await process_frame
		demo.atlas.toggle()
		for i in 6:
			var start := Time.get_ticks_msec()
			var key := InputEventKey.new()
			key.pressed = true
			key.keycode = [KEY_I,KEY_L,KEY_K,KEY_J,KEY_U,KEY_O][i]
			demo._unhandled_input(key)
			var district = demo.town
			print(realm," ",district.root.name," ",district.houses," houses, ",district.doors.size()," open, build ",Time.get_ticks_msec()-start," ms")
			total += district.houses
			open += district.doors.size()
			check(district.site==i and district.houses>30,"wrong town")
			var home: Vector3 = district.root.position
			# Build the nine tiles that cover the whole town.
			while not demo.terrain.pending.is_empty() and demo.terrain._distance(demo.terrain.pending.front())<=2:
				demo.terrain.stream(player.position)
			await physics_frame
			await physics_frame
			for j in 610:
				player.step_motion(dt,Vector2.UP,true,false)
			var relative: Vector3 = district.root.transform.affine_inverse()*player.position
			check(relative.z < 23 and player.is_on_floor(),"main road blocked "+str(relative))
			for door in district.doors:
				player.reset_at(door*Vector3(0,0.22,4.6))
				player.basis = door.basis
				for j in 76:
					player.step_motion(dt,Vector2.UP,false,false)
				var loc: Vector3 = door.affine_inverse()*player.position
				check(loc.z < 0 and loc.z > -1.6 and player.is_on_floor(),"entrance "+str(door.origin)+" "+str(loc))
				demo.climate.tick(dt,player.position,demo.renderer)
				check(demo.climate.sheltered,"shelter")
				for j in 74:
					player.step_motion(dt,Vector2.DOWN,false,false)
				check((door.affine_inverse()*player.position).z>3,"exit")
			if i==3:
				for z in [-44,0,44]:
					player.reset_at(district.root.transform*Vector3(-29,0.23,z))
					player.basis = district.root.basis
					for j in 442:
						player.step_motion(dt,Vector2.RIGHT,true,false)
						if player.position.y < -0.1:
							check(false,"bridge submerged")
							break
					check((district.root.transform.affine_inverse()*player.position).x>26,"bridge blocked")
		demo._reset_player()
		check(demo.town==null and demo.climate.town_doors.is_empty(),"cleanup")
	print(total," houses, ",open," walk-in, failures ",failures)
	quit(1 if failures else 0)
