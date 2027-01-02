extends SceneTree
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var demo = load("res://visuals/demo/lookdev.tscn").instantiate()
	root.add_child(demo)
	demo.set_process(false)
	demo.player.set_physics_process(false)
	for realm in 6:
		demo.select_realm(realm)
		var w = demo.terrain
		var lines := []
		for z in range(-385,406):
			lines.append(Vector2(w.road(z),z))
		for x in range(-405,406):
			lines.append(Vector2(x,demo.MAP.crossroad(x)))
		for side in [-1,1]:
			for a in range(4,637):
				lines.append(Vector2(side*a,demo.MAP.pass_z(side*a)))
		for p in lines:
			var tile := Vector2i(floori((p.x+40)/80),floori((p.y+40)/80))
			if not w.tiles.has(tile):
				w.build(tile)
		await physics_frame
		await physics_frame
		var space = demo.get_world_3d().direct_space_state
		var clearance := PhysicsShapeQueryParameters3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.34
		cap.height = 1.45
		clearance.shape = cap
		clearance.exclude = [demo.player.get_rid()]
		for p in lines:
			var y: float = w.height_at(p.x,p.y)
			if realm==0 and absf(p.y+110)<10:
				y=0
			var feet := Vector3(p.x,y,p.y)
			var query := PhysicsRayQueryParameters3D.create(feet+Vector3.UP*1.77,feet-Vector3.UP*2)
			query.exclude = [demo.player.get_rid()]
			var hit = space.intersect_ray(query)
			clearance.transform = Transform3D(Basis.IDENTITY,feet+Vector3.UP*1.13)
			if not space.intersect_shape(clearance,1).is_empty() or hit.is_empty() or absf(hit.position.y-y)>0.31:
				if failures<50:
					print("route obstruction ",realm," ",p," expected ",y," got ",hit.get("position"))
				failures+=1
		print("realm ",realm," sampled ",lines.size()," points")
	print("Route failures ",failures)
	quit(1 if failures else 0)
