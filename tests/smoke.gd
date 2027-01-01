extends SceneTree
## Headless integration test. Run after one Godot editor import.
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)

func _run() -> void:
	var scene := load("res://visuals/demo/lookdev.tscn") as PackedScene
	var demo := scene.instantiate()
	root.add_child(demo)
	await process_frame
	check(demo.renderer != null, "Renderer did not initialize")
	check(demo.camera.current, "Lookdev camera is not current")
	check(demo.renderer.registered_material_count() >= 9, "Not enough registered materials")
	check(demo.landscape.get_child_count() > 100, "Demo landscape did not populate")
	var expected := ["Verdant", "Umbral", "Somnari", "Celestial", "Silent", "Abyssal"]
	for i in expected.size():
		demo.select_realm(i)
		check(demo.renderer.active_look.title == expected[i], "Wrong realm: " + expected[i])
		check(demo.current_name.text == expected[i], "HUD failed to update: " + expected[i])
		var look: NocternaRealmLook = demo.renderer.active_look
		var world: WorldEnvironment = demo.renderer._world
		check(is_equal_approx(world.environment.fog_density, look.fog_density), "Fog not applied: " + expected[i])
		check(world.environment.fog_light_color.is_equal_approx(look.fog_color), "Fog color not applied")
	demo.renderer.set_retro_enabled(true)
	check(demo.renderer.retro_enabled, "Retro toggle did not enable")
	demo.renderer.set_retro_enabled(false)
	check(not demo.renderer.retro_enabled, "Retro toggle did not disable")
	demo.select_realm(0)
	await process_frame
	if failures.is_empty():
		print("NOCTERNA smoke test passed: all six realms, environment settings, UI, camera, material registration and retro toggle.")
		quit(0)
	else:
		print("NOCTERNA smoke test failed: ", failures)
		quit(1)
