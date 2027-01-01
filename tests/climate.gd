extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var demo = load("res://visuals/demo/lookdev.tscn").instantiate()
	root.add_child(demo)
	demo.set_process(false)
	var c = demo.climate
	var r = demo.renderer
	var field := Vector3(0,0,28)
	c.hour = 23.99
	c.tick(1,field,r)
	assert(c.hour < 0.1 and c.flies.visible and r._sun.light_energy == 0)
	c.hour = 12
	c.frozen = true
	c.tick(2,field,r)
	assert(c.hour == 12 and c.leaves.visible and r._sun.light_energy > 0)
	c.change_weather()
	c.tick(3,field,r)
	assert(c.rain.visible and c.shower.playing)
	c.tick(0.1,Vector3(-9,0,-4),r)
	assert(not c.rain.visible)
	c.tick(0.1,Vector3(10,0,-5),r)
	assert(not c.rain.visible)
	c.change_weather()
	c.tick(2.95,field,r)
	c.tick(0.1,field,r)
	assert(c.lightning > 0)
	c.tick(1.5,field,r)
	assert(c.thunder.playing)
	c.change_weather()
	c.tick(4,field,r)
	assert(not c.rain.visible and not c.shower.playing)
	demo.queue_free()
	await create_timer(0.3).timeout
	print("Climate passed")
	quit()
