extends "res://world/settlements.gd"
## All transforms are town-local so the same plan can face its approach road.
const MAP = preload("res://world/atlas.gd")
var root := Node3D.new()
var body := StaticBody3D.new()
var rng := RandomNumberGenerator.new()
var houses := 0
var doors: Array[Transform3D] = []
var site: int
var street_lamps := 0

func construct(scene, index: int) -> void:
	site = index
	realm = scene.realm_index
	rng.seed = 6731+index*401+realm*71
	root.name = MAP.TITLES[realm][index] if index<6 else "Crossroads"
	scene.landscape.add_child(root)
	root.position = MAP.position_of(index) if index<6 else Vector3(0,0,80)
	root.rotation.y = MAP.YAW[index] if index<6 else 0.0
	root.add_child(body)
	if realm == 0:
		var m: Dictionary = scene._materials
		paint = {"wall":m.wall,"beam":m.wood,"roof":m.roof,"trim":m.stone,"lamp":m.window,"canopy":m.leaf,"ground":m.grass}
	else:
		paint = scene.terrain.palette.duplicate()
	for entry in [["ochre","c59147"],["cloth","d4c49e"],["berry","a74352"],["teal","347277"],["slate","5b5966"],["grain","d9ad55"],["water","388899"]]:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(entry[1])
		if entry[0]=="water":
			m.roughness = 0.15
			m.emission_enabled = true
			m.emission = Color("14404d")
		paint[entry[0]] = m
	paint["masonry"] = scene.realm_stone
	match index:
		0: _capital()
		1: _market()
		2: _farms()
		3: _canals()
		4: _observatory()
		5: _theatre()
		6: _crossing()
	frame = Transform3D.IDENTITY
	if index<6:
		_sign(Vector3(-5,2,MAP.GATE[index]-6),MAP.TITLES[realm][index])
	_flush(root)
	pieces.clear()
	root.set_meta("houses",houses)
	root.set_meta("doors",doors)

func _hit(at: Vector3,size: Vector3,angle := 0.0) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var hit := CollisionShape3D.new()
	hit.shape = shape
	body.add_child(hit)
	hit.transform = frame*Transform3D(Basis(Vector3.UP,angle),at)

func _block(key: String,p: Vector3,s: Vector3) -> void:
	_box(key,p,s)
	_hit(p,s)

func _sign(p: Vector3,title: String) -> void:
	_box("beam",p,Vector3(4.2,0.95,0.19))
	for x in [-1.85,1.85]:
		_box("trim",p+Vector3(x,-0.9,0),Vector3(0.14,2.65,0.15))
	var label := Label3D.new()
	label.text = title
	label.font_size = 46
	label.pixel_size = minf(0.009,0.135/title.length())
	label.outline_size = 7
	label.modulate = Color("ffdc9d")
	label.double_sided = true
	label.visibility_range_end = 48
	root.add_child(label)
	label.transform = frame*Transform3D(Basis.IDENTITY,p+Vector3.BACK*0.115)

func _pave(x: float,z: float,w: float,d: float,y := 0.022) -> void:
	_box("masonry",Vector3(x,y-0.04,z),Vector3(w,0.08,d))

func _lamp(p: Vector3) -> void:
	street_lamps += 1
	_hit(p+Vector3.UP*1.4,Vector3(0.18,2.8,0.18))
	_box("beam",p+Vector3.UP*1.4,Vector3(0.14,2.8,0.14))
	_box("trim",p+Vector3.UP*0.34,Vector3(0.37,0.68,0.37))
	_add("orb","lamp",p+Vector3.UP*2.95,Vector3(0.52,0.74,0.52))
	_add("cone","roof",p+Vector3.UP*3.42,Vector3(0.88,0.44,0.88))
	if street_lamps%4 == 1 or (site==6 and root.name.begins_with("Pass")):
		var light := OmniLight3D.new()
		light.light_color = Color("c1ffdf") if realm==1 else (paint.lamp.albedo_color if realm else Color("ffba76"))
		light.light_energy = 1.5
		light.omni_range = 8.0
		light.distance_fade_enabled = true
		light.distance_fade_begin = 28
		light.distance_fade_length = 10
		root.add_child(light)
		light.position = frame*(p+Vector3.UP*2.8)

