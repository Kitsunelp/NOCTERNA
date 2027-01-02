extends Node
class_name NocternaRealmRenderer
## Applies a realm look to a WorldEnvironment, DirectionalLight3D and registered materials.

const SURFACE = preload("res://visuals/shaders/retro_surface.gdshader")
const SKY_SHADER = preload("res://visuals/shaders/realm_sky.gdshader")

var active_look: NocternaRealmLook
var _materials: Array[ShaderMaterial] = []
var _groups: Array[StringName] = []
var _sky_material: ShaderMaterial
var retro_enabled: bool = false
var _world: WorldEnvironment
var _sun: DirectionalLight3D

func setup(world: WorldEnvironment, sun: DirectionalLight3D) -> void:
	_world = world
	_sun = sun
	_sky_material = ShaderMaterial.new()
	_sky_material.shader = SKY_SHADER
	var sky := Sky.new()
	sky.sky_material = _sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	var env := Environment.new() if world.environment == null else world.environment.duplicate() as Environment
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_light_energy = 1.0
	world.environment = env

func surface(texture: Texture2D, color: Color = Color.WHITE, group: StringName = &"architecture", tile: Vector2 = Vector2.ONE) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE
	mat.set_shader_parameter("paint", texture)
	mat.set_shader_parameter("base_color", color)
	mat.set_shader_parameter("tile", tile)
	_materials.append(mat)
	_groups.append(group)
	_apply_surface(mat, group)
	return mat

func apply(look: NocternaRealmLook) -> void:
	assert(_world != null and _sun != null, "Call setup() first.")
	active_look = look
	var env := _world.environment
	env.ambient_light_color = look.ambient_color
	env.ambient_light_energy = look.ambient_energy
	env.fog_light_color = look.fog_color
	env.fog_density = look.fog_density
	env.fog_sky_affect = 0.0
	_sun.light_color = look.key_color
	_sun.light_energy = look.key_energy
	_sun.rotation_degrees = look.light_rotation
	_sky_material.set_shader_parameter("zenith", look.zenith)
	_sky_material.set_shader_parameter("horizon", look.horizon)
	_sky_material.set_shader_parameter("nadir", look.nadir)
	_sky_material.set_shader_parameter("sun_tint", look.sun_color)
	_sky_material.set_shader_parameter("sun_direction", _sun.global_transform.basis.z.normalized())
	_sky_material.set_shader_parameter("star_strength", look.stars)
	_sky_material.set_shader_parameter("aurora_strength", look.aurora)
	for i in _materials.size():
		_apply_surface(_materials[i], _groups[i])

func set_retro_enabled(enabled: bool) -> void:
	retro_enabled = enabled
	for i in _materials.size():
		_apply_surface(_materials[i], _groups[i])

func _apply_surface(mat: ShaderMaterial, group: StringName) -> void:
	mat.set_shader_parameter("snap_amount", 0.25 if retro_enabled else 0.0)
	mat.set_shader_parameter("color_steps", 24.0 if retro_enabled else 0.0)
	var tint := Color.WHITE
	if active_look:
		match group:
			&"terrain": tint = active_look.terrain_tint
			&"foliage": tint = active_look.foliage_tint
			_: tint = active_look.architecture_tint
	mat.set_shader_parameter("realm_tint", tint)
	mat.set_shader_parameter("realm_mix", 0.65 if group != &"architecture" else 0.25)

func registered_material_count() -> int:
	return _materials.size()

func _realm_slot(title: String) -> int:
	return maxi(0,["Verdant","Umbral","Somnari","Celestial","Silent","Abyssal"].find(title))

func set_climate(hour: float, day: float, wet: float, flash: float) -> void:
	var look := active_look
	var env := _world.environment
	var overcast := Color("67778a")
	var slot := _realm_slot(look.title)
	var night := Color(["283565","285043","892e7c","30477b","49405c","122d49"][slot])
	var dusk := Color(["101544","111b22","281464","171d52","211935","060e29"][slot])
	_sky_material.set_shader_parameter("night_fall",1-day)
	var noon := smoothstep(0.26,1.0,sin((hour-6)*PI/12))
	var horizon := look.horizon.lerp(look.zenith,0.48*noon).lerp(overcast,wet*0.84)
	_sky_material.set_shader_parameter("horizon",night.lerp(horizon,day).lightened(flash))
	_sky_material.set_shader_parameter("zenith",dusk.lerp(look.zenith.lerp(overcast,wet*0.8),day).lightened(flash))
	_sky_material.set_shader_parameter("star_strength",maxf(look.stars,1-day)*(1-wet))
	_sky_material.set_shader_parameter("sun_tint",night.lerp(look.sun_color,day).lerp(overcast,wet))
	_sky_material.set_shader_parameter("storm",wet)
	_sun.rotation_degrees = Vector3(-maxf(4,sin((hour-6)*PI/12)*74),look.light_rotation.y+(hour-17)*15,0)
	_sky_material.set_shader_parameter("sun_direction",_sun.global_transform.basis.z.normalized())
	_sun.light_energy = look.key_energy*day*(1-0.86*wet)
	_sun.light_color = look.key_color.lerp(Color.WHITE,noon*0.55)
	env.ambient_light_color = Color("879bd4").lerp(look.ambient_color,day)
	env.ambient_light_energy = lerpf(0.46,look.ambient_energy,day)+flash
	env.fog_light_color = night.lerp(look.fog_color.lerp(overcast,wet).lerp(horizon,0.37*noon),day).lightened(flash)
	env.fog_density = look.fog_density*(1+wet*1.3+0.35*(1-day))
	env.fog_height = 3.5
	env.fog_height_density = 0.045 if slot in [0,1,4] else 0.018

func grove_light(amount: float,realm: int,hour: float) -> void:
	var env := _world.environment
	var day := smoothstep(-0.18,0.24,sin((hour-6)*PI/12))
	var sunlight := Color(["e2cb93","84aa88","f3a4c1","fff0cd","aaaabc","4b887f"][realm])
	var midnight := Color(["234377","27644e","603377","4c5f99","443753","17625e"][realm])
	env.fog_light_color = env.fog_light_color.lerp(midnight.lerp(sunlight,day),amount*0.56)
	env.fog_density += amount*0.011
	env.fog_height = lerpf(env.fog_height,15.0,amount)
	env.ambient_light_energy *= 1.0-amount*0.16
