extends SceneTree
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var demo = load("res://visuals/demo/lookdev.tscn").instantiate()
	root.add_child(demo)
	demo.set_process(false)
	var w = demo.terrain
	var values := []
	while w.tiles.size()<49:
		var count: int = w.tiles.size()
		var t := Time.get_ticks_usec()
		w.stream_async(demo.player.position)
		if count<w.tiles.size():
			values.append((Time.get_ticks_usec()-t)*0.001)
		await process_frame
	values.sort()
	print("Verdant main-thread tile installation, median ",values[24]," ms, max ",values[-1]," ms")
	for realm in 6:
		demo.select_realm(realm)
		demo.visit(0)
		demo.terrain.stream_async(demo.player.position)
		demo.visit(1)
		demo.terrain.stream_async(demo.player.position)
		await process_frame
		assert(demo.terrain.tiles.has(demo.terrain.center))
	demo.select_realm(0)
	print("Streaming passed")
	quit()