func _house_at(x: float,z: float,yaw: float,levels: int,open: bool) -> void:
	var old := frame
	frame = frame*Transform3D(Basis(Vector3.UP,yaw),Vector3(x,0,z))
	houses += 1
	var h := 3.45+2.74*(levels-1)+rng.randf_range(0,0.68)
	var facing := "wall" if houses%5 else "cloth"
	var cap := "roof" if houses%4 or realm>=4 else "slate"
	if open:
		doors.append(root.transform*frame)
		_block(facing,Vector3(0,h/2,-2.89),Vector3(7,h,0.22))
		for s in [-1,1]:
			_block(facing,Vector3(s*3.39,h/2,0),Vector3(0.22,h,5.7))
			_block(facing,Vector3(s*2.25,h/2,2.89),Vector3(2.5,h,0.22))
		_block(facing,Vector3(0,(h+2.6)/2,2.89),Vector3(2,h-2.6,0.22))
		_box("beam",Vector3(0,0.022,0),Vector3(7,0.08,6))
		_box("beam",Vector3(0,3.15,0),Vector3(7,0.18,6))
		_box("berry" if houses%2 else "teal",Vector3(0,0.07,0.5),Vector3(1.74,0.012,4.44))
		_block("beam",Vector3(0,0.48,-1.37),Vector3(4,0.96,0.78))
		_box("trim",Vector3(0,1,-1.37),Vector3(4.2,0.1,0.91))
		_box("beam",Vector3(0,1.68,-2.6),Vector3(4.7,0.1,0.34))
		for j in range(-3,4):
			_add("orb",["grain","berry","teal"][j%3],Vector3(j*0.59,1.99,-2.53),Vector3(0.39,0.57,0.39))
		for s in [-1,1]:
			_add("orb","lamp",Vector3(s*0.92,2.32,3.32),Vector3(0.3,0.52,0.3))
			_add("orb","lamp",Vector3(s*2.64,2.12,-2.55),Vector3(0.42,0.7,0.42))
		_box("ochre",Vector3(0,2.8,3.35),Vector3(2.7,0.15,1.1))
	else:
		_block(facing,Vector3(0,h/2,0),Vector3(7,h,6))
		_box("beam",Vector3(0,1.21,3.06),Vector3(1.55,2.42,0.13))
		_box("ochre",Vector3(0.49,1.16,3.16),Vector3.ONE*0.12)
		_box("trim",Vector3(0,0.25,0),Vector3(7.14,0.5,6.15))
	_box("beam",Vector3(0,h,0),Vector3(7.42,0.23,6.36))
	for s in [-1,1]:
		for end in [-1,1]:
			_box("beam",Vector3(s*3.47,h/2,end*2.97),Vector3(0.21,h,0.21))
		for level in levels:
			var y := 1.58+level*2.74
			var glow := "lamp" if rng.randf()>0.26 or open else "slate"
			_box("beam",Vector3(s*2.12,y,3.04),Vector3(1.34,1.56,0.12))
			_box(glow,Vector3(s*2.12,y,3.12),Vector3(1.09,1.27,0.08))
			_box("beam",Vector3(s*2.12,y,3.18),Vector3(0.09,1.36,0.08))
			_box("beam",Vector3(s*2.12,y,3.18),Vector3(1.15,0.09,0.08))
			_box(glow,Vector3(s*3.54,y,0),Vector3(0.09,1.36,0.88))
			_box("beam",Vector3(s*3.56,y-0.72,0),Vector3(0.19,0.14,1.28))
			_box("beam",Vector3(s*2.12,y+1.05,3.11),Vector3(2.78,0.15,0.19))
		if levels>1:
			_box("beam",Vector3(0,3.03,s*3.02),Vector3(7.18,0.18,0.21))
	match realm:
		0,4:
			var rise := 3.2 if realm==0 else 4.2
			_add("gable",facing,Vector3(0,h+rise/2,0),Vector3(7,rise,6))
			for s in [-1,1]:
				_box(cap,Vector3(s*1.92,h+rise*0.46,0),Vector3(5.42 if realm==0 else 6.4,0.23,7.24),-s*atan(rise/3.5))
				_box("beam",Vector3(s*1.92,h+rise*0.46,3.64),Vector3(5.55 if realm==0 else 6.6,0.21,0.17),-s*atan(rise/3.5))
				_box("beam",Vector3(s*1.12,h+1.04,3.04),Vector3(0.15,2.35,0.16),s*0.48)
			_box("trim",Vector3(2.1,h+1.55,-1.41),Vector3(0.73,3.84,0.76))
			_box("beam",Vector3(0,h+rise/2,3.06),Vector3(0.19,rise,0.18))
			if realm==4:
				for j in 6:
					_box("beam",Vector3(0,0.26+j*0.5,-3),Vector3(7.52,0.21,0.28))
		1:
			_add("gable",cap,Vector3(0,h+2.36,0),Vector3(7.8,4.86,6.7))
			_add("orb","lamp",Vector3(0,h+1.45,3.4),Vector3(1.38,1.38,0.2))
			for s in [-1,1]:
				_add("cone","beam",Vector3(s*3.48,h+1.2,3),Vector3(1.38,3.15,1.38))
				_box("trim",Vector3(s*0.49,3.16,3.21),Vector3(0.13,1.48,0.17),s*0.75)
		2:
			_eaves(h+0.68,0.92)
			if levels>=2:
				_eaves(3.8,0.96)
			for s in [-1,1]:
				_add("orb","lamp",Vector3(3.22*s,2.64,3.52),Vector3(0.66,0.87,0.66))
		3:
			_add("orb",cap,Vector3(0,h,0),Vector3(6.5,5,6))
			_add("cone","ochre",Vector3(0,h+3,0),Vector3(0.67,1.2,0.67))
			for s in [-1,1]:
				_add("column","trim",Vector3(3*s,h/2,3.39),Vector3(0.53,h,0.53))
			_add("gable","wall",Vector3(0,h+0.66,3.5),Vector3(8,1.44,1.4))
		5:
			_add("orb",cap,Vector3(0,h,0),Vector3(8.4,5.4,7.5))
			for j in range(-2,3):
				_add("cone","beam",Vector3(j*1.41,h+1.8,0),Vector3(1.58,6-abs(j),2),Vector3(0,0,-j*0.18))
			for s in [-1,1]:
				_box("trim",Vector3(s*1.66,h/2,3.38),Vector3(0.16,h*1.2,0.22),s*0.31)
	frame = old

func _spire(p: Vector3,h: float,r: float) -> void:
	_add("column","masonry",p+Vector3.UP*h/2,Vector3(r*2,h,r*2))
	_hit(p+Vector3.UP*h/2,Vector3(r*1.79,h,r*1.79))
	for y in [0.48,h*0.63,h-0.42]:
		_add("column","beam",p+Vector3.UP*y,Vector3(r*2.15,0.48,r*2.15))
	for i in 8:
		var a := TAU*i/8
		_add("box","lamp",p+Vector3(sin(a)*r,h-2.18,cos(a)*r),Vector3(0.56,1.87,0.22),Vector3(0,a,0))
	match realm:
		2:
			var old := frame
			frame.origin = old*p
			_eaves(h,0.31*r)
			_eaves(h+1.6,0.23*r)
			frame = old
		3,5:
			_add("orb","roof",p+Vector3.UP*h,Vector3(2.25*r,2.3*r,2.25*r))
			_add("cone","trim",p+Vector3.UP*(h+r),Vector3(1.1,4,1.1))
		_:
			_add("cone","roof",p+Vector3.UP*(h+r),Vector3(r*2.52,r*2.51,r*2.52))
			_box("beam",p+Vector3.UP*(h+2.6*r),Vector3(0.11,3.6,0.11))
			_box("berry",p+Vector3(1,h+2.6*r+1,0),Vector3(2,1.38,0.12))

