extends RefCounted

const NAMES := ["Verdant","Belfry Row","Lantern Reach","The Sun Court","Frosthaven","The Hollow Choir"]
# Ground, masonry, beams, roof, trim, light, foliage
const COLORS := [[],
	["544c61","867991","342e41","35334e","b79d79","ff914e","27253a"],
	["64527c","f5cfa9","96394a","39406b","efa951","ffad77","ed87c2"],
	["c4bca6","fff6da","d3bd92","326797","e8b54c","fff4aa","edf5ff"],
	["c4d6e5","826658","443745","e1edf9","7d9dac","ffc682","e9f3ff"],
	["304d54","425967","202939","734467","9fceb8","49ffdb","41c9b5"]]
var demo
var realm: int
var paint := {}
var frame := Transform3D.IDENTITY
var pieces := {}

func build(scene,index: int) -> void:
	demo = scene
	realm = index
	var keys := ["ground","wall","beam","roof","trim","lamp","canopy"]
	for i in keys.size():
		var m := StandardMaterial3D.new()
		var c := Color(COLORS[index][i])
		m.albedo_color = c
		m.roughness = 0.93
		if i == 5:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = 1.25
		else:
			m.albedo_texture = demo._texture(Color("b6b0b1"),Color.WHITE,"grass" if i==0 else "plaster")
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			if i==0:
				m.uv1_scale = Vector3(30,30,1)
		paint[keys[i]] = m
	demo.terrain.configure(index,paint)
	var plots := [
		[],
		[Vector2(-7,13),Vector2(7,10),Vector2(-7,2),Vector2(7,-1),Vector2(-7,-9),Vector2(7,-12)],
		[Vector2(-9,11),Vector2(12,6),Vector2(-15,-3),Vector2(8,-11),Vector2(-10,-17)],
		[Vector2(-12,12),Vector2(12,12),Vector2(-16,-3),Vector2(16,-3),Vector2(-12,-17),Vector2(17,-17)],
		[Vector2(-8,10),Vector2(10,4),Vector2(-14,-6),Vector2(16,-12),Vector2(-6,-19)],
		[Vector2(-13,10),Vector2(14,9),Vector2(-16,0),Vector2(14,-5),Vector2(-13,-12),Vector2(19,-18)]
	]
	for i in plots[index].size():
		var plot: Vector2 = plots[index][i]
		frame = Transform3D(Basis(Vector3.UP,-signf(plot.x)*PI/2),Vector3(plot.x,0,plot.y))
		_home(i)
	frame = Transform3D.IDENTITY
	_landmark()
	_flush()

func _add(kind: String,key: String,p: Vector3,size: Vector3,rot := Vector3.ZERO) -> void:
	var tag := kind+"/"+key
	if not pieces.has(tag):
		pieces[tag] = []
	pieces[tag].append(frame*Transform3D(Basis.from_euler(rot).scaled_local(size),p))

func _box(key: String,p: Vector3,size: Vector3,roll := 0.0) -> void:
	_add("box",key,p,size,Vector3(0,0,roll))

func _flush(target: Node3D = null) -> void:
	if target == null:
		target = demo.landscape
	var cone := CylinderMesh.new()
	cone.top_radius = 0
	cone.height = 1.0
	cone.radial_segments = 8
	cone.rings = 0
	var pillar := CylinderMesh.new()
	pillar.radial_segments = 10
	pillar.height = 1.0
	pillar.rings = 0
	var orb := SphereMesh.new()
	orb.radial_segments = 12
	orb.rings = 6
	var models := {"box":BoxMesh.new(),"cone":cone,"orb":orb,"column":pillar,"gable":PrismMesh.new()}
	var wood = preload("res://visuals/woodland.gd")
	models["crag"] = wood.crag()
	models["bole"] = wood.bole()
	models["curtain"] = wood.curtain()
	models["fern"] = wood.fern()
	models["spray"] = wood.cards()
	for tag: String in pieces:
		var ids := tag.split("/")
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = models[ids[0]]
		batch.instance_count = pieces[tag].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,pieces[tag][i])
		var group := MultiMeshInstance3D.new()
		group.multimesh = batch
		group.material_override = paint[ids[1]]
		target.add_child(group)

func _wall(at: Vector3,size: Vector3) -> void:
	_box("wall",at,size)
	demo._solid(frame*at,Vector3(size.z,size.y,size.x))

