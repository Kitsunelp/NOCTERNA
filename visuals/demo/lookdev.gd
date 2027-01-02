extends Node3D

const LOOKS: Array[Resource] = [
	preload("res://visuals/presets/verdant.tres"),
	preload("res://visuals/presets/umbral.tres"),
	preload("res://visuals/presets/somnari.tres"),
	preload("res://visuals/presets/celestial.tres"),
	preload("res://visuals/presets/silent.tres"),
	preload("res://visuals/presets/abyssal.tres")
]
const SETTLEMENTS = preload("res://world/settlements.gd")
const MAP = preload("res://world/atlas.gd")
var town
var atlas := preload("res://world/travel.gd").new()
var terrain: Node3D
var info := Label.new()
var renderer: NocternaRealmRenderer
var camera: Camera3D
var realm_index := -1
var current_name: Label
var current_mood: Label
var retro_button: CheckButton
var realm_buttons: Array[Button] = []
var landscape: Node3D
var _materials: Dictionary = {}
var climate := preload("res://world/climate.gd").new()
var player = preload("res://player/player.tscn").instantiate()
var layer := CanvasLayer.new()
var fps := Label.new()
var spray_surface: ShaderMaterial
var realm_stone: ShaderMaterial
var river_surface: ShaderMaterial
var _windmill: Node3D

func _ready() -> void:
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
	add_child(player)
	camera = player.eyes
	_make_hud()
	var map_layer := CanvasLayer.new()
	map_layer.layer = 6
	add_child(map_layer)
	map_layer.add_child(atlas)
	atlas.setup(self)
	select_realm(0)

func ground_height(x: float, z: float) -> float:
	return terrain.height_at(x,z)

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
	var pigment = preload("res://visuals/pigment.gd")
	var ashlar := ShaderMaterial.new()
	ashlar.shader = preload("res://visuals/shaders/ashlar.gdshader")
	ashlar.set_shader_parameter("blocks",pigment.make("stone"))
	_materials.ashlar = ashlar
	var shale := ShaderMaterial.new()
	shale.shader = preload("res://visuals/shaders/shale.gdshader")
	shale.set_shader_parameter("stone",pigment.make("ground"))
	_materials.shale = shale
	_materials.bark = renderer.surface(pigment.make("bark"),Color.WHITE,&"architecture",Vector2(1,2))
	_materials.grass = renderer.surface(pigment.make("ground"), Color.WHITE, &"terrain", Vector2(24,24))
	_materials.grass.set_shader_parameter("meadow", true)
	_materials.grass.set_shader_parameter("pavers",ashlar.get_shader_parameter("blocks"))
	_materials.wood = renderer.surface(_texture(Color("#35271f"), Color("#8b6847"), "wood"), Color.WHITE)
	_materials.wall = renderer.surface(_texture(Color("#897762"), Color("#c6ac89"), "plaster"), Color.WHITE)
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

func _path_center(z: float) -> float:
	return terrain.road(z)

func _house(x: float, z: float, w: float, h: float, depth: float) -> void:
	var root := Node3D.new()
	landscape.add_child(root)
	root.position = Vector3(x, ground_height(x,z) - 0.15, z)
	_solid(root.position + Vector3.UP * h * 0.5, Vector3(w+0.12,h+0.8,depth+0.12))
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
	_box(Vector3(w*0.28,h+1.55,-depth*0.28),Vector3(0.55,2.3,0.55),_materials.stone,root)

	var stack := Vector3(w*0.28,h+2.76,-depth*0.28)
	_box(stack,Vector3(0.74,0.17,0.74),_materials.stone,root)
	_smoke(root,stack)
	for side in [-1,1]:
		var beam := _box(Vector3(side*w*0.5,h*0.5+0.4,0),Vector3(0.14,0.17,depth*0.95),_materials.wood,root)
		beam.rotation.x = 0.49*side
		_box(Vector3(side*w*0.5,h+0.34,0),Vector3(0.19,0.22,depth+0.32),_materials.wood,root)
		_box(Vector3(side*w*0.31,h*0.48,front+0.19),Vector3(w*0.23,0.13,0.34),_materials.wood,root)
	_box(Vector3(0,h*0.58+0.25,front+0.39),Vector3(w*0.38,0.16,0.95),_materials.roof,root).rotation.x = 0.19