func _stall(x: float,z: float,angle: float,num: int) -> void:
	var old := frame
	frame = frame*Transform3D(Basis(Vector3.UP,angle),Vector3(x,0,z))
	_block("beam",Vector3(0,0.48,0),Vector3(4.12,0.96,1.52))
	for side in [-1,1]:
		_box("beam",Vector3(side*1.95,1.54,0),Vector3(0.15,3,0.16))
	for i in range(-4,5):
		var stripe := "cloth" if i%2 else ("berry" if num%2 else "teal")
		_add("box",stripe,Vector3(i*0.52,2.85,0),Vector3(0.52,0.12,2.95),Vector3(0.18,0,0))
		_box(stripe,Vector3(i*0.52,2.39,1.45),Vector3(0.52,0.42,0.09))
		for j in 3:
			_add("orb",["grain","berry","canopy"][(i+num+6)%3],Vector3(i*0.42,1.12,j*0.39-0.39),Vector3.ONE*0.34)
	frame = old

func _capital() -> void:
	# Four uninterrupted gates, two boulevards and twelve smaller streets.
	for k in 4:
		frame.basis = Basis(Vector3.UP,k*PI/2)
		for s in [-1,1]:
			_block("masonry",Vector3(43*s,2.63,80),Vector3(74,5.26,1.9))
			_spire(Vector3(s*7,0,80),11,2.65)
			for j in 23:
				_box("trim",Vector3(s*(10+j*3.02),5.85,80),Vector3(1.36,1.42,2))
		_spire(Vector3(80,0,80),14,3.4)
		_block("masonry",Vector3(0,8.26,80),Vector3(12,3,3.6))
		_add("gable","roof",Vector3(0,11,80),Vector3(13,3,4.3))
		_add("orb","lamp",Vector3(0,8.35,81.9),Vector3(1.66,1.66,0.18))
		_pave(0,43,10,92)
		for i in 5:
			_lamp(Vector3(-5.2,0,13+i*14))
		# A block occupies one quadrant and rotates with its city gate.
		for lane in 3:
			var x := 10.0+lane*24
			_pave(x+9,40,6,75,0.028)
			for lot in 5:
				var z := 13.0+lot*13
				var floors := rng.randi_range(2,4) if realm in [0,1,3] else rng.randi_range(1,3)
				_house_at(x,z,PI/2,floors,lot==2 or (lane==0 and lot==0))
				if lane<2 and lot!=2:
					_house_at(x+16,z,-PI/2,rng.randi_range(1,3),false)
		_pave(39,39,75,5,0.034)
		_stall(4,25,PI/2,k)
	frame = Transform3D.IDENTITY
	_pave(0,0,25,25,0.044)
	# Place the monument above a walkable crossing.
	for s in [-1,1]:
		for t in [-1,1]:
			_spire(Vector3(7*s,0,7*t),20,2.28)
	_box("wall",Vector3(0,15,0),Vector3(15,4,15))
	_crown()
	for i in 4:
		frame.basis = Basis(Vector3.UP,i*PI/2)
		for side in [-1,1]:
			for j in 4:
				var at := Vector3(side*6.35,0,17.5+j*14)
				_box("beam",at+Vector3.UP*0.45,Vector3(0.57,0.82,2.6))
				_add("orb","canopy",at+Vector3.UP*1.1,Vector3(0.96,1.08,2.65))
				_box("trim",at+Vector3.UP*0.78,Vector3(0.68,0.21,2.76))
		for z in [18,47,70]:
			_box("beam",Vector3(0,5.12,z),Vector3(13,0.08,0.09))
			for j in range(-5,6):
				_add("cone","berry" if j%2 else "ochre",Vector3(j,4.64,z),Vector3(0.72,1,0.15),Vector3(PI,0,0))
	frame = Transform3D.IDENTITY

func _crown() -> void:
	# The central landmark is visible above the gate even before entry.
	match realm:
		0:
			_box("wall",Vector3(0,21,0),Vector3(11,10,11))
			_add("gable","roof",Vector3(0,29,0),Vector3(13,6,13))
			for i in 4:
				frame.basis = Basis(Vector3.UP,i*PI/2)
				_add("orb","ochre",Vector3(0,21,5.59),Vector3(7,7,0.24))
				_add("orb","lamp",Vector3(0,21,5.75),Vector3(6.26,6.26,0.16))
				for n in 12:
					var a := n*TAU/12
					_box("beam",Vector3(sin(a)*2.66,21+cos(a)*2.66,5.88),Vector3(0.18,0.48,0.11),-a)
				_box("beam",Vector3(0,22.2,5.89),Vector3(0.2,2.54,0.12))
				_box("beam",Vector3(0.79,21.36,5.9),Vector3(1.87,0.25,0.14),0.43)
		1:
			_add("column","beam",Vector3(0,23,0),Vector3(12,16,12))
			for i in 12:
				frame.basis = Basis(Vector3.UP,i*TAU/12)
				_add("orb","lamp",Vector3(0,23,6.02),Vector3(1.21,10,0.6))
				_add("cone","trim",Vector3(0,31,6.5),Vector3(2,12,2))
			_add("cone","roof",Vector3(0,41,0),Vector3(14,23,14))
		2:
			for tier in 5:
				var y := 17.0+tier*4.2
				var width := 13.0-tier*1.78
				_box("beam",Vector3(0,y,0),Vector3(width,5,width))
				_box("lamp",Vector3(0,y,0),Vector3(width+0.25,1.15,width+0.25))
				_eaves(y+2.65,width/7.8)
			_add("cone","ochre",Vector3(0,40,0),Vector3(1.8,8,1.8))
		3:
			_add("column","trim",Vector3(0,19,0),Vector3(13,6,13))
			_add("orb","roof",Vector3(0,22,0),Vector3(14,12,14))
			for i in 32:
				var a := TAU*i/32
				_box("ochre",Vector3(10*cos(a),32+10*sin(a),0),Vector3(0.46,2.1,0.49),a)
			_add("orb","lamp",Vector3(0,33,0),Vector3.ONE*6.7)
		4:
			for i in 5:
				_add("cone","roof",Vector3(0,20+i*4,0),Vector3(24-i*4,10,24-i*4))
				_add("column","beam",Vector3(0,18+i*4,0),Vector3(16-i*3,5,16-i*3))
			_add("orb","lamp",Vector3(0,41,0),Vector3(1.9,3.3,1.9))
		5:
			for i in 10:
				var a := i*TAU/10
				_add("cone","trim",Vector3(7*sin(a),27,7*cos(a)),Vector3(3,29,3),Vector3(-cos(a)*0.23,0,sin(a)*0.23))
			_add("orb","lamp",Vector3(0,29,0),Vector3(11,11,11))
			_add("orb","beam",Vector3(0,29,5.2),Vector3(2,8,1.4))
	frame = Transform3D.IDENTITY

