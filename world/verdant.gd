extends Node3D
## One tile owns its ground, collision and all seeded detail. The village and
## authored sites stay loaded independently of the terrain streaming window.
const ATLAS = preload("res://world/atlas.gd")
const SIZE := 80
const HALF := 40
const LIMIT := 12 # 25 tiles across
const RADIUS := 3
const STEP := 2
const ROW := 41
var tiles := {}
var pending: Array[Vector2i] = []
var center := Vector2i(9999,9999)
var materials: Dictionary
var shapes := {}
# A worker only computes private arrays. The game thread owns every node,
# physics object and GPU upload, including the synchronous arrival tile.
var _job := -1
var _working_id := Vector2i.ZERO
var _result := {}
var noise := FastNoiseLite.new()

func _init() -> void:
	noise.seed = 178200
	noise.frequency = 0.009
	noise.fractal_octaves = 3

func river(x: float) -> float:
	return -110.0 + smoothstep(8, 100, absf(x)) * (17*sin(x/60)+9*sin(x/31))

func road(z: float) -> float:
	return _route(z)*smoothstep(105,188,absf(absf(z)-480)) * smoothstep(29,96,absf(z-80))

func _route(z: float) -> float:
	var near := sin(z*0.11)*1.5
	var far := 45*sin(z/84.0) + 16*sin(z/36.0)
	far = lerpf(far,14.0,1.0-smoothstep(12,80,absf(z+204)))
	far = lerpf(far,-60.0,1.0-smoothstep(25,130,absf(z+720)))
	return lerpf(near,far,smoothstep(35,165,absf(z))) * smoothstep(14,90,absf(z+110))

func height_at(x: float,z: float) -> float:
	var y := ATLAS.grade(x,z,_natural_height(x,z))
	if x>400 and x<480 and z<-450:
		var d := ATLAS.basin().distance_to(Vector2(x,z))
		return lerpf(11.0-0.92*(1-smoothstep(12,16,d)),y,smoothstep(25,33,d))
	return y

func _natural_height(x: float, z: float) -> float:
	var d := absf(z-river(x))
	if d < 8:
		return -1.18 * (1.0-smoothstep(4,8,d))
	var edge := smoothstep(600,990,maxf(absf(x),absf(z)))
	var n := noise.get_noise_2d(x,z)
	var hills := 10 + 7*sin(x/55)*cos(z/71) + n*14
	var ridges := edge*(47+42*absf(n)+16*sin(x/34+z/56))
	var valley := smoothstep(16,120,absf(x-road(z)))
	return (hills*(0.44+0.56*valley)+ridges)*smoothstep(8,80,d)*smoothstep(32,105,Vector2(x,z).length())

func setup(mats: Dictionary) -> void:
	materials = mats
	var trunk := CylinderMesh.new()
	trunk.radial_segments = 6
	trunk.rings = 0
	trunk.top_radius = 0.32
	shapes.trunk = trunk
	var pine := _fir_mesh()
	shapes.pine = pine
	for key in ["oak","rock","bush"]:
		var ball := SphereMesh.new()
		ball.radial_segments = 7
		ball.rings = 3
		shapes[key] = ball
	var tuft := SurfaceTool.new()
	tuft.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 11:
		var side := Vector3.RIGHT.rotated(Vector3.UP, i*2.4)
		for v in [side*0.32,side*0.65,side*0.96+Vector3.UP*(0.62+0.12*(i%5))]:
			tuft.set_normal(Vector3.UP)
			tuft.add_vertex(v)
	shapes.grass = tuft.commit()
	shapes.reed = shapes.grass
	shapes.flower = shapes.rock
	shapes.pine_tip = pine
	shapes.crown = shapes.oak

func update_center(pos: Vector3) -> void:
	var next := Vector2i(floori((pos.x+HALF)/SIZE),floori((pos.z+HALF)/SIZE))
	if next == center:
		return
	center = next
	for id: Vector2i in tiles.keys():
		if _distance(id) > RADIUS:
			tiles[id].queue_free()
			tiles.erase(id)
	pending.clear()
	for ring in RADIUS+1:
		for x in range(-ring,ring+1):
			for z in range(-ring,ring+1):
				var id := center + Vector2i(x,z)
				if maxi(absi(id.x),absi(id.y)) > LIMIT or _distance(id) != ring or tiles.has(id):
					continue
				if ring == 0:
					build(id)
				else:
					pending.append(id)

