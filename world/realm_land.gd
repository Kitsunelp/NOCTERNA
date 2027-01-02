extends "res://world/verdant.gd"
## Each region uses the same streaming grid, with its own height field and ecology.
var realm: int
var palette: Dictionary
var ground_material: Material

func configure(index: int, colors: Dictionary) -> void:
	realm = index
	palette = colors.duplicate()
	if realm==1:
		palette.canopy = WOOD.material("bare",Color.WHITE)
	elif realm==2:
		palette.canopy = WOOD.material("oak",Color("ffabca"))
	elif realm==4:
		palette.canopy = WOOD.material("fir",Color("d6ebef"))
	elif realm==5:
		shapes.crown = SphereMesh.new()
	noise.seed = 2410+index*913
	var road_paint := ShaderMaterial.new()
	road_paint.shader = preload("res://world/roads.gdshader")
	road_paint.set_shader_parameter("paint",palette.ground.albedo_texture)
	road_paint.set_shader_parameter("ground_tint",palette.ground.albedo_color)
	road_paint.set_shader_parameter("paving",palette.trim.albedo_color)
	road_paint.set_shader_parameter("pavers",materials.ashlar.get_shader_parameter("blocks"))
	ground_material = road_paint

func _route(z: float) -> float:
	var bypass := smoothstep(17,28,-z)*(1-smoothstep(38,70,-z))
	return lerpf(smoothstep(40,120,absf(z))*sin(z/(32.0+realm*9))*27,13.0,bypass)

func _natural_height(x: float,z: float) -> float:
	var r := Vector2(x,z).length()
	if r < 44:
		return 0
	var n := noise.get_noise_2d(x,z)
	var y := 0.0
	match realm:
		1: y = 13*n + 7*cos(x/19.0) + 0.018*r
		2: y = 18*n + 5*sin(z/26+x/34)
		3: y = -16*smoothstep(52,145,r)+8*n+5*sin(x/30)*cos(z/43)
		4: y = maxf(0,absf(x)-130)*0.055+13*(sqrt(n*n+0.027)-0.16)*smoothstep(80,180,r)
		5: y = 19*n+8*sin(r/23)+6*cos(x/18)
	return y*smoothstep(44,105,r)

func _scatter(id: Vector2i,start: Vector2i,hits: Array) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = noise.seed+id.x*991+id.y*4729
	var parts := {"trunk":[],"pine":[],"rock":[],"crown":[]}
	for i in [0,30,60,12,46,34][realm]:
		var x := start.x+rng.randf()*SIZE
		var z := start.y+rng.randf()*SIZE
		if ATLAS.clear_plot(x,z) or (absf(x)<30 and absf(z)<40) or absf(x-road(z))<3:
			continue
		var p := Vector3(x,height_at(x,z),z)
		var h := rng.randf_range(3.5,9)
		var width := 0.32
		match realm:
			1:
				_put(parts.trunk,p+Vector3.UP*h*0.44,Vector3(0.6,h*1.1,0.6))
				_put(parts.pine,p+Vector3.UP*h*0.69,Vector3(6.0,h,6.0))
			2:
				_put(parts.trunk,p+Vector3.UP*h*0.28,Vector3(0.65,h*0.85,0.65))
				for j in 3:
					_put(parts.crown,p+Vector3(cos(j*2.1),h*0.64+j*0.55,sin(j*2.1)),Vector3(4,2.5,3.7))
			3:
				var at := p+Vector3.UP*(h*3+4)
				_put(parts.rock,at,Vector3(h*1.9,h*0.86,h*1.9))
				_put(parts.trunk,at+Vector3.UP*h*0.8,Vector3(1.6,h,1.6))
				continue
			4:
				_put(parts.trunk,p+Vector3.UP*h*0.22,Vector3(0.58,h*0.72,0.58))
				_put(parts.pine,p+Vector3.UP*h*0.6,Vector3(4.6,h*1.12,4.6))
			5:
				width = 0.68
				_put(parts.trunk,p+Vector3.UP*h*0.34,Vector3(1.6,h,1.6))
				_put(parts.crown,p+Vector3.UP*h*0.9,Vector3(1.7,h*0.46,1.7))
		hits.append([p+Vector3.UP*h*0.36,width,h])
	return parts

func _populate(tile: Node3D,parts: Dictionary) -> void:
	for key in parts:
		var items: Array = parts[key]
		if items.is_empty():
			continue
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = shapes[key]
		batch.instance_count = items.size()
		for i in items.size():
			batch.set_instance_transform(i,items[i])
		var group := MultiMeshInstance3D.new()
		group.multimesh = batch
		group.material_override = materials.shale if key=="rock" else palette[{"trunk":"beam","rock":"wall","pine":"canopy","crown":"canopy"}[key]]
		tile.add_child(group)

func _ground_paint() -> Material:
	return ground_material