func _market() -> void:
	for ring in 3:
		var r := 26.0+ring*19
		var count := 12+ring*8
		for i in count:
			var a := TAU*(i+0.5)/count
			frame.basis = Basis(Vector3.UP,a)
			_house_at(0,r,PI,1+((i+ring)%2),i%4==0)
			_pave(0,r-8,TAU*(r-8)/count+1.8,4,0.023+0.002*(i%2))
			if i%2==0:
				_lamp(Vector3(3,0,r-5))
	for i in 4:
		frame.basis = Basis(Vector3.UP,i*PI/2)
		_pave(0,37,3.2,74,0.04)
		for s in [-1,1]:
			_stall(s*7,10,PI,i+int(s))
		_spire(Vector3(7,0,75),10,2.1)
	frame = Transform3D.IDENTITY
	_add("column","trim",Vector3(0,0.03,0),Vector3(30,0.05,30))
	_add("column","water",Vector3(0,0.42,0),Vector3(8,0.68,8))
	_hit(Vector3(0,0.42,0),Vector3(7.2,0.84,7.2))
	for i in 12:
		var a := TAU*i/12
		_add("column","wall",Vector3(sin(a)*4,0.5,cos(a)*4),Vector3(0.6,1,0.6))
		_box("ochre",Vector3(4*cos(a),7+4*sin(a),0),Vector3(0.39,2.17,0.46),a)
	_add("orb","lamp",Vector3(0,7,0),Vector3.ONE*3.6)

func _farms() -> void:
	_pave(0,0,6,164)
	for s in [-1,1]:
		for i in 8:
			var z := -60.0+i*17
			_house_at(s*(10+rng.randf_range(0,3)),z,-s*PI/2,1+i%2,i%3==1)
			_lamp(Vector3(s*4,0,z))
		for row in 3:
			var z := -49.0+row*46
			_pave(s*42,z+17,80,4,0.03)
			for i in 3:
				_house_at(s*(29+i*15),z+10,0,1,i==1)
			for i in 14:
				var x: float = s*(26.0+i*2.34)
				var crop: String = ["grain","berry","canopy","cloth","canopy","teal"][realm]
				_box("beam",Vector3(x,0.1,z-7),Vector3(1.9,0.2,19))
				for j in 9:
					var h := rng.randf_range(0.38,1.06)
					_add("orb",crop,Vector3(x,h*0.38,z-15+j*2),Vector3(1.95,h,2.05))
			# Leaning sail frames on two grain mills.
			if row==1:
				var p := Vector3(s*73,0,z)
				_spire(p,11,3)
				for j in 4:
					var a := j*PI/2+0.55
					_box("cloth",p+Vector3(-sin(a)*3.8,8+cos(a)*3.8,3.52),Vector3(1.16,6,0.14),a)
					_box("beam",p+Vector3(-sin(a)*3.4,8+cos(a)*3.4,3.44),Vector3(0.16,6.8,0.2),a)
			else:
				for j in 5:
					var p := Vector3(s*72,0,z-13+j*6)
					_add("column","beam",p+Vector3.UP*1.8,Vector3(0.61,3.6,0.61))
					_add("orb","canopy",p+Vector3.UP*4,Vector3(4,3.75,4))

func _canals() -> void:
	_pave(0,0,6,166)
	for s in [-1,1]:
		_box("water",Vector3(s*20,-0.34,0),Vector3(7.8,0.09,133))
		for x in [s*14,s*26]:
			_pave(x,0,4,142,0.032)
		for z in [-44,0,44]:
			_box("beam",Vector3(s*20,0.016,z),Vector3(10,0.08,5.7))
			for end in [-1,1]:
				_box("trim",Vector3(s*20,1,z+2.69*end),Vector3(9.3,0.17,0.19))
				for i in 4:
					_box("beam",Vector3(s*20-4+i*2.67,0.52,z+2.69*end),Vector3(0.19,1.06,0.19))
			_lamp(Vector3(s*26,0,z+3))
		for j in 3:
			_pave(s*48,j*44-44,54,4.8,0.026+j*0.001)
			_pave(s*9,j*44-44,14,4.8,0.03)
		for lane in 4:
			var x: float = s*[8.0,33.0,47.0,64.0][lane]
			if lane==2:
				_pave(s*55,0,6,144,0.035)
			for j in 8:
				var z: float = [-62,-52,-30,-15,15,30,52,62][j]
				_house_at(x,z,(1 if lane%2==0 else -1)*s*PI/2,rng.randi_range(1,3),j==2 or j==5)
		for z in [-68,68]:
			_spire(Vector3(s*38,0,z),15,2.8)
		for j in 4:
			var p := Vector3(s*20,-0.13,-32+j*21)
			_add("orb","beam",p,Vector3(2,0.72,6))
			_box("beam",p+Vector3.UP*1.86,Vector3(0.1,4.1,0.1))
			_box("cloth",p+Vector3(0.04,2.52,0.76),Vector3(0.12,1.9,1.58))

