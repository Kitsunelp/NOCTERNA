extends Node3D

const WEATHER := ["Clear","Rain","Storm"]
var hour := 17.0
var mode := 0
var wet := 0.0
var frozen := false
var muted := false
var sheltered := false
var realm := 0
var crossing: Array[Transform3D] = []
var town_doors: Array[Transform3D] = []
var homes: Array[Transform3D] = []
var remaining := 90.0
var lightning := 0.0
var strike_in := 3.0
var rumble_in := -1.0
var rain: CPUParticles3D
var leaves: CPUParticles3D
var flies: CPUParticles3D
var shower: AudioStreamPlayer
var thunder: AudioStreamPlayer
var clock := Label.new()
var rng := RandomNumberGenerator.new()

func setup(panel: Control) -> void:
	panel.add_child(clock)
	clock.add_theme_font_size_override("font_size",13)
	rain = _particles(780,Color("99bfdc"),Vector3(0.014,0.38,0.014),13)
	leaves = _particles(34,Color("bf7839"),Vector3(0.11,0.02,0.065),1.2)
	leaves.angular_velocity_min = 60
	leaves.angular_velocity_max = 180
	flies = _particles(45,Color("ffda76"),Vector3.ONE*0.044,0.32)
	shower = _noise(false)
	thunder = _noise(true)
	shower.volume_db = -70

func _particles(count: int, color: Color, size: Vector3, speed: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = count
	p.lifetime = minf(8,11/speed)
	p.local_coords = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(10,1,10)
	p.position.y = 1.4 if speed < 1 else 6.0
	p.direction = Vector3(0.08,-1,0) if speed > 2 else Vector3(1,-1,0)
	p.spread = 150 if speed < 1 else 4
	p.initial_velocity_min = speed
	p.initial_velocity_max = speed*1.18
	p.gravity = Vector3.ZERO
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := BoxMesh.new()
	mesh.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	if speed < 1:
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = paint
	p.mesh = mesh
	add_child(p)
	return p

# Synthesize two short noise buffers once, without audio downloads.
func _noise(low: bool) -> AudioStreamPlayer:
	var data := PackedByteArray()
	var count := 48000
	data.resize(count*2)
	var filtered := 0.0
	for i in count:
		var t := float(i)/count
		filtered = lerpf(filtered,rng.randf_range(-1,1),0.028 if low else 0.65)
		var gain := minf(1,t*42)*pow(1-t,2)*5 if low else 0.55
		data.encode_s16(i*2,int(clampf(filtered*gain,-1,1)*32000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 16000
	wav.data = data
	if not low:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = count
	var audio := AudioStreamPlayer.new()
	audio.stream = wav
	add_child(audio)
	return audio

func change_weather() -> void:
	mode = (mode+1)%3
	remaining = [120.0,75.0,45.0][mode]
	strike_in = 3
	rumble_in = -1
	lightning = 0

func tick(dt: float, point: Vector3, renderer: NocternaRealmRenderer) -> void:
	if not frozen:
		hour = fposmod(hour+dt/30,24)
		remaining -= dt
		if remaining <= 0:
			change_weather()
	position = point
	sheltered = (absf(point.x+9)<2.7 and absf(point.z+4)<4.1) or (absf(point.x-10)<2.7 and absf(point.z+5)<3.1)
	if realm != 0:
		sheltered = false
		for inverse in homes:
			var local := inverse*point
			if absf(local.x)<3.5 and absf(local.z)<3:
				sheltered = true
				break
	for inverse in (crossing if absf(point.x)<50 and absf(point.z-80)<32 else town_doors):
		var local := inverse*point
		if absf(local.x)<3.5 and absf(local.z)<3:
			sheltered = true
			break
	wet = move_toward(wet,[0.0,0.62,1.0][mode],dt*0.35)
	var altitude := sin((hour-6)*PI/12)
	var day := smoothstep(-0.18,0.24,altitude)
	rain.visible = not sheltered and wet>0.1
	leaves.visible = realm in [0,1,2] and not sheltered and wet<0.4 and day>0.4
	flies.visible = not sheltered and day<0.45 and wet<0.25
	if wet > 0 and not muted and not shower.playing:
		shower.play()
	elif (wet == 0 or muted) and shower.playing:
		shower.stop()
	shower.volume_db = linear_to_db(maxf(0.0001,wet*(0.07 if sheltered else 0.25))) if not muted else -80
	thunder.volume_db = -80 if muted else (-22 if sheltered else -12)
	lightning = move_toward(lightning,0,dt*2)
	if mode == 2:
		strike_in -= dt
		if strike_in <= 0:
			lightning = 0.6
			strike_in = rng.randf_range(9,18)
			rumble_in = 1.4
		if rumble_in > 0:
			rumble_in -= dt
			if rumble_in <= 0 and not muted:
				thunder.play()
	clock.text = "%02d:%02d  %s%s   T time   Y weather" % [int(hour),int(hour*60)%60,WEATHER[mode],"  II" if frozen else ""]
	renderer.set_climate(hour,day,wet,lightning)

func _exit_tree() -> void:
	if shower:
		shower.stop()
	if thunder:
		thunder.stop()
