extends Node3D

const LOOKS: Array[Resource] = [
	preload("res://visuals/presets/verdant.tres"),
	preload("res://visuals/presets/umbral.tres"),
	preload("res://visuals/presets/somnari.tres"),
	preload("res://visuals/presets/celestial.tres"),
	preload("res://visuals/presets/silent.tres"),
	preload("res://visuals/presets/abyssal.tres")
]
const SPEED := 7.0
var renderer: NocternaRealmRenderer
var camera: Camera3D
var realm_index := 0
var current_name: Label
var current_mood: Label
var retro_button: CheckButton
var realm_buttons: Array[Button] = []
var landscape: Node3D
var _rng := RandomNumberGenerator.new()
var _materials: Dictionary = {}
var _yaw := 0.0
var _pitch := -0.065
var _windmill: Node3D

func _ready() -> void:
	_rng.seed = 178200
	landscape = Node3D.new()
	landscape.name = "LookdevLandscape"
	add_child(landscape)
	var world := WorldEnvironment.new()
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65.0
	add_child(sun)
	renderer = NocternaRealmRenderer.new()
	add_child(renderer)
	renderer.setup(world, sun)
	_make_materials()
	_make_terrain()
	_make_path()
	_make_village()
	_make_landscape()
	_make_gate()
	camera = Camera3D.new()
	camera.fov = 73
	camera.far = 230.0
	add_child(camera)
	camera.position = Vector3(0, ground_height(0, 28) + 2.1, 28)
	camera.rotation = Vector3(_pitch, _yaw, 0)
	camera.current = true
	_make_hud()
	select_realm(0)

func ground_height(x: float, z: float) -> float:
	var rolling := sin(x * 0.12) * 1.3 + cos(z * 0.1) * 1.05 + sin(x * 0.09 + z * 0.07) * 0.7
	var edge := smoothstep(8.0, 35.0, abs(x))
	return rolling * (0.26 + edge * 0.74) + edge * 1.2 + 0.18 * sin(z * 0.28)