func _distance(id: Vector2i) -> int:
	return maxi(absi(id.x-center.x),absi(id.y-center.y))

func stream(pos: Vector3) -> void:
	update_center(pos)
	if not pending.is_empty():
		build(pending.pop_front())

func stream_async(pos: Vector3) -> void:
	update_center(pos)
	if _job >= 0:
		if not WorkerThreadPool.is_task_completed(_job):
			return
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1
		if _distance(_working_id) <= RADIUS and not tiles.has(_working_id):
			pending.erase(_working_id)
			_install(_working_id,_result)
		_result = {}
	if not pending.is_empty():
		_working_id = pending.pop_front()
		_job = WorkerThreadPool.add_task(_prepare.bind(_working_id,_result),false,"NOCTERNA landscape")

func _exit_tree() -> void:
	if _job >= 0:
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1

func build(id: Vector2i) -> void:
	var result := {}
	_prepare(id,result)
	_install(id,result)

func _prepare(id: Vector2i,result: Dictionary) -> void:
	var start := id*SIZE - Vector2i(HALF,HALF)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# One extra sample on each side keeps normals continuous across seams.
	var heights := PackedFloat32Array()
	var samples := PackedFloat32Array()
	var stride := ROW+2
	for j in range(-1,ROW+1):
		for i in range(-1,ROW+1):
			heights.append(height_at(start.x+i*STEP,start.y+j*STEP))
	for j in ROW:
		var z := start.y+j*STEP
		var mid := road(z)
		for i in ROW:
			var x := start.x+i*STEP
			var p := (j+1)*stride+i+1
			st.set_normal(Vector3(heights[p-1]-heights[p+1],2*STEP,heights[p-stride]-heights[p+stride]).normalized())
			st.set_uv(Vector2(x,z)/120.0)
			var path_distance := absf(x-mid)
			if absf(x)<566 and z > 52 and z < 108:
				path_distance = minf(path_distance,absf(z-ATLAS.crossroad(x)))
			if absf(x)<=720 and absf(absf(z)-480)<60:
				path_distance = minf(path_distance,absf(z-ATLAS.pass_z(x)))
			st.set_uv2(Vector2(path_distance,heights[p]))
			samples.append(heights[p]/STEP)
			st.add_vertex(Vector3(x,heights[p],z))
			if i < ROW-1 and j < ROW-1:
				var k := j*ROW+i
				for index in [k,k+1,k+ROW+1,k,k+ROW+1,k+ROW]:
					st.add_index(index)
	result.mesh = st.commit_to_arrays()
	result.samples = samples
	result.hits = []
	result.batches = _scatter(id,start,result.hits)

func _install(id: Vector2i,result: Dictionary) -> void:
	var tile := Node3D.new()
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,result.mesh)
	var ground := MeshInstance3D.new()
	ground.mesh = surface
	ground.material_override = _ground_paint()
	tile.add_child(ground)
	var ground_body := StaticBody3D.new()
	var surface_hit := CollisionShape3D.new()
	var heightmap := HeightMapShape3D.new()
	heightmap.map_width = ROW
	heightmap.map_depth = ROW
	heightmap.map_data = result.samples
	surface_hit.shape = heightmap
	surface_hit.scale = Vector3.ONE*STEP
	surface_hit.position = Vector3(id.x*SIZE,0,id.y*SIZE)
	ground_body.add_child(surface_hit)
	ground.add_child(ground_body)
	var body := StaticBody3D.new()
	tile.add_child(body)
	for entry in result.hits:
		var hit := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = entry[1]
		shape.height = entry[2]
		hit.shape = shape
		body.add_child(hit)
		hit.position = entry[0]
	_populate(tile,result.batches)
	tiles[id] = tile
	add_child(tile)

func _ground_paint() -> Material:
	return materials.grass

