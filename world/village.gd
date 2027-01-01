extends RefCounted

# Build in facade-local coordinates. +Z points out through the front door.
var demo
var mat: Dictionary
var frame := Transform3D.IDENTITY
var batches := {}

func build(scene, palette: Dictionary) -> void:
	demo = scene
	mat = palette
	for key in ["petal","leafbox","brass","ember"]:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color({"petal":"dc7182","leafbox":"497040","brass":"bf873e","ember":"ff672e"}[key])
		if key == "ember":
			paint.emission_enabled = true
			paint.emission = Color("ff5415")
		mat[key] = paint
	_house(Vector3(-9,0,-4),PI/2,true)
	_house(Vector3(10,0,-5),-PI/2,false)
	frame = Transform3D.IDENTITY
	_square()
	_keep()
	# Group repeated beams, tiles and trim into one draw batch per material.
	for key in batches:
		var parts: Array = batches[key]
		var mesh := MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.mesh = BoxMesh.new()
		mesh.instance_count = parts.size()
		for i in parts.size():
			mesh.set_instance_transform(i,parts[i])
		var group := MultiMeshInstance3D.new()
		group.multimesh = mesh
		group.material_override = mat[key]
		demo.landscape.add_child(group)

func _part(key: String, at: Vector3, size: Vector3, roll := 0.0) -> void:
	if not batches.has(key):
		batches[key] = []
	batches[key].append(frame*Transform3D(Basis(Vector3.BACK,roll).scaled_local(size),at))

func _lamp(at: Vector3) -> void:
	_part("window",at,Vector3(0.25,0.42,0.25))
	for side in [-1,1]:
		_part("brass",at+Vector3.UP*side*0.24,Vector3(0.35,0.07,0.35))
		_part("wood",at+Vector3(side*0.13,0,0.13),Vector3(0.035,0.44,0.035))

func _house(origin: Vector3, yaw: float, inn: bool) -> void:
	frame = Transform3D(Basis(Vector3.UP,yaw),origin)
	var h := 5.8 if inn else 3.7
	var w := 8.0 if inn else 6.0
	var end := w/2
	demo._solid(origin+Vector3.UP*h/2,Vector3(5,h,w))
	_part("stone",Vector3(0,0.33,0),Vector3(w+0.1,0.66,5.1))
	_part("wall",Vector3(0,h/2+0.3,0),Vector3(w,h-0.6,5))
	for side in [-1,1]:
		for z in [-2.5,0,2.5]:
			_part("wood",Vector3(side*end,h/2,z),Vector3(0.22,h,0.22))
		for y in [0.68,2.96,h]:
			_part("wood",Vector3(side*end,y,0),Vector3(0.18,0.17,5.24))
			_part("wood",Vector3(0,y,side*2.5),Vector3(w,0.17,0.2))
		_part("wood",Vector3(side*1.02,h/2,2.54),Vector3(0.16,h,0.18))
		_part("wood",Vector3(side*(end-0.57),h-0.82,2.57),Vector3(0.14,1.95,0.16),side*0.63)
		for y in ([1.78,4.42] if inn else [1.78]):
			var win := Vector3(side*(end-1.47),y,2.58)
			_part("dark",win,Vector3(1.24,1.51,0.12))
			_part("window",win+Vector3.BACK*0.08,Vector3(1,1.26,0.08))
			_part("wood",win+Vector3.BACK*0.14,Vector3(0.09,1.3,0.08))
			_part("wood",win+Vector3.BACK*0.14,Vector3(1.1,0.09,0.08))
		_lamp(Vector3(side*1.04,2.27,2.82))
	var gable := PrismMesh.new()
	gable.size = Vector3(w,end,5)
	var face = demo._mesh(gable,origin+Vector3.UP*(h+end/2),mat.wall)
	face.rotation.y = yaw
	for side in [-1,1]:
		_part("roof",Vector3(side*end/2,h+end/2,0),Vector3(end*1.414+1.2,0.22,6.2),-side*PI/4)
		_part("wood",Vector3(side*end/2,h+end/2,3.11),Vector3(end*1.414+1.25,0.24,0.15),-side*PI/4)
	_part("wood",Vector3(0,h+end/2,2.55),Vector3(0.19,end,0.17))
	_part("wood",Vector3(0,1.21,2.56),Vector3(1.63,2.42,0.17))
	_part("brass",Vector3(0.55,1.2,2.7),Vector3.ONE*0.14)
	var signboard := Vector3(0,2.79,2.73)
	_part("dark",signboard,Vector3(2.65,0.55,0.17))
	var label := Label3D.new()
	label.text = "TWIN MOONS INN" if inn else "ASH & IRON"
	label.font_size = 48
	label.pixel_size = 0.005
	label.modulate = Color("ffda8c")
	label.visibility_range_end = 42
	demo.landscape.add_child(label)
	label.transform = frame*Transform3D(Basis.IDENTITY,signboard+Vector3.BACK*0.1)
	if inn:
		_part("wood",Vector3(0,3.23,3),Vector3(6.8,0.17,1.4))
		_part("wood",Vector3(0,4.12,3.6),Vector3(6.8,0.12,0.12))
		for i in range(-8,9):
			_part("wood",Vector3(i*0.41,3.68,3.6),Vector3(0.08,0.9,0.08))
			var plant := Vector3(i*0.37,3.65,3.83)
			_part("leafbox",plant,Vector3(0.41,0.22,0.32))
			_part("petal",plant+Vector3(0,0.14+0.08*sin(i),0.1),Vector3.ONE*0.19)
		_part("wood",Vector3(0,3.46,3.8),Vector3(6.55,0.23,0.42))
	else:
		var hearth := Vector3(2,0,3.25)
		_part("stone",hearth+Vector3.UP*0.46,Vector3(1.8,0.92,1.36))
		_part("ember",hearth+Vector3.UP*0.96,Vector3(1.42,0.11,1.05))
		_part("stone",hearth+Vector3(0,3.86,-0.57),Vector3(1.23,5.9,0.69))
		demo._solid(frame*hearth+Vector3.UP*0.5,Vector3(1.36,1,1.8))