func _smoke(parent: Node3D, stack: Vector3) -> void:
	var smoke := CPUParticles3D.new()
	smoke.amount = 9
	smoke.lifetime = 4.5
	smoke.preprocess = 2.0
	smoke.direction = Vector3(0.36,1,0)
	smoke.spread = 11
	smoke.initial_velocity_min = 0.85
	smoke.initial_velocity_max = 1.15
	smoke.gravity = Vector3(0.15,0,0.03)
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.visibility_range_end = 80
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0,0.24,1.0])
	ramp.colors = PackedColorArray([Color(0.7,0.66,0.64,0),Color(0.72,0.67,0.64,0.27),Color(0.86,0.82,0.78,0)])
	smoke.color_ramp = ramp
	var size := Curve.new()
	size.add_point(Vector2(0,0.18))
	size.add_point(Vector2(1,1))
	smoke.scale_amount_curve = size
	var puff := SphereMesh.new()
	puff.radial_segments = 6
	puff.rings = 3
	var haze := StandardMaterial3D.new()
	haze.vertex_color_use_as_albedo = true
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = haze
	smoke.mesh = puff
	parent.add_child(smoke)
	smoke.position = stack

func _make_village() -> void:
	_house(-5.4, 8, 4.8, 3.0, 4.5)
	_house(6.0, 1, 5.2, 3.5, 4.5)
	preload("res://world/village.gd").new().build(self,_materials)
	_house(7.6, -12.0, 4.6, 3.1, 4.4)
	var x := 14.0
	var z := -20.0
	var h := ground_height(x,z)
	_cylinder(Vector3(x,h+3.2,z),2.1,1.6,6.4,10,_materials.stone).create_convex_collision()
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

func _make_landscape() -> void:
	for side in [-1.0,1.0]:
		for i in 10:
			var z := 17.0 - i*1.8
			var x: float = side*3.2
			_solid(Vector3(x,ground_height(x,z)+0.35,z-0.9 if i < 9 else z),Vector3(0.15,1.1,1.8 if i < 9 else 0.15))
			_box(Vector3(x,ground_height(x,z)+0.45,z),Vector3(0.14,0.9,0.14),_materials.wood)
			if i < 9:
				_box(Vector3(x,ground_height(x,z)+0.58,z-0.9),Vector3(0.11,0.13,1.8),_materials.wood)

func _make_gate() -> void:
	var z := -24.0
	var x := _path_center(z)
	var y := ground_height(x,z)
	for side in [-1.0,1.0]:
		_solid(Vector3(x+side*2.0,y+1.6,z),Vector3(0.95,3.8,1.12))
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
	var stats := CanvasLayer.new()
	add_child(stats)
	stats.add_child(fps)
	fps.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	fps.position += Vector2(-105,16)
	fps.add_theme_color_override("font_shadow_color",Color.BLACK)
	fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps.hide()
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
	title.text = "N O C T E R N A   /   REALMS"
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

	info.add_theme_font_size_override("font_size",12)
	info.modulate = Color("#a9b5bf")
	box.add_child(info)
	var route_hint := Label.new()
	route_hint.text = "Tab   Road atlas   •   I J K L U O   Towns"
	route_hint.add_theme_font_size_override("font_size",13)
	route_hint.modulate = Color("edc483")
	box.add_child(route_hint)
	add_child(climate)
	climate.setup(box)
	var controls := Label.new()
	controls.text = "Right-click: look around   •   WASD: move   •   Shift: sprint   •   Space: jump   •   Esc: cursor   •   R: reset   •   F1: HUD   •   F3: FPS   •   F11: fullscreen"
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
	var next := clampi(index,0,LOOKS.size()-1)
	if next != realm_index:
		realm_index = next
		_swap_world()
	renderer.apply(LOOKS[realm_index])
	current_name.text = LOOKS[realm_index].title
	current_mood.text = LOOKS[realm_index].atmosphere
	for i in realm_buttons.size():
		realm_buttons[i].set_pressed_no_signal(i == realm_index)