# A local trading district roughly fifty metres south of the original spawn.
func _crossing() -> void:
	_pave(0,0,5,54)
	_pave(0,0,93,5,0.033)
	for side in [-1,1]:
		for bank in [-1,1]:
			for i in 4:
				_house_at(side*(10+i*10),bank*(10+rng.randf_range(0,1.7)),PI if bank>0 else 0,1+(i+realm)%2,i==1)
			_house_at(11*side,bank*22,-side*PI/2,2,true)
			_lamp(Vector3(4*side,0,bank*7))
			_lamp(Vector3(38*side,0,bank*4.5))
			_stall(28*side,bank*20,0,side+bank)
			_spire(Vector3(41*side,0,bank*22),7,2)
			for j in 3:
				var p := Vector3(side*(18+j*4),0,bank*24)
				_add("column","beam",p+Vector3.UP*1.8,Vector3(0.45,3.6,0.45))
				_add("orb","canopy",p+Vector3.UP*4,Vector3(3.8,3.3,3.8))
		_sign(Vector3(side*6,2,side*4.5),MAP.TITLES[realm][1 if side>0 else 3])
	frame = Transform3D.IDENTITY

# Small, deliberately distant sites reached only by exploring beyond the towns.
func relics(scene) -> void:
	for k in 2:
		var p: Vector2 = MAP.RELICS[k]
		var site_root := Node3D.new()
		site_root.name = MAP.RUINS[realm][k]
		scene.landscape.add_child(site_root)
		site_root.position = Vector3(p.x,scene.ground_height(p.x,p.y),p.y)
		body = StaticBody3D.new()
		site_root.add_child(body)
		frame = Transform3D.IDENTITY
		_pave(0,0,34,34)
		_sign(Vector3(-5,2,20),site_root.name)
		var h := 3.0+realm
		if k==0:
			for i in 14:
				if i in [3,4,10,11]:
					continue
				var a := TAU*i/14
				var at := Vector3(16*cos(a),0,16*sin(a))
				_spire(at,6+float(i*5%11),1.8)
			for j in 3:
				var r := 3.8+j*1.33
				for i in 18:
					var a := TAU*i/18
					var tilt := Vector3(cos(a)*r,sin(a)*r,0).rotated(Vector3.UP,j*PI/3)
					_add("box","ochre",tilt+Vector3.UP*10,Vector3(0.31,r*0.36,0.31),Vector3(0,j*PI/3,a))
			_add("orb","lamp",Vector3(0,10,0),Vector3.ONE*4.1)
		else:
			for side in [-1,1]:
				for j in 7:
					var pos := Vector3(side*7,0,j*5-15)
					var ht := h+(j%3)*2.35
					_add("column","wall",pos+Vector3.UP*ht/2,Vector3(1.52,ht,1.52))
					_hit(pos+Vector3.UP*ht/2,Vector3(1.45,ht,1.45))
					_box("trim",pos+Vector3.UP*ht,Vector3(2.4,0.8,2.4))
					if j%3==2:
						_box("beam",pos+Vector3(-side*3.45,ht+2.64,0),Vector3(9.1,0.75,1.18),-side*0.57)
			_spire(Vector3(0,0,-19),15,2.7)
			_block("trim",Vector3(0,0.41,0),Vector3(4.4,0.82,3.2))
			_add("cone","lamp",Vector3(0,2.84,0),Vector3(1.5,3,1.5))
			_add("cone","lamp",Vector3(0,1.62,0),Vector3(1.5,0.94,1.5),Vector3(PI,0,0))
		_flush(site_root)
		pieces.clear()

func _arch(z: float) -> void:
	for s in [-1,1]:
		_block("masonry",Vector3(s*5,2,z),Vector3(2,4,2.2))
		_block("masonry",Vector3(s*9,3,z),Vector3(6,6,1.6))
		_lamp(Vector3(s*4.7,0,z+1.5))
		for j in 4:
			_box("masonry",Vector3(s*(6.5+j*1.6),6.5,z),Vector3(0.9,1,1.6))
	for j in 17:
		var a := PI*(j+0.5)/17
		_box("masonry",Vector3(5*cos(a),4+5*sin(a),z),Vector3(2.05,1.1,2.2),a)

func _observatory() -> void:
	_arch(79)
	_pave(0,35,7,103)
	for s in [-1,1]:
		_spire(Vector3(s*14,0,79),13,3.1)
		_spire(Vector3(s*17,0,-26),18,4)
		_spire(Vector3(s*42,0,-62),23,4.6)
		for row in 3:
			var x: float = s*(24+row*19)
			_pave(x-s*7,4,5,130,0.035)
			for j in 10:
				var z := 63.0-j*13+rng.randf_range(-1,1)
				if j==4 or (row==0 and j>=6):
					continue
				_house_at(x+rng.randf_range(-1,1),z,-s*PI/2,1+(j+row)%3,j%3==1)
		for j in 6:
			_lamp(Vector3(s*4,0,6+11*j))
		for j in 3:
			_stall(s*10,25+j*14,-s*PI/2,j)
	_pave(0,11,143,6,0.05)
	# Two tilted brass circles encase a luminous star over the rotunda.
	_add("column","masonry",Vector3(0,7,-33),Vector3(22,14,22))
	_hit(Vector3(0,7,-33),Vector3(20,14,20))
	_add("orb","roof",Vector3(0,14,-33),Vector3(23,17,23))
	for i in 16:
		var angle := TAU*i/16
		var p := Vector3(sin(angle)*11,7,-33+cos(angle)*11)
		_add("column","trim",p,Vector3(1.2,14,1.2))
		_hit(p,Vector3(1,14,1))
	_add("orb","lamp",Vector3(0,30,-33),Vector3.ONE*6)
	for tilt in [-0.66,0.66]:
		frame = Transform3D(Basis(Vector3.UP,tilt),Vector3(0,30,-33))
		for j in 40:
			var a := TAU*j/40
			_box("ochre",Vector3(10*cos(a),10*sin(a),0),Vector3(0.52,1.63,0.58),a)
			if j%5==0:
				_add("orb","lamp",Vector3(10*cos(a),10*sin(a),0),Vector3.ONE)

