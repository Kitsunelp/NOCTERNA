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
	_street()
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
	_interior(w,h,inn)
	for side in [-1,1]:
		for z in [-2.5,0,2.5]:
			_part("wood",Vector3(side*end,h/2,z),Vector3(0.22,h,0.22))
		for y in [0.68,2.96,h]:
			_part("wood",Vector3(side*end,y,0),Vector3(0.18,0.17,5.24))
			if side == 1 and y < 1:
				continue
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

# Both shops are turned 90 degrees to the lane.
func _solid_part(key: String, at: Vector3, size: Vector3) -> void:
	_part(key,at,size)
	demo._solid(frame*at, Vector3(size.z,size.y,size.x))

func _interior(w: float, h: float, inn: bool) -> void:
	var half := w/2
	_solid_part("wall",Vector3(0,h/2,-2.4),Vector3(w,h,0.2))
	_solid_part("wall",Vector3(0,(h+2.45)/2,2.4),Vector3(2,h-2.45,0.2))
	_solid_part("wood",Vector3(0,3.05,0),Vector3(w,0.14,4.8))
	_part("wood" if inn else "stone",Vector3(0,0.005,0),Vector3(w,0.075,5))
	for side in [-1,1]:
		_solid_part("wall",Vector3(side*(half-0.1),h/2,0),Vector3(0.2,h,4.6))
		var wing := Vector3(side*(half+1)/2,h/2,2.4)
		_solid_part("wall",wing,Vector3(half-1,h,0.2))
		_part("stone",Vector3(wing.x,0.3,2.4),Vector3(half-1,0.6,0.25))
		_part("wood",Vector3(wing.x,2.85,0),Vector3(0.18,0.2,4.7))
		_part("wood",Vector3(side*0.98,1.23,2.4),Vector3(0.13,2.46,0.32))
		_lamp(Vector3(side*1.8,2.42,-2.12))
	var light := OmniLight3D.new()
	light.light_color = Color("ffbf78") if inn else Color("ff9250")
	light.light_energy = 1.3
	light.omni_range = 4.2
	light.distance_fade_enabled = true
	light.distance_fade_begin = 24
	demo.landscape.add_child(light)
	light.position = frame*Vector3(0,2.28,-0.6)
	_solid_part("wood",Vector3(0,0.53,-1.05),Vector3(3,1.06,0.64))
	_part("wood" if inn else "dark",Vector3(0,1.1,-1.05),Vector3(3.2,0.11,0.8))
	for row in 2:
		var y := 1.3+row*0.72
		_part("wood",Vector3(0,y,-2.1),Vector3(3.2,0.1,0.36))
		for i in 7:
			var item := Vector3((i-3)*0.42,y+0.2,-2.08)
			if inn:
				_part(["leafbox","brass","petal"][i%3],item,Vector3(0.18,0.31,0.17))
				_part("brass",item+Vector3.UP*0.2,Vector3(0.09,0.12,0.09))
			else:
				_part("dark",item,Vector3(0.31,0.21,0.2))
				_part("brass",item+Vector3.UP*0.14,Vector3(0.27,0.07,0.2))
	if inn:
		_part("roof",Vector3(0,0.052,0.78),Vector3(1.75,0.01,2.65))
		for side in [-1,1]:
			var table := Vector3(side*2.66,0,0.42)
			_solid_part("wood",table+Vector3.UP*0.46,Vector3(0.36,0.92,1.44))
			_part("wood",table+Vector3.UP*0.92,Vector3(0.96,0.1,1.58))
			for edge in [-1,1]:
				_solid_part("wood",table+Vector3(edge*0.76,0.24,0),Vector3(0.32,0.48,1.47))
				_part("brass",table+Vector3(0,1.07,edge*0.45),Vector3(0.16,0.2,0.16))
			_part("window",table+Vector3.UP*1.16,Vector3(0.09,0.36,0.09))
	else:
		_solid_part("stone",Vector3(-2,0.35,0.5),Vector3(0.72,0.7,0.65))
		_solid_part("dark",Vector3(-2,0.88,0.5),Vector3(1.17,0.36,0.48))
		_solid_part("wood",Vector3(2.36,0.48,0.24),Vector3(0.78,0.96,2.5))
		for i in 5:
			_part("brass",Vector3(2.36,1.04,i*0.46-0.68),Vector3(0.48,0.16,0.28))

func _street() -> void:
	for side in [-1,1]:
		var p := Vector3(side*4.1,0,-9.8)
		for i in range(-3,4):
			var stripe := "cloth" if i%2 == 0 else ("roof" if side<0 else "leafbox")
			_part(stripe,p+Vector3(i*0.43,2.38,0),Vector3(0.43,0.12,1.9))
			_part(stripe,p+Vector3(i*0.43,2.23,0.9),Vector3(0.43,0.27,0.1))
			_part("petal" if side<0 else "brass",p+Vector3(i*0.36,1.04,0.32),Vector3(0.31,0.22,0.42))
		for end in [-1,1]:
			_part("wood",p+Vector3(end*1.39,1.2,0),Vector3(0.12,2.4,0.12))
		_part("wood",p+Vector3(0,0.47,0.32),Vector3(2.94,0.94,0.82))
		demo._solid(p+Vector3(0,0.48,0.32),Vector3(2.94,0.96,0.82))
		var seat := Vector3(side*4.9,0,4.15)
		_part("wood",seat+Vector3.UP*0.48,Vector3(1.85,0.13,0.54))
		for end in [-1,1]:
			_part("wood",seat+Vector3(end*0.7,0.22,0),Vector3(0.13,0.44,0.5))
		demo._solid(seat+Vector3.UP*0.26,Vector3(1.85,0.52,0.54))
