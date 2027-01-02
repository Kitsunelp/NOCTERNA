extends RefCounted
## The cutouts are painted once per run. Each clump is carried by three
## intersecting planes, so the camera never has to turn a tree to face it.
static var stamps := {}
static var meshes := {}

static func _stroke(img: Image, a: Vector2, b: Vector2, size: float, ink: Color) -> void:
	var count := maxi(1,ceili(a.distance_to(b)))
	for i in count+1:
		var p := a.lerp(b,float(i)/count)
		var r := roundi(size*(1.0-0.7*i/count))
		img.fill_rect(Rect2i(roundi(p.x)-r,roundi(p.y)-r,2*r+1,2*r+1),ink)

static func _stamp(kind: String) -> ImageTexture:
	if stamps.has(kind):
		return stamps[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = 8157
	var img := Image.create(192,256,false,Image.FORMAT_RGBA8)
	var branch := Color("5d4733")
	if kind=="fir":
		_stroke(img,Vector2(96,245),Vector2(96,4),2,branch)
		for tier in 34:
			var t := tier/34.0
			for side in [-1,1]:
				var start := Vector2(96,5+t*198+rng.randf_range(0,6))
				var length := (7+81*pow(t,0.74))*rng.randf_range(0.62,1.0)
				var end := start+Vector2(length*side,3+length*rng.randf_range(0.21,0.44))
				_stroke(img,start,end,1,branch)
				for j in 35:
					var f := j/35.0
					var p := start.lerp(end,f)+Vector2(0,4*sin(PI*f))
					var tip := p+Vector2(side*rng.randf_range(2,9),rng.randf_range(-8,17)*(0.55+t*0.6))
					var c := rng.randf_range(0.44,0.88)+0.1*f
					_stroke(img,p,tip,1.2,Color(c*0.86,c,c*0.84))
	else:
		for i in 13:
			var angle := -PI*0.5+rng.randf_range(-1.15,1.15)
			var start := Vector2(96,219)
			var joint := start+Vector2.from_angle(angle)*rng.randf_range(48,82)
			_stroke(img,start,joint,2,branch)
			for j in 5:
				var tip := joint+Vector2.from_angle(angle+rng.randf_range(-0.92,0.92))*rng.randf_range(40,94)
				tip = tip.clamp(Vector2(30,32),Vector2(162,201))
				_stroke(img,joint,tip,1,branch)
				for k in 3:
					var twig := tip+Vector2(rng.randf_range(-16,16),rng.randf_range(-19,8))
					_stroke(img,tip,twig,0,branch)
				if kind=="bare":
					continue
				for k in 88:
					var p := tip+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0,23)
					var c := clampf(0.83-0.0018*p.y+rng.randf_range(-0.2,0.24),0.28,1)
					_stroke(img,p,p+Vector2(rng.randf_range(-4,4),3),1,Color(c,c*0.97,c*0.77))
	# Keep a clear margin even at the first mip level.
	for y in 256:
		for x in 192:
			var edge := mini(mini(x,191-x),mini(y,255-y))
			if edge<9 and rng.randf()>smoothstep(2,9,edge):
				img.set_pixel(x,y,Color.TRANSPARENT)
	img.fix_alpha_edges()
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	stamps[kind] = tex
	return tex

static func material(kind: String, tint: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://visuals/shaders/grove.gdshader")
	mat.set_shader_parameter("spray",_stamp(kind))
	mat.set_shader_parameter("tint",tint)
	mat.set_shader_parameter("skeletal",kind=="bare")
	return mat

static func cards() -> ArrayMesh:
	if meshes.has("cards"):
		return meshes.cards
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var right := Vector3.RIGHT.rotated(Vector3.UP,k*PI/3)
		for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
			st.set_uv(uv)
			st.set_normal((Vector3.UP+right*(uv.x-0.5)).normalized())
			st.add_vertex(right*(uv.x-0.5)+Vector3.UP*(0.5-uv.y))
	meshes.cards = st.commit()
	return meshes.cards

static func crag() -> ArrayMesh:
	if meshes.has("rock"):
		return meshes.rock
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := []
	for j in 6:
		var loop := PackedVector3Array()
		for i in 10:
			var a := TAU*i/10.0
			var radius: float = [0.27,0.48,0.51,0.45,0.39,0.0][j]*(1+0.13*sin(3*a+0.7*j)+0.08*cos(7*a+j))
			var y: float = [-0.51,-0.36,-0.14,0.18,0.42,0.5][j]
			loop.append(Vector3(cos(a)*radius+0.1*y,y+radius*0.11*sin(a*4+j),sin(a)*radius))
		rows.append(loop)
	st.set_smooth_group(-1)
	for j in 5:
		for i in 10:
			var n := (i+1)%10
			for p in [rows[j][i],rows[j][n],rows[j+1][i]]:
				st.add_vertex(p)
			if j<4:
				for p in [rows[j+1][i],rows[j][n],rows[j+1][n]]:
					st.add_vertex(p)
	st.generate_normals()
	meshes.rock = st.commit()
	return meshes.rock