func _theatre() -> void:
	_arch(81)
	_pave(0,42,7,90)
	for side in [-1,1]:
		for i in 5:
			_lamp(Vector3(side*4,0,29+i*10))
		for i in 4:
			_stall(side*10,34+11*i,-side*PI/2,i)
		_spire(Vector3(side*17,0,-16),16,3)
		_spire(Vector3(side*20,0,70),12,3)
	# Open central aisle and two radial alleys break the semicircle.
	for j in range(-10,11):
		if j in [-7,0,7]:
			continue
		var a := j*PI/20
		frame = Transform3D(Basis(Vector3.UP,a),Vector3.ZERO)
		for tier in 7:
			var r := 12.0+1.65*tier
			var h := 0.42*(tier+1)
			_block("masonry",Vector3(0,h/2,r),Vector3(r*0.155,h,1.6))
			_box("beam",Vector3(0,h,r),Vector3(r*0.15,0.13,0.76))
	frame = Transform3D.IDENTITY
	_block("beam",Vector3(0,0.35,-10),Vector3(24,0.7,12))
	_block("masonry",Vector3(0,5,-16),Vector3(25,10,1))
	for j in range(-3,4):
		_add("column","trim",Vector3(j*3.7,5,-15),Vector3(0.8,10,0.8))
		_box("berry" if j%2 else "teal",Vector3(j*3.7,7,-14.5),Vector3(2.3,5,0.14))
		_add("orb","lamp",Vector3(j*3.7,7,-14.3),Vector3(1,1,0.28))
	_add("gable","roof",Vector3(0,12,-15),Vector3(28,4,5))
	for ring in 2:
		var radius := 44.0+ring*20
		var count := 22+ring*8
		for j in range(2,count-1):
			var a := TAU*j/count
			var r := radius+rng.randf_range(-2,2)
			_house_at(r*sin(a),r*cos(a),a+PI,1+(j+ring)%3,j%4==0)

# One grove per pass. Work in local coordinates so distant groves cull as a unit.
func passes(scene) -> void:
	paint["bark"] = scene._materials.bark
	paint["fern"] = scene._materials.tuft
	paint["cliff"] = scene._materials.shale
	var scatter := RandomNumberGenerator.new()
	scatter.seed = 6851+realm
	var wood = preload("res://visuals/woodland.gd")
	paint["leaves"] = wood.material("bare" if realm==1 else "oak",Color(["b6a456","6a5941","fca9bb","f1d181","cbd9e4","44a693"][realm]))
	for side in [-1,1]:
		root = Node3D.new()
		scene.landscape.add_child(root)
		root.name = "PassEast" if side>0 else "PassWest"
		var x0: float = 360.0*side
		root.position = Vector3(x0,scene.ground_height(x0,MAP.pass_z(x0)),MAP.pass_z(x0))
		body = StaticBody3D.new()
		root.add_child(body)
		var slope := (MAP.pass_z(x0+1)-MAP.pass_z(x0-1))*0.5
		frame = Transform3D(Basis(Vector3.UP,-PI/2-atan(slope)),Vector3.ZERO)
		_arch(0)
		_gatehouse()
		_verge(scene,x0,scatter)
		for j in range(-16,17):
			if abs(j)<2:
				continue
			var x: float = x0+j*4.0+scatter.randf_range(-1.1,1.1)
			var z := MAP.pass_z(x)
			var yaw := -PI/2-atan((MAP.pass_z(x+1)-MAP.pass_z(x-1))*0.5)
			for edge in [-1,1]:
				var d: float = edge*rng.randf_range(5.1,10.0)
				var p := Vector3(x,scene.ground_height(x,z+d),z+d)
				frame = Transform3D(Basis(Vector3.UP,yaw),p-root.position)
				var h := rng.randf_range(7,13)
				for toe in 5:
					var a := TAU*toe/5+j
					_limb(Vector3.UP*0.73,Vector3(1.26*sin(a),-0.2,1.26*cos(a)),0.42)
				var width := scatter.randf_range(0.74,1.37)
				_add("bole","bark",Vector3(0,h*0.34,0),Vector3(width,h*0.9,width),Vector3(0,scatter.randf()*TAU,0))
				_hit(Vector3(0,h*0.34,0),Vector3(0.85,h*0.85,0.85))
				for k in 4:
					var a := k*1.57+j*0.63
					var fork := Vector3(sin(a),0,cos(a))
					var start := Vector3.UP*h*(0.4+k*0.08)
					var tip := start+fork*rng.randf_range(2,4)+Vector3.UP*h*0.3
					if abs(j)==2:
						tip.z = clampf(tip.z,-1.6,1.6)
					_limb(start,tip,0.34)
					for b in [-1,1]:
						var twig := tip+fork.rotated(Vector3.UP,b*0.74)*1.5+Vector3.UP*1.6
						_limb(tip,twig,0.14)
					_add("spray","leaves",tip+Vector3.UP*1.3,Vector3(6.6,5.2,6.6),Vector3(0,a,0))
				if j%3!=0:
					frame.origin = Vector3(x,scene.ground_height(x,z+edge*3.5),z+edge*3.5)-root.position
					_block("masonry",Vector3(0,0.12,0),Vector3(0.53,1.13,4.15))
					_box("masonry",Vector3(0,0.73,0),Vector3(0.63,0.14,4.1))
		_flush(root)
		pieces.clear()