func _home(i: int) -> void:
	var h: float = [0,6.6,3.5,4.6,3.4,4.2][realm]+0.36*(i%3)
	var marker := Marker3D.new()
	marker.name = "Home%d" % i
	demo.landscape.add_child(marker)
	marker.transform = frame
	# A continuous opening leads into a ground-floor room in every dwelling.
	_wall(Vector3(0,h/2,-2.9),Vector3(7,h,0.2))
	_wall(Vector3(0,(h+2.55)/2,2.9),Vector3(2,h-2.55,0.2))
	_box("beam",Vector3(0,h,0),Vector3(7.2,0.22,6.2))
	_box("beam",Vector3(0,0,0),Vector3(7,0.08,6))
	_box("trim",Vector3(0,0.05,0),Vector3(1.7,0.015,4.2))
	_box("beam",Vector3(0,1.5,-2.74),Vector3(2,2.1,0.1))
	_add("orb","lamp",Vector3(0,1.65,-2.63),Vector3(1.25,1.25,0.18))
	for side in [-1,1]:
		_wall(Vector3(side*3.4,h/2,0),Vector3(0.2,h,5.8))
		_wall(Vector3(side*2.25,h/2,2.9),Vector3(2.5,h,0.2))
		for x in [1.03,3.45]:
			_box("beam",Vector3(side*x,h/2,3.04),Vector3(0.18,h,0.2))
		var win := Vector3(side*2.18,1.58,3.04)
		_box("beam",win,Vector3(1.48,1.73,0.13))
		_box("lamp",win+Vector3.BACK*0.08,Vector3(1.21,1.45,0.06))
		_box("beam",win+Vector3.BACK*0.14,Vector3(0.08,1.5,0.08))
		_box("beam",win+Vector3.BACK*0.14,Vector3(1.25,0.08,0.08))
	_room(i)
	match realm:
		1: _gothic(h)
		2: _lantern(h)
		3: _marble(h)
		4: _longhouse(h)
		5: _shell(h)

func _gothic(h: float) -> void:
	_add("gable","roof",Vector3(0,h+2.6,0),Vector3(7.8,5.3,6.8))
	for side in [-1,1]:
		var x: float = side*3.46
		_box("beam",Vector3(x,h/2,3.35),Vector3(0.57,h,0.8))
		_add("cone","roof",Vector3(x,h+1.42,3.35),Vector3(1.16,2.94,1.16))
		_box("trim",Vector3(side*0.52,3.22,3.17),Vector3(0.17,1.78,0.23),side*0.66)
	for x in [-2,0,2]:
		_box("beam",Vector3(x,5,3.07),Vector3(1.12,2.5,0.22))
		_box("lamp",Vector3(x,5,3.2),Vector3(0.78,2.2,0.08))
		_add("gable","lamp",Vector3(x,6.43,3.2),Vector3(0.78,0.72,0.08))
		_box("beam",Vector3(x,5.2,3.27),Vector3(0.1,2.7,0.1))
	_add("orb","trim",Vector3(0,h+1.45,3.43),Vector3(1.7,1.7,0.12))
	_add("orb","lamp",Vector3(0,h+1.45,3.5),Vector3(1.35,1.35,0.12))

func _eaves(y: float,s: float) -> void:
	for i in range(-5,6):
		var x := i*0.88*s
		var lift := pow(absf(i)/5,3)*0.83*s
		for side in [-1,1]:
			_add("box","roof",Vector3(x,y+lift,side*1.95*s),Vector3(0.98,0.28,4.52)*s,Vector3(side*0.42,0,i*absf(i)*0.018))
		_box("trim",Vector3(x,y+lift-0.89*s,4*s),Vector3(1,0.12,0.2)*s,i*absf(i)*0.018)
	_box("beam",Vector3(0,y+0.91*s,0),Vector3(10.3,0.26,0.38)*s)

func _lantern(h: float) -> void:
	_eaves(h+0.69,1)
	_add("gable","wall",Vector3(0,h+0.74,0),Vector3(7,1.6,6),Vector3(0,PI/2,0))
	for side in [-1,1]:
		for i in 5:
			_box("beam",Vector3(side*(1.7+i*0.24),1.6,3.21),Vector3(0.04,1.6,0.05))
		_add("orb","lamp",Vector3(side*3.25,2.54,3.72),Vector3(0.57,0.92,0.57))
		_box("beam",Vector3(side*3.25,3.22,3.72),Vector3(0.06,0.57,0.06))
	_box("beam",Vector3(0,2.71,3.1),Vector3(7.7,0.22,0.3))

func _marble(h: float) -> void:
	_add("orb","roof",Vector3(0,h,0),Vector3(6,5.6,6))
	_add("cone","trim",Vector3(0,h+3,0),Vector3(0.7,1.4,0.7))
	_add("gable","wall",Vector3(0,h+0.74,3.6),Vector3(8.3,1.5,2.4))
	_box("trim",Vector3(0,h,3.6),Vector3(8.5,0.21,2.6))
	for x in [-3.45,-1.41,1.41,3.45]:
		_column(Vector3(x,0,4.26),h)