func _scatter(id: Vector2i, start: Vector2i, hits: Array) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 178200 + id.x*10007 + id.y*7919
	var batches := {}
	for key in shapes:
		batches[key] = []
	var forest := Vector2(start+Vector2i(40,40)).distance_to(Vector2(0,-300)) < 175
	var trees := 110 if forest else 26
	for i in trees+1750:
		var x := start.x+rng.randf()*SIZE
		var z := start.y+rng.randf()*SIZE
		if ATLAS.clear_plot(x,z) or (x>400 and x<480 and z<-450 and ATLAS.basin().distance_to(Vector2(x,z))<26):
			continue
		var big := i < trees+40
		if absf(x-road(z)) < (4.0 if big else 2.1):
			continue
		if (absf(x)<14 and z > -15 and z < 11) or Vector2(x,z).distance_to(Vector2(-62,-68)) < 19:
			continue
		var bank := absf(z-river(x))
		if bank < 9.5 and absf(x)>3.5 and bank>6.5:
			var shore := Vector3(x,height_at(x,z)-0.08,z)
			if i%5 == 0:
				_put(batches.rock,shore,Vector3(1.7,0.92,1.3))
			else:
				_put(batches.reed,shore,Vector3(0.46,1.25,0.46))
			continue
		if bank < 8:
			continue
		if big and absf(x)<19 and absf(z)<33:
			continue
		if Vector2(x,z).distance_to(Vector2(24,-204)) < 8 or Vector2(x,z).distance_to(Vector2(-60,-720)) < 17:
			continue
		if Vector2(x,z).distance_to(Vector2(-26,-310)) < 10:
			continue
		var base := Vector3(x,height_at(x,z),z)
		var s := rng.randf_range(0.65,1.35)
		if i < trees:
			var h := s*(7.4+sin(x)*1.45)
			_put(batches.trunk,base+Vector3.UP*h*0.28,Vector3(0.65,h*0.75,0.65))
			hits.append([base+Vector3.UP*h*0.3,0.29,h*0.85])
			if rng.randf() < (0.78 if forest else 0.4):
				_put(batches.pine,base+Vector3.UP*h*0.6,Vector3(5.25*s,h*0.86,5.25*s))
				_put(batches.pine_tip,base+Vector3.UP*h*0.87,Vector3(3.25*s,h*0.64,3.25*s))
			else:
				_put(batches.oak,base+Vector3.UP*h*0.68,Vector3(4.7,3.3,4.6)*s)
				_put(batches.crown,base+Vector3(sin(x),h*0.86,cos(z)),Vector3(3.5,2.8,3.3)*s)
				_put(batches.oak,base+Vector3(-sin(x)*1.6,h*0.62,-cos(z)*1.6),Vector3(3.1,2.4,3.3)*s)
		elif big:
			_put(batches.rock if i%2 else batches.bush,base,Vector3(1.7,1.4,1.2)*s)
		else:
			_put(batches.grass,base-Vector3.UP*0.04,Vector3.ONE*s*0.54)
			if noise.get_noise_2d(x*6,z*6)>0.34 or i%29 == 0:
				_put(batches.flower,base+Vector3.UP*s*0.39,Vector3(0.16,0.12,0.16))
	return batches

func _populate(tile: Node3D,batches: Dictionary) -> void:
	for key in batches:
		var items: Array = batches[key]
		if items.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = shapes[key]
		mm.instance_count = items.size()
		for i in items.size():
			mm.set_instance_transform(i,items[i])
		var group := MultiMeshInstance3D.new()
		group.multimesh = mm
		group.material_override = materials["tuft" if key == "grass" else key]
		if key in ["grass","flower"]:
			group.visibility_range_end = 85
			group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tile.add_child(group)

func _put(batch: Array, point: Vector3, size: Vector3) -> void:
	batch.append(Transform3D(Basis(Vector3.UP,point.x*2.13+point.z).scaled_local(size),point))

# Two overlapping whorls with drooping tips break up the cone silhouette.
func _fir_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tier in 4:
		for i in 12:
			var tip := Vector3(0.04,0.13+0.125*tier,-0.03)
			for j in [i,i+1,-1]:
				var a := float(i if j == -1 else j)*TAU/12.0+tier*0.35
				st.set_normal(Vector3(cos(a),0.52,sin(a)).normalized())
				st.set_uv(Vector2(float(j if j>=0 else i)/12,0 if j<0 else 1))
				var radius := (0.5 if j%2 == 0 else 0.25)*(1.0-tier*0.21)
				var y: float = -0.50+0.205*tier+0.15*(j%2)+0.07*sin(3*a)
				st.add_vertex(tip if j<0 else Vector3(cos(a)*radius,y,sin(a)*radius))
	return st.commit()