func _texture(a: Color, b: Color, kind: String) -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 409
	noise.frequency = 0.19
	for y in 64:
		for x in 64:
			var f := 0.5 + noise.get_noise_2d(x, y) * 0.55
			match kind:
				"grass":
					f += 0.11 * sin(x * 1.2 + y * 2.0)
				"stone":
					var off := 8 if (floori(float(y) / 8.0)) % 2 == 0 else 0
					if y % 8 == 0 or (x + off) % 16 == 0:
						f *= 0.32
				"wood":
					f += 0.17 * sin(float(x) * 1.9 + sin(float(y) * 0.25))
				"roof":
					var off := 4 if (floori(float(y) / 8.0)) % 2 == 0 else 0
					if y % 8 == 0 or (x + off) % 8 == 0:
						f *= 0.4
			img.set_pixel(x, y, a.lerp(b, clampf(f, 0.0, 1.0)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _make_materials() -> void:
	_materials.grass = renderer.surface(_texture(Color("#51653e"), Color("#a8b578"), "grass"), Color.WHITE, &"terrain", Vector2(24,24))
	_materials.path = renderer.surface(_texture(Color("#8e7657"), Color("#c5b28a"), "stone"), Color.WHITE, &"terrain", Vector2(2, 10))
	_materials.wood = renderer.surface(_texture(Color("#35271f"), Color("#8b6847"), "wood"), Color.WHITE)
	_materials.wall = renderer.surface(_texture(Color("#a99476"), Color("#e9d7ad"), "plaster"), Color.WHITE)
	_materials.stone = renderer.surface(_texture(Color("#676765"), Color("#afad9a"), "stone"), Color.WHITE)
	_materials.roof = renderer.surface(_texture(Color("#553734"), Color("#a16845"), "roof"), Color.WHITE, &"architecture", Vector2(2,2))
	_materials.leaf = renderer.surface(_texture(Color("#314d42"), Color("#869b5c"), "grass"), Color.WHITE, &"foliage", Vector2(2,2))
	_materials.leaf_light = renderer.surface(_texture(Color("#56734a"), Color("#b6bb71"), "grass"), Color.WHITE, &"foliage")
	_materials.mountain = renderer.surface(_texture(Color("#52676e"), Color("#8d9897"), "stone"), Color.WHITE, &"terrain")
	_materials.snow = renderer.surface(_texture(Color("#b7c4cc"), Color("#e9eee8"), "plaster"), Color.WHITE, &"terrain")
	_materials.cloth = renderer.surface(_texture(Color("#c1aa80"), Color("#f2e1bf"), "plaster"), Color.WHITE)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("#ffd59b")
	glow.emission_enabled = true
	glow.emission = Color("#ffc36e")
	glow.emission_energy_multiplier = 0.7
	_materials.window = glow
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#302822")
	dark.roughness = 1.0
	_materials.dark = dark
	var portal := StandardMaterial3D.new()
	portal.albedo_color = Color("#82dbcf")
	portal.emission_enabled = true
	portal.emission = Color("#4cbfbf")
	portal.emission_energy_multiplier = 1.2
	_materials.portal = portal

func _mesh(mesh: Mesh, pos: Vector3, material: Material, parent: Node3D = landscape) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	parent.add_child(instance)
	instance.position = pos
	return instance

func _box(pos: Vector3, size: Vector3, mat: Material, parent: Node3D = landscape) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return _mesh(shape, pos, mat, parent)

func _cylinder(pos: Vector3, bottom: float, top: float, height: float, sides: int, mat: Material, parent: Node3D = landscape) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.bottom_radius = bottom
	shape.top_radius = top
	shape.height = height
	shape.radial_segments = sides
	shape.rings = 0
	return _mesh(shape, pos, mat, parent)

func _ground_vertex(st: SurfaceTool, x: float, z: float, offset: float = 0.0, uv: Vector2 = Vector2.ZERO) -> void:
	var dx := (ground_height(x + 0.05, z) - ground_height(x - 0.05, z)) / 0.1
	var dz := (ground_height(x, z + 0.05) - ground_height(x, z - 0.05)) / 0.1
	st.set_normal(Vector3(-dx, 1.0, -dz).normalized())
	st.set_uv(uv)
	st.add_vertex(Vector3(x, ground_height(x, z) + offset, z))

func _make_terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for zi in range(-60, 60, 2):
		for xi in range(-60, 60, 2):
			for v in [Vector2(xi,zi),Vector2(xi+2,zi),Vector2(xi+2,zi+2),Vector2(xi,zi),Vector2(xi+2,zi+2),Vector2(xi,zi+2)]:
				_ground_vertex(st, v.x, v.y, 0.0, (v + Vector2(60,60))/120.0)
	_mesh(st.commit(), Vector3.ZERO, _materials.grass)

func _path_center(z: float) -> float:
	return sin(z * 0.11) * 1.5

func _make_path() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-28, 40):
		var a := Vector2(_path_center(z)-1.5, z)
		var b := Vector2(_path_center(z)+1.5, z)
		var c := Vector2(_path_center(z+1)+1.5, z+1)
		var d := Vector2(_path_center(z+1)-1.5, z+1)
		for v in [a,b,c,a,c,d]:
			_ground_vertex(st, v.x, v.y, 0.045, Vector2((v.x - _path_center(v.y) + 1.5)/3.0, v.y / 68.0))
	_mesh(st.commit(), Vector3.ZERO, _materials.path)

func _house(x: float, z: float, w: float, h: float, depth: float) -> void:
	var root := Node3D.new()
	landscape.add_child(root)
	root.position = Vector3(x, ground_height(x,z) - 0.15, z)
	_box(Vector3(0,0.25,0), Vector3(w+0.12,0.5,depth+0.12), _materials.stone, root)
	_box(Vector3(0,h*0.5+0.4,0), Vector3(w,h,depth), _materials.wall, root)
	var roof := PrismMesh.new()
	roof.size = Vector3(w+0.7, h*0.56, depth+0.8)
	_mesh(roof, Vector3(0,h+0.4+h*0.28,0), _materials.roof, root)
	var front := depth/2+0.045
	for side in [-1.0, 1.0]:
		_box(Vector3(side*(w/2-0.1),h/2+0.4,front),Vector3(0.18,h,0.16),_materials.wood,root)
		_box(Vector3(side*w*0.31,h*0.62,front+0.02),Vector3(w*0.20,h*0.31,0.12),_materials.dark,root)
		_box(Vector3(side*w*0.31,h*0.62,front+0.09),Vector3(w*0.15,h*0.24,0.04),_materials.window,root)
		_box(Vector3(side*w*0.31,h*0.62,front+0.13),Vector3(0.07,h*0.24,0.07),_materials.wood,root)
		_box(Vector3(side*w*0.31,h*0.62,front+0.13),Vector3(w*0.15,0.07,0.07),_materials.wood,root)
		for zz in [-depth/2, depth/2]:
			_box(Vector3(side*w/2,h*0.5+0.4,zz),Vector3(0.16,h,0.16),_materials.wood,root)
	_box(Vector3(0,h+0.37,front),Vector3(w+0.1,0.18,0.16),_materials.wood,root)
	_box(Vector3(0,h*0.52,front),Vector3(w+0.05,0.13,0.15),_materials.wood,root)
	_box(Vector3(0,0.95,front+0.07),Vector3(w*0.21,1.7,0.15),_materials.wood,root)
	_box(Vector3(0,0.23,front+0.42),Vector3(w*0.29,0.22,0.75),_materials.stone,root)
	_box(Vector3(w*0.28,h+0.9,-depth*0.28),Vector3(0.43,1.6,0.48),_materials.stone,root)

func _make_village() -> void:
	_house(-5.4, 8, 4.8, 3.0, 4.5)
	_house(6.0, 1, 5.2, 3.5, 4.5)
	_house(-7.5, -7.5, 5.8, 3.6, 5.0)
	_house(7.6, -12.0, 4.6, 3.1, 4.4)
	var x := 14.0
	var z := -20.0
	var h := ground_height(x,z)
	_cylinder(Vector3(x,h+3.2,z),2.1,1.6,6.4,10,_materials.stone)
	_cylinder(Vector3(x,h+7.65,z),2.0,0.03,2.6,10,_materials.roof)
	_box(Vector3(x,h+1.05,z+1.86),Vector3(0.95,1.85,0.15),_materials.wood)
	_windmill = Node3D.new()
	landscape.add_child(_windmill)
	_windmill.position = Vector3(x,h+5.6,z+2)
	for i in 4:
		var blade := Node3D.new()
		_windmill.add_child(blade)
		blade.rotation.z = i * PI/2 + PI/4
		_box(Vector3(0,2.1,0),Vector3(0.18,4.1,0.18),_materials.wood,blade)
		_box(Vector3(0.48,2.7,0.01),Vector3(0.85,2.8,0.13),_materials.cloth,blade)
	_box(Vector3.ZERO,Vector3(0.5,0.5,0.55),_materials.wood,_windmill)

func _tree(x: float, z: float, height: float, variant: int) -> void:
	var y := ground_height(x,z)
	_cylinder(Vector3(x,y+height*0.33,z),height*0.059,height*0.034,height*0.66,6,_materials.wood)
	if variant == 0:
		for i in 3:
			var radius := height*(0.29-i*0.045)
			_cylinder(Vector3(x,y+height*(0.60+i*0.19),z), radius,0.0,height*0.56,7,_materials.leaf if i < 2 else _materials.leaf_light)
	else:
		for i in 3:
			var canopy := SphereMesh.new()
			canopy.radius = height * 0.24
			canopy.height = height * 0.48
			canopy.radial_segments = 7
			canopy.rings = 3
			_mesh(canopy, Vector3(x+sin(i*2.09)*height*0.13,y+height*(0.66+i*0.07),z+cos(i*2.09)*height*0.13),_materials.leaf if i == 0 else _materials.leaf_light)

func _make_landscape() -> void:
	for i in 78:
		var x := _rng.randf_range(-48,48)
		var z := _rng.randf_range(-51,32)
		if abs(x) < 12.5 or (x>10 and x<19 and abs(z+20)<5):
			continue
		_tree(x,z,_rng.randf_range(3.3,6.9),i%2)
	for i in 17:
		var angle := lerpf(-PI*0.18, PI*1.18, float(i)/16.0)
		var r := _rng.randf_range(72,93)
		var x := cos(angle)*r
		var z := -sin(angle)*r
		var h := _rng.randf_range(12,31)
		var radius := _rng.randf_range(11,19)
		_cylinder(Vector3(x,h*0.42-3,z),radius,2.0,h,6,_materials.mountain)
		_cylinder(Vector3(x,h*0.88-3,z),radius*0.3,0.6,h*0.28,6,_materials.snow)
	for side in [-1.0,1.0]:
		for i in 10:
			var z := 17.0 - i*1.8
			var x: float = side*3.2
			_box(Vector3(x,ground_height(x,z)+0.45,z),Vector3(0.14,0.9,0.14),_materials.wood)
			if i < 9:
				_box(Vector3(x,ground_height(x,z)+0.58,z-0.9),Vector3(0.11,0.13,1.8),_materials.wood)

func _make_gate() -> void:
	var z := -24.0
	var x := _path_center(z)
	var y := ground_height(x,z)
	for side in [-1.0,1.0]:
		for i in 5:
			_box(Vector3(x+side*2.0,y+0.38+i*0.69,z),Vector3(0.89,0.66,1.12),_materials.stone)
		_box(Vector3(x+side*2.0,y+0.12,z),Vector3(1.3,0.25,1.45),_materials.stone)
	for i in 9:
		var theta := PI * (float(i)+0.5)/9.0
		var block := _box(Vector3(x + cos(theta)*2.0,y+3.35+sin(theta)*2.0,z),Vector3(0.78,0.75,1.1),_materials.stone)
		block.rotation.z = theta-PI/2
	var crystal := _cylinder(Vector3(x,y+5.9,z),0.34,0.0,0.8,5,_materials.portal)
	_cylinder(Vector3(x,y+5.1,z),0.0,0.34,0.8,5,_materials.portal)
	crystal.rotate_y(0.3)

func _make_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	layer.add_child(panel)
	panel.position = Vector2(24,24)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.045,0.064,0.08,0.84)
	panel_style.corner_radius_top_left = 9
	panel_style.corner_radius_top_right = 9
	panel_style.corner_radius_bottom_left = 9
	panel_style.corner_radius_bottom_right = 9
	panel_style.content_margin_left = 19
	panel_style.content_margin_right = 19
	panel_style.content_margin_top = 15
	panel_style.content_margin_bottom = 15
	panel.add_theme_stylebox_override("panel",panel_style)
	var box := VBoxContainer.new()
	panel.add_child(box)
	box.add_theme_constant_override("separation",8)
	var title := Label.new()
	title.text = "N O C T E R N A   /   LOOKDEV"
	title.add_theme_font_size_override("font_size",13)
	title.modulate = Color("#dfcaa5")
	box.add_child(title)
	current_name = Label.new()
	current_name.add_theme_font_size_override("font_size",32)
	box.add_child(current_name)
	current_mood = Label.new()
	current_mood.modulate = Color("#c4d0da")
	box.add_child(current_mood)
	var grid := GridContainer.new()
	grid.columns = 3
	box.add_child(grid)
	for i in LOOKS.size():
		var button := Button.new()
		button.text = str(i+1) + "  " + LOOKS[i].title
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(110,35)
		button.pressed.connect(select_realm.bind(i))
		grid.add_child(button)
		realm_buttons.append(button)
	retro_button = CheckButton.new()
	retro_button.text = "Extra retro artifacts"
	retro_button.focus_mode = Control.FOCUS_NONE
	retro_button.toggled.connect(renderer.set_retro_enabled)
	box.add_child(retro_button)
	var info := Label.new()
	info.text = "Native-resolution 3D • Same landscape, six looks"
	info.add_theme_font_size_override("font_size",12)
	info.modulate = Color("#a9b5bf")
	box.add_child(info)
	var controls := Label.new()
	controls.text = "Right-click: look around   •   WASD: move   •   Shift: faster   •   Esc: cursor   •   R: reset   •   F11: fullscreen"
	controls.add_theme_font_size_override("font_size",14)
	controls.add_theme_color_override("font_shadow_color", Color.BLACK)
	controls.add_theme_constant_override("shadow_offset_x",1)
	controls.add_theme_constant_override("shadow_offset_y",1)
	layer.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	controls.offset_left = 24
	controls.offset_bottom = -18
	controls.offset_top = -45