func _swap_world() -> void:
	# Detach now so old colliders cannot overlap the new arrival point.
	town = null
	climate.town_doors.clear()
	_windmill = null
	for old in [terrain,landscape]:
		if is_instance_valid(old):
			remove_child(old)
			old.queue_free()
	landscape = Node3D.new()
	landscape.name = LOOKS[realm_index].title
	add_child(landscape)
	if realm_index == 0:
		terrain = preload("res://world/verdant.gd").new()
		add_child(terrain)
		_setup_world()
		_make_village()
		_make_landscape()
		_make_gate()
		info.text = "7 Bridge   8 Tower   9 Ruins   B Falls   H Grove"
	else:
		terrain = preload("res://world/realm_land.gd").new()
		add_child(terrain)
		terrain.setup(_materials)
		SETTLEMENTS.new().build(self,realm_index)
		for side in [-1,1]:
			_solid(Vector3(side*1000,0,0),Vector3(1,300,2002))
			_solid(Vector3(0,0,side*1000),Vector3(2002,300,1))
		info.text = SETTLEMENTS.NAMES[realm_index]+"    •    R Arrival"
	realm_stone = _materials.ashlar.duplicate()
	if realm_index:
		realm_stone.set_shader_parameter("limestone",terrain.palette.wall.albedo_color.lerp(Color.WHITE,0.52))
	var crossing := preload("res://world/city.gd").new()
	crossing.construct(self,6)
	crossing.relics(self)
	crossing.passes(self)
	if realm_index==0:
		crossing.cascade(self)
	climate.crossing.clear()
	for door in crossing.doors:
		climate.crossing.append(door.affine_inverse())
	climate.realm = realm_index
	climate.homes.clear()
	for child in landscape.get_children():
		if child is Marker3D:
			climate.homes.append(child.transform.affine_inverse())
	_reset_player()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB or (atlas.visible and event.keycode==KEY_ESCAPE):
			atlas.toggle()
			get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var hotkey := [KEY_I,KEY_L,KEY_K,KEY_J,KEY_U,KEY_O,KEY_R].find(event.keycode)
		if hotkey>=0:
			if atlas.visible:
				atlas.toggle()
			if hotkey==6:
				_reset_player()
			else:
				visit(hotkey)
			return
	if atlas.visible:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.keycode >= KEY_1 and event.keycode <= KEY_6:
			select_realm(event.keycode - KEY_1)
		elif event.keycode == KEY_T:
			climate.hour = fposmod(6*(floorf(climate.hour/6)+1),24)
		elif event.keycode == KEY_Y:
			climate.change_weather()
		elif event.keycode == KEY_P:
			climate.frozen = not climate.frozen
		elif event.keycode == KEY_M:
			climate.muted = not climate.muted
		elif event.keycode == KEY_F1:
			layer.visible = not layer.visible
		elif event.keycode == KEY_F3:
			fps.visible = not fps.visible
		elif event.keycode == KEY_F11:
			if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			else:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif event.keycode == KEY_H:
			var z := MAP.pass_z(343)
			var dest := Vector3(343,ground_height(343,z)+0.3,z)
			_update_town(dest)
			terrain.update_center(dest)
			player.reset_at(dest)
			player.rotation.y = -PI/2-atan((MAP.pass_z(360)-z)/17)
		elif event.keycode == KEY_B and realm_index==0:
			var p := MAP.basin()
			var dest := Vector3(p.x,11.3,p.y+21)
			_update_town(dest)
			terrain.update_center(dest)
			player.reset_at(dest)
			player.rotation.y = 0
		elif event.keycode == KEY_7 and realm_index == 0:
			_travel(-91)
		elif event.keycode == KEY_8 and realm_index == 0:
			_travel(-182)
		elif event.keycode == KEY_9 and realm_index == 0:
			_travel(-700)


