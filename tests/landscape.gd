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
		demo.climate.frozen = true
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
	print("Passed cutouts, crags, day/night water and six grove arrivals")
	quit()