func select_realm(index: int) -> void:
	realm_index = clampi(index,0,LOOKS.size()-1)
	renderer.apply(LOOKS[realm_index])
	current_name.text = LOOKS[realm_index].title
	current_mood.text = LOOKS[realm_index].atmosphere
	for i in realm_buttons.size():
		realm_buttons[i].set_pressed_no_signal(i == realm_index)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * 0.002
		_pitch = clampf(_pitch-event.relative.y*0.002,-1.35,1.35)
		camera.rotation = Vector3(_pitch,_yaw,0)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.keycode >= KEY_1 and event.keycode <= KEY_6:
			select_realm(event.keycode - KEY_1)
		elif event.keycode == KEY_F11:
			if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			else:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif event.keycode == KEY_R:
			_yaw = 0.0
			_pitch = -0.065
			camera.position = Vector3(0,ground_height(0,28)+2.1,28)
			camera.rotation = Vector3(_pitch,_yaw,0)

func _process(delta: float) -> void:
	if _windmill:
		_windmill.rotate_z(delta*0.22)
	if not camera or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var axis := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	var direction := Basis(Vector3.UP,_yaw) * Vector3(axis.x,0,axis.y).normalized()
	var speed := SPEED * (2.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	camera.position += direction * speed * delta
	camera.position.x = clampf(camera.position.x,-49,49)
	camera.position.z = clampf(camera.position.z,-49,49)
	camera.position.y = lerpf(camera.position.y,ground_height(camera.position.x,camera.position.z)+2.1,minf(delta*10,1.0))