func _column(p: Vector3,h: float) -> void:
	_add("column","wall",p+Vector3.UP*h/2,Vector3(0.58,h,0.58))
	demo._solid(frame*(p+Vector3.UP*h/2),Vector3(0.58,h,0.58))
	for y in [0.19,h-0.19]:
		_box("trim",p+Vector3.UP*y,Vector3(0.83,0.36,0.83))

func _longhouse(h: float) -> void:
	_add("gable","wall",Vector3(0,h+1.9,0),Vector3(7,3.9,6))
	for side in [-1,1]:
		_box("roof",Vector3(side*1.93,h+1.78,0),Vector3(6.28,0.33,7.8),-side*0.84)
		_box("beam",Vector3(side*1.49,h+2.25,3.94),Vector3(7.5,0.22,0.22),-side*0.84)
		for i in 9:
			_box("beam",Vector3(side*3.49,0.23+i*0.37,0),Vector3(0.22,0.11,6.44))
	_box("wall",Vector3(1.55,h+2.65,-1),Vector3(0.73,3.5,0.82))
	_box("roof",Vector3(1.55,h+4.48,-1),Vector3(0.89,0.24,0.96))

func _shell(h: float) -> void:
	_add("orb","roof",Vector3(0,h-0.2,0),Vector3(8.4,5.3,7.3))
	for i in range(-3,4):
		var x := i*1.16
		var y := h+1.5-absf(i)*0.44
		_add("cone","beam",Vector3(x,y,i*0.28),Vector3(1.41,4+absf(i),1.5))
	for side in [-1,1]:
		for j in 5:
			_add("column","trim",Vector3(side*(3.6-0.38*j),h+0.3*j-1.4,3.4),Vector3(0.25,4.8,0.28),Vector3(0,0,side*0.19*(j+1)))
		_add("orb","lamp",Vector3(side*1.34,2.85,3.6),Vector3(0.43,0.86,0.43))

func _landmark() -> void:
	var p := Vector3(0,0,-31)
	for i in range(-14,16):
		var gap := 0.11 if realm == 4 else 0.04
		_box("beam" if realm == 2 else "wall",Vector3(0,0,i*2),Vector3(4,0.052,2-gap))
		for side in [-1,1]:
			_box("trim",Vector3(side*2.08,0.04,i*2),Vector3(0.1,0.06,1.97))
	match realm:
		1:
			for side in [-1,1]:
				var foot := p+Vector3(side*5,0,0)
				_box("wall",foot+Vector3.UP*10,Vector3(5,20,6))
				demo._solid(foot+Vector3.UP*10,Vector3(5,20,6))
				_add("cone","roof",foot+Vector3.UP*26,Vector3(7,13,7))
				for y in [6,12,17]:
					_add("orb","lamp",foot+Vector3(0,y,3.1),Vector3(1.65,3,0.3))
				_box("trim",p+Vector3(side*1.27,7,2.9),Vector3(0.53,5,0.51),side*0.6)
			_box("wall",p+Vector3.UP*12,Vector3(6,7,6))
			_add("orb","lamp",p+Vector3(0,12,3.12),Vector3(4,4,0.31))
			for i in 6:
				_box("beam",p+Vector3(0,12,3.31),Vector3(0.09,4,0.1),i*PI/6)
		2:
			_box("beam",p+Vector3.UP*8,Vector3(5,16,5))
			demo._solid(p+Vector3.UP*8,Vector3(5,16,5))
			frame.origin = p
			for i in 4:
				_box("lamp",Vector3(0,2.1+i*4,2.51),Vector3(3,1.36,0.1))
				_eaves(4+i*4,1.43-i*0.16)
			frame.origin = Vector3.ZERO
			for z in [17,-2,-20]:
				for side in [-1,1]:
					var post := Vector3(side*3.2,3,z)
					_add("column","beam",post,Vector3(0.5,6,0.5))
					demo._solid(post,Vector3(0.5,6,0.5))
				_box("beam",Vector3(0,4.5,z),Vector3(8.5,0.32,0.42))
				_box("roof",Vector3(0,5.9,z),Vector3(9.5,0.46,0.69))
		3:
			for i in 12:
				_column(p+Vector3.RIGHT.rotated(Vector3.UP,(i+0.5)*TAU/12)*8,11)
			_add("column","trim",p+Vector3.UP*11,Vector3(18,1,18))
			_add("orb","roof",p+Vector3.UP*11,Vector3(16,13,16))
			_add("cone","trim",p+Vector3.UP*19,Vector3(1.3,5,1.3))
			for i in 9:
				var isle := Vector3(cos(i*2.4)*56,17+i*2,sin(i*2.4)*56)
				_add("cone","beam",isle,Vector3(17,13,17),Vector3(PI,0,0))
				_add("column","wall",isle+Vector3.UP*7,Vector3(18,1,18))
				_add("orb","roof",isle+Vector3.UP*8,Vector3(10,9,10))
		4:
			_box("wall",p+Vector3.UP*5,Vector3(10,10,9))
			demo._solid(p+Vector3.UP*5,Vector3(10,10,9))
			for i in 3:
				_add("cone","roof",p+Vector3.UP*(11+i*3),Vector3(16-i*4,7,16-i*4))
			for x in [-3,0,3]:
				_box("lamp",p+Vector3(x,6,4.55),Vector3(0.8,4,0.2))
			for i in 28:
				var ice := Vector3(cos(i*2.4)*44,0,sin(i*2.4)*44)
				if absf(ice.x)<18:
					continue
				_add("cone","roof",ice,Vector3(9,18+i%9,8),Vector3(0,0,sin(i)*0.38))
		5:
			for i in 24:
				var a := TAU*i/24
				_box("trim",p+Vector3(cos(a)*8,10+sin(a)*8,0),Vector3(1.6,1.84,2),a)
			_add("orb","lamp",p+Vector3.UP*10,Vector3(6,6,6))
			_add("orb","beam",p+Vector3(0,10,2.82),Vector3(0.8,4,0.7))
			for side in [-1,1]:
				for i in 6:
					var rib := Vector3(side*5,3.5,20-i*7)
					_add("cone","trim",rib,Vector3(1.35,12,1.45),Vector3(0,0,side*0.4))
					demo._solid(rib+Vector3(side,-1,0),Vector3(1.1,5,1.1))

