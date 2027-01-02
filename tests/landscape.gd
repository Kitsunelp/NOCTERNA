extends SceneTree
const WOOD = preload("res://visuals/woodland.gd")
func _initialize():
	call_deferred("run")

func run():
	for kind in ["oak","fir","bare"]:
		var tex := WOOD._stamp(kind)
		assert(tex == WOOD._stamp(kind))
		var img := tex.get_image()
		var filled := 0
		for x in range(0,192,2):
			for y in range(0,256,2):
				if img.get_pixel(x,y).a>0.5:
					filled += 1
		assert(filled>320 and filled<8700)
	var rock := WOOD.crag().surface_get_arrays(0)
	for i in rock[0].size():
		assert(rock[0][i].is_finite() and rock[1][i].is_normalized())
	for mesh in [WOOD.bole(),WOOD.curtain(),WOOD.fern()]:
		var arrays = mesh.surface_get_arrays(0)
		var verts = arrays[Mesh.ARRAY_VERTEX]
		assert(verts.size()>0 and verts.size()%3==0)
		for i in range(0,verts.size(),3):
			var area: Vector3 = (verts[i+1]-verts[i]).cross(verts[i+2]-verts[i])
			assert(area.is_finite() and area.length_squared()>0.000000001)
	var demo = load("res://visuals/demo/lookdev.tscn").instantiate()
	root.add_child(demo)
	demo.set_process(false)
	demo.player.set_physics_process(false)
	for realm in 6:
		demo.select_realm(realm)
		var event := InputEventKey.new()
		event.pressed = true
		event.keycode = KEY_H
		demo._unhandled_input(event)
		assert(absf(demo.player.position.x-343)<0.1)
		assert(demo.landscape.has_node("PassEast") and demo.landscape.has_node("PassWest"))
		demo.climate.frozen = true
		demo.climate.mode = 1
		demo._process(1.0)
		assert(demo.realm_stone.get_shader_parameter("wet")>0.0)
		demo.climate.mode = 0
		demo._process(2.0)
		assert(is_zero_approx(demo.realm_stone.get_shader_parameter("wet")))
		for hour in [0,12]:
			demo.climate.hour = hour
			demo._process(0.01)
			if realm==0:
				assert(is_equal_approx(demo.river_surface.get_shader_parameter("night"),1.0 if hour==0 else 0.0))
		await physics_frame
		await physics_frame
		for i in 60:
			demo.player.step_motion(1.0/60,Vector2.ZERO,false,false)
		assert(demo.player.is_on_floor())
	print("Passed geometry, wet paving, cutouts, crags, day/night water and six grove arrivals")
	quit()