func _limb(a: Vector3,b: Vector3,width: float) -> void:
	var axis := Quaternion(Vector3.UP,(b-a).normalized())
	_add("column","bark",(a+b)*0.5,Vector3(width,a.distance_to(b),width),axis.get_euler())

func cascade(scene) -> void:
	var pool := MAP.basin()
	root = Node3D.new()
	root.name = "Veilwater"
	scene.landscape.add_child(root)
	root.position = Vector3(pool.x,11,pool.y)
	body = StaticBody3D.new()
	root.add_child(body)
	frame = Transform3D.IDENTITY
	var fall := ShaderMaterial.new()
	fall.shader = preload("res://world/falls.gdshader")
	fall.set_shader_parameter("noise_map",scene._materials.grass.get_shader_parameter("paint"))
	paint["fall"] = fall
	var wood = preload("res://visuals/woodland.gd")
	paint["leaves"] = wood.material("oak",Color("6a8d48"))
	paint["fir"] = wood.material("fir",Color("4d724f"))
	var veil := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(32,16)
	veil.mesh = plane
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.spray_surface = ShaderMaterial.new()
	scene.spray_surface.shader = preload("res://world/spray.gdshader")
	scene.spray_surface.set_shader_parameter("noise_map",scene._materials.grass.get_shader_parameter("paint"))
	veil.material_override = scene.spray_surface
	root.add_child(veil)
	veil.position = Vector3(0,7.7,-6.8)
	paint["pool"] = fall.duplicate()
	paint.pool.set_shader_parameter("pool",true)
	paint["cliff"] = scene._materials.shale
	_add("column","pool",Vector3(0,-0.23,0),Vector3(36,0.12,36))
	for j in range(-8,9):
		var x := j*3.0
		var z := -14.0+0.023*x*x
		var h := 20+5*cos(j*0.83)+rng.randf_range(0,4)
		if abs(j)<2:
			h = 23.2+0.18*cos(j)
		if abs(j)<3 or j==-4:
			_add("crag","cliff",Vector3(x,h-1.8,z+0.1),Vector3(7.3,4.8,6.4))
			_add("crag","cliff",Vector3(x,h-3.9,z-4.4),Vector3(8.2,12.2,8.6))
		_add("crag","cliff",Vector3(x,h*0.5-3,z-0.8),Vector3(8.8,h+6,6.9),Vector3(0.042*cos(j),0,0.055*sin(j)))
		_add("crag","cliff",Vector3(x,4,z-4),Vector3(11,h*1.15,11))
		if abs(j)>2 and j!=-4:
			_add("crag","cliff",Vector3(x,2,z+2),Vector3(7,h*0.52,6))
		_hit(Vector3(x,h*0.5-3,z),Vector3(3.4,h+6,5.3))
		if abs(j)<2 or j==-4:
			for i in 3:
				var w := 1.1+0.38*cos(j*5.6+i)
				_add("curtain","fall",Vector3(x+i-1,h*0.5-0.14,z+3.1+0.21*sin(i+j)),Vector3(w,h+0.58,4.4))
			_add("crag","cliff",Vector3(x,h-1.35,z-1.3),Vector3(7,4.3,6))
		else:
			_add("spray","leaves",Vector3(x,h-0.45,z),Vector3(8,5.7,8),Vector3(0,j*1.78,0))
			_add("spray","leaves",Vector3(x,1.2,z+4),Vector3(4,3.5,4))
	for i in 12:
		var x := (-1.0 if i%2==0 else 1.0)*(7.5+i*1.37)
		var z := -14.0+0.023*x*x
		var y := 20+5*cos(x/3*0.83)
		var ht := 4.8+1.9*sin(i)
		_add("column","bark",Vector3(x,y,z),Vector3(0.41,ht*1.8,0.41))
		_add("spray","leaves",Vector3(x,y+ht,z),Vector3(7,ht*1.25,7),Vector3(0,i*0.59,0))
	# Small drifts, with a clear walking lane down the middle.
	for clump in [Vector3(1.45,0,18.3),Vector3(-2.3,0,17.7),Vector3(4,0,16.9),Vector3(-6,0,16.4)]:
		for k in 11:
			var spot: Vector3 = clump+Vector3(rng.randf_range(-0.67,0.67),0,rng.randf_range(-0.6,0.6))
			var height := rng.randf_range(0.42,0.94)
			var center := spot+Vector3.UP*height
			_box("canopy",spot+Vector3.UP*height*0.42,Vector3(0.027,height*1.2,0.027))
			_add("fern","fern",spot,Vector3(0.46,height,0.56),Vector3(0,k,0))
			for petal in 5:
				var phi := TAU*petal/5
				_add("orb","ochre" if k%4!=0 else "cloth",center+Vector3(0.064*cos(phi),0,0.064*sin(phi)),Vector3(0.126,0.09,0.126))
			_add("orb","berry",center+Vector3.UP*0.026,Vector3(0.084,0.094,0.084))
	for j in 110:
		var a := rng.randf_range(-1.38,1.38)
		var r := rng.randf_range(16.5,21.5)
		var p := Vector3(r*sin(a),0,r*cos(a))
		if absf(p.x)<2.3:
			continue
		var h := rng.randf_range(0.27,0.74)
		_box("canopy",p+Vector3.UP*h*0.42,Vector3(0.032,h*1.2,0.032))
		for i in 5:
			var phi := TAU*i/5
			_add("orb","ochre" if j%3 else "cloth",p+Vector3(0.065*cos(phi),h,0.065*sin(phi)),Vector3(0.115,0.09,0.115))
		_add("orb","berry",p+Vector3.UP*(h+0.04),Vector3(0.09,0.075,0.09))
	for j in 26:
		var a := j*TAU/26
		var p := Vector3(sin(a)*15,0,cos(a)*15)
		if absf(p.x)>3 and j%3!=1:
			var scale_rock := rng.randf_range(0.42,1.13)
			_add("crag","cliff",p,Vector3(3.8,rng.randf_range(1,3),3)*scale_rock,Vector3(0,j,0))
			_hit(p,Vector3(2.5,1.6,2)*scale_rock)
	_basin_edges()
	_flush(root)
	pieces.clear()