func _square() -> void:
	_part("stone",Vector3(0,-0.06,-4),Vector3(16,0.18,9))
	var p := Vector3(3.7,0,-5)
	demo._cylinder(p+Vector3.UP*0.27,1.76,1.76,0.54,12,mat.stone).create_convex_collision()
	demo._cylinder(p+Vector3.UP*0.55,1.55,1.55,0.04,12,mat.portal)
	demo._cylinder(p+Vector3.UP*1.12,0.37,0.19,1.2,8,mat.stone)
	demo._cylinder(p+Vector3.UP*1.69,0.25,0.82,0.37,12,mat.stone)
	demo._cylinder(p+Vector3.UP*2.24,0.2,0,0.8,6,mat.portal)
	demo._solid(p+Vector3.UP*1.3,Vector3(0.7,2.6,0.7))
	for i in 6:
		var offset := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/6)*0.77
		demo._cylinder(p+offset+Vector3.UP*1.2,0.045,0.025,1.32,5,mat.portal)
	for x in [-2.7,2.7]:
		for z in [17,2,-11]:
			var post := Vector3(x,0,z)
			_part("wood",post+Vector3.UP*1.48,Vector3(0.14,2.96,0.14))
			_part("wood",post+Vector3.UP*2.89,Vector3(0.17,0.15,1.15))
			_lamp(post+Vector3(0,2.54,0.43))
			demo._solid(post+Vector3.UP*1.5,Vector3(0.15,3,0.15))

func _keep() -> void:
	var p := Vector3(-62,demo.ground_height(-62,-68),-68)
	_part("stone",p+Vector3.UP*4,Vector3(24,18,18))
	demo._solid(p+Vector3.UP*4,Vector3(24,18,18))
	for x in [-11,0,11]:
		var tower := p+Vector3(x,0,0 if x==0 else 8)
		var h := 26.0 if x==0 else 17.0
		demo._cylinder(tower+Vector3.UP*(h/2-3),4,3.5,h+6,8,mat.stone).create_convex_collision()
		demo._cylinder(tower+Vector3.UP*(h+4),4.5,0,8,8,mat.roof)
		for i in 8:
			var a := i*TAU/8
			_part("window",tower+Vector3(3.55*cos(a),h-2,3.55*sin(a)),Vector3(0.55,1.6,0.55))