func _process(delta: float) -> void:
	if fps.visible:
		fps.text = "%d FPS" % Engine.get_frames_per_second()
	_update_town(player.position)
	terrain.stream_async(player.position)
	climate.tick(delta,player.position,renderer)
	realm_stone.set_shader_parameter("wet",climate.wet)
	_materials.ashlar.set_shader_parameter("wet",climate.wet)
	_materials.grass.set_shader_parameter("wet",climate.wet)
	if realm_index:
		terrain.ground_material.set_shader_parameter("wet",climate.wet)
	# Local mist stays around the grove, leaving views over the valley open.
	var p: Vector3 = player.position
	var fog_weight := 1.0-smoothstep(24,78,Vector2(absf(p.x)-360,p.z-MAP.pass_z(p.x)).length())
	if fog_weight>0:
		renderer.grove_light(fog_weight,realm_index,climate.hour)
	if realm_index==0 and river_surface:
		var day := smoothstep(-0.18,0.24,sin((climate.hour-6)*PI/12))
		river_surface.set_shader_parameter("night",1.0-day)
		spray_surface.set_shader_parameter("daylight",day if climate.mode==0 else 0.0)
	if _windmill:
		_windmill.rotate_z(delta*0.22)

func _update_town(point: Vector3) -> void:
	if town != null:
		if point.distance_to(town.root.position)<335:
			return
		landscape.remove_child(town.root)
		town.root.queue_free()
		town = null
		climate.town_doors.clear()
	for i in MAP.SITES.size():
		if point.distance_to(MAP.position_of(i))<307:
			town = preload("res://world/city.gd").new()
			town.construct(self,i)
			for door in town.doors:
				climate.town_doors.append(door.affine_inverse())
			return

func visit(index: int) -> void:
	var dest := MAP.entrance(index)
	_update_town(dest)
	terrain.update_center(dest)
	player.reset_at(dest)
	player.rotation.y = MAP.YAW[index]

func _reset_player() -> void:
	_travel(28)

func _solid(center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	landscape.add_child(body)
	body.position = center
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)

func _travel(z: float) -> void:
	var x := _path_center(z)
	var dest := Vector3(x,ground_height(x,z)+0.32,z)
	_update_town(dest)
	terrain.update_center(dest)
	player.reset_at(dest)

func _setup_world() -> void:
	var wood = preload("res://visuals/woodland.gd")
	_materials.oak = wood.material("oak",Color("7e9d5e"))
	_materials.pine = wood.material("fir",Color("537b62"))
	_materials.bush = wood.material("oak",Color("86974a"))
	_materials.trunk = _materials.bark
	_materials.rock = _materials.shale
	_materials.crown = wood.material("oak",Color("a7ad5d"))
	var tuft := ShaderMaterial.new()
	tuft.shader = preload("res://world/grass.gdshader")
	_materials.tuft = tuft
	_materials.reed = tuft
	var flower := StandardMaterial3D.new()
	flower.albedo_color = Color("#ffcf78")
	_materials.flower = flower
	terrain.setup(_materials)
	for side in [-1,1]:
		_solid(Vector3(side*1000,60,0),Vector3(1,240,2002))
		_solid(Vector3(0,60,side*1000),Vector3(2002,240,1))
	_river_crossing()
	_landmarks()