# Local +Z faces the approach. Carry the arch into a broken curtain wall.
func _gatehouse() -> void:
	var old := frame
	for side in [-1,1]:
		var h := 13.4 if side<0 else 9.6
		var p := Vector3(9.2*side,0,0)
		_add("column","masonry",p+Vector3.UP*(h*0.5-0.8),Vector3(7.4,h+1.6,7.4))
		_hit(p+Vector3.UP*(h*0.5),Vector3(6.6,h,6.6))
		for y in [1.1,h-1.05,h-0.18]:
			_add("column","masonry",p+Vector3.UP*y,Vector3(7.94,0.44,7.94))
		for i in 10:
			var a := i*TAU/10
			frame = old*Transform3D(Basis(Vector3.UP,a),p)
			if side<0 or i%3!=0:
				_block("masonry",Vector3(0,h+0.56,3.3),Vector3(1.31,1.17,0.91))
			if i%2==0:
				_box("beam",Vector3(0,h-3,3.72),Vector3(0.48,1.77,0.18))
				_box("lamp",Vector3(0,h-3,3.83),Vector3(0.17,1.41,0.07))
				_box("masonry",Vector3(0,h-3.99,3.76),Vector3(0.99,0.23,0.44))
		frame = old
		_block("masonry",Vector3(side*15.5,2.3,0),Vector3(7.8,7.1,2))
		for i in 6:
			_box("masonry",Vector3(side*(12.4+i*1.29),6.0,0),Vector3(1.21,1+sin(i*1.4),1.94))
		# Tapered spandrels follow each side of the opening.
		for i in 10:
			var x := 0.31+0.62*i
			var bottom := 3.98+sqrt(maxf(0,4.23*4.23-x*x))
			_box("masonry",Vector3(side*x,(bottom+10.3)*0.5,0),Vector3(0.63,10.3-bottom,1.8))
		for j in 5:
			_box("masonry",Vector3(side*(0.65+j*1.28),10.79,0),Vector3(0.82,1,1.68))
		_box("masonry",Vector3(side*4.9,3.97,0),Vector3(2.46,0.48,2.58))
	_box("masonry",Vector3(0,10.16,0),Vector3(13,0.32,2.32))
	_box("masonry",Vector3(0,9.04,0),Vector3(1.3,2.42,2.52))

func _verge(scene,x0: float,scatter: RandomNumberGenerator) -> void:
	var old := frame
	for i in 440:
		var x := x0+scatter.randf_range(-65,65)
		var side := -1 if i%2==0 else 1
		var d := scatter.randf_range(2.62,13.8)
		var z := MAP.pass_z(x)+side*d
		var p := Vector3(x,scene.ground_height(x,z),z)
		frame = Transform3D(Basis(Vector3.UP,scatter.randf()*TAU),p-root.position)
		var size := scatter.randf_range(0.38,1.36)
		if i%5==0:
			_add("crag","cliff",Vector3(0,-0.09,0),Vector3(1.8,0.95,1.1)*size)
		elif realm!=4:
			_add("fern","fern",Vector3(0,-0.045,0),Vector3.ONE*size)
		if d>8 and i%7==0:
			var h := scatter.randf_range(7.5,15)
			_add("bole","bark",Vector3.UP*h*0.34,Vector3(0.82,h*0.91,0.82))
			_hit(Vector3.UP*h*0.34,Vector3(0.74,h*0.89,0.74))
			_add("spray","leaves",Vector3.UP*h*0.81,Vector3(8,7.5,8))
	frame = old

func _basin_edges() -> void:
	# Talus, grassy shelves, scattered trees and banks of flowering ferns.
	var scatter := RandomNumberGenerator.new()
	scatter.seed = 4210
	for i in 172:
		var a := scatter.randf_range(-1.46,1.46)
		var r := scatter.randf_range(15.7,24.6)
		var p := Vector3(sin(a)*r,0,cos(a)*r)
		if absf(p.x)>2.2:
			_add("fern","fern",p-Vector3.UP*0.025,Vector3.ONE*scatter.randf_range(0.55,1.62),Vector3(0,a,0))
	for side in [-1,1]:
		# Leave room where the western shoulder meets the switchback.
		for j in range(7 if side<0 else 10):
			var p := Vector3(side*(21+sin(j)*2.1),0,-8+j*3.4)
			var h := 2.0+(10-j)*1.3
			_add("crag","cliff",p,Vector3(14,h,9),Vector3(0,0,side*0.28))
			_hit(p,Vector3(9,h*0.81,4.2))
			var ht := scatter.randf_range(5,11)
			_add("bole","bark",p+Vector3.UP*(h*0.34+ht*0.32),Vector3(0.66,ht,0.66))
			_add("spray","fir",p+Vector3.UP*(h*0.34+ht*0.58),Vector3(5.5,ht,5.5),Vector3(0,j,0))
		for j in 4:
			var p := Vector3(side*(5+j*3),0,19.5+sin(j)*2.2)
			var ht := 7.5+j
			_add("bole","bark",p+Vector3.UP*ht*0.36,Vector3(0.67,ht*0.84,0.67))
			_hit(p+Vector3.UP*ht*0.36,Vector3(0.62,ht*0.84,0.62))
			_add("spray","leaves",p+Vector3.UP*ht*0.74,Vector3(8,6.2,8),Vector3(0,j,0))