func _room(i: int) -> void:
	var side := 1.0 if i%2 else -1.0
	var p := Vector3(2.21*side,0,-0.62)
	var height: float = [0,1.15,0.48,0.86,0.63,0.98][realm]
	demo._solid(frame*(p+Vector3.UP*height/2),Vector3(2.4,height,1.14))
	_box("beam",p+Vector3.UP*height/2,Vector3(1.12,height,2.4))
	_box("trim",p+Vector3.UP*height,Vector3(1.2,0.09,2.5))
	var top := p+Vector3.UP*(height+0.05)
	match realm:
		1:
			for j in 6:
				var c := top+Vector3(0,0.18,-1+j*0.34)
				_box("trim",c,Vector3(0.24,0.36,0.22))
				_add("orb","lamp",c+Vector3.UP*0.27,Vector3(0.1,0.2,0.1))
			for j in 3:
				_box("beam",Vector3(-side*3.06,0.9+j*0.58,0),Vector3(0.46,0.1,4))
				for k in 14:
					_box("roof" if k%2 else "trim",Vector3(-side*3.05,1.15+j*0.58,k*0.27-1.82),Vector3(0.35,0.42,0.22))
		2:
			for z in [-0.72,0.72]:
				_add("column","wall",top+Vector3(0,0.1,z),Vector3(0.37,0.2,0.37))
				_box("roof",p+Vector3(-side*1.12,0.11,z),Vector3(0.76,0.15,0.68))
			_add("orb","lamp",Vector3(-2.3,2.55,0),Vector3(0.84,1.05,0.84))
		3:
			for z in [-0.76,0.76]:
				_add("orb","roof",top+Vector3(0,0.38,z),Vector3(0.56,0.85,0.56))
				_add("column","trim",top+Vector3(0,0.84,z),Vector3(0.29,0.23,0.29))
			for j in 6:
				_box("roof",Vector3(0,0.064,j*0.7-1.75),Vector3(0.41,0.02,0.41),0)
		4:
			_box("roof",top,Vector3(1.12,0.13,2.27))
			_box("wall",top+Vector3(0,0.1,-0.83),Vector3(0.9,0.18,0.46))
			_box("beam",Vector3(-side*2.7,1.47,-1.65),Vector3(1.12,3,1))
			_box("lamp",Vector3(-side*2.7,0.55,-1.12),Vector3(0.78,0.7,0.08))
			demo._solid(frame*Vector3(-side*2.7,1.47,-1.65),Vector3(1,3,1.12))
		5:
			for j in 5:
				var bud := top+Vector3(0,0.12+j*0.09,j*0.44-0.9)
				_add("orb","lamp",bud,Vector3(0.34,0.52+j*0.15,0.34))
			for j in 8:
				var a := TAU*j/8
				_box("trim",Vector3(cos(a),1.62+sin(a),-2.46),Vector3(0.2,0.66,0.2),a)