func _river_crossing() -> void:
	var water := ShaderMaterial.new()
	river_surface = water
	water.shader = preload("res://world/river.gdshader")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-1000,1000,2):
		for v in [Vector2(x,-8),Vector2(x+2,-8),Vector2(x+2,8),Vector2(x,-8),Vector2(x+2,8),Vector2(x,8)]:
			st.set_normal(Vector3.UP)
			st.set_uv(v)
			st.add_vertex(Vector3(v.x,-0.32,terrain.river(v.x)+v.y))
	_mesh(st.commit(),Vector3.ZERO,water)
	# Flat collision surface with short coping stones on both sides.
	_box(Vector3(0,-0.14,-110),Vector3(4.6,0.36,20),_materials.ashlar)
	_solid(Vector3(0,-0.05,-110),Vector3(4.6,0.18,20))
	for side in [-1,1]:
		var x: float = side*2.12
		_box(Vector3(x,0.26,-110),Vector3(0.46,1.16,20.25),_materials.ashlar)
		_solid(Vector3(x,0.43,-110),Vector3(0.5,0.95,20.25))
		for i in 14:
			_box(Vector3(x,0.88,-119.36+1.44*i),Vector3(0.54,0.13,1.41),_materials.ashlar)
		for z in [-119.6,-100.4]:
			_box(Vector3(x,0.65,z),Vector3(0.78,1.94,0.78),_materials.ashlar)
			_box(Vector3(x,1.66,z),Vector3(0.93,0.18,0.93),_materials.ashlar)
			_box(Vector3(x,2.08,z),Vector3(0.4,0.7,0.4),_materials.window)
			_cylinder(Vector3(x,2.58,z),0.52,0.08,0.34,4,_materials.dark)
			for post in [-1,1]:
				_box(Vector3(x+post*0.21,2.08,z),Vector3(0.045,0.74,0.46),_materials.dark)
			var lamp := OmniLight3D.new()
			lamp.light_color = Color("ffc37a")
			lamp.light_energy = 1.9
			lamp.omni_range = 6
			lamp.distance_fade_enabled = true
			lamp.distance_fade_begin = 27
			lamp.distance_fade_length = 10
			landscape.add_child(lamp)
			lamp.position = Vector3(x,2.08,z)
		for i in 7:
			var z := -98.0+i*2.4
			var edge: float = side*3.25
			var y := ground_height(edge,z)
			_box(Vector3(edge,y+0.4,z),Vector3(0.16,1.32,0.16),_materials.bark)
			if i<6:
				for height in [0.36,0.82]:
					var dy := ground_height(edge,z+2.4)-y
					_box(Vector3(edge,y+height+dy*0.5,z+1.2),Vector3(0.12,0.13,2.44),_materials.wood).rotation.x = -atan(dy/2.4)
		_solid(Vector3(side*3.25,0.48,-90.8),Vector3(0.18,1.1,14.56))

func _landmarks() -> void:
	var tower := Vector3(24,ground_height(24,-204),-204)
	_cylinder(tower+Vector3.UP*6,4,3.25,16,10,_materials.ashlar).create_convex_collision()
	_cylinder(tower+Vector3.UP*14,4.3,4.3,1,10,_materials.wood)
	for i in 10:
		var radial := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/10)
		_box(tower+radial*3.8+Vector3.UP*15,Vector3(1.2,1.3,1.2),_materials.stone)
		_box(tower+radial*3.48+Vector3.UP*10,Vector3(0.55,2,0.55),_materials.dark)
	for i in 12:
		if i == 3 or i == 9:
			continue # Keep the two road crossings clear.
		var point := Vector3(-60,0,-720)+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)*11
		point.y = ground_height(point.x,point.z)
		var h := 4.0+float(i*7%9)
		var pillar := _box(point+Vector3.UP*(h/2-1),Vector3(1.8,h,1.8),_materials.stone)
		pillar.rotation.y = i*TAU/12
		pillar.create_trimesh_collision()
		_box(point+Vector3.UP*(h-1),Vector3(2.3,0.6,2.3),_materials.stone)
	# A shallow grotto of overlapping basalt slabs, open on the south side.
	var cave := Vector3(-26,ground_height(-26,-310),-310)
	for i in 9:
		var angle := i*PI/8.0
		var offset := Vector3(5*cos(angle),0,-6*sin(angle))
		var rock := _box(cave+offset,Vector3(3.6,10,3.6),_materials.mountain)
		rock.rotation = Vector3(0.1,angle,0.12*sin(i))
		rock.create_trimesh_collision()
	var cap := _box(cave+Vector3(0,5,-2),Vector3(13,2.6,10),_materials.mountain)
	cap.rotation.z = 0.08
	cap.create_trimesh_collision()
	_cylinder(cave+Vector3(0,1,-3),0.65,0,3,5,_materials.portal)
