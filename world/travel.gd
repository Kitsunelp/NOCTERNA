extends Control
## Schematic route map. World-space positions are projected on the same scale.
const MAP = preload("res://world/atlas.gd")
const GOLD := Color("edc483")
const PAPER := Color("fff0ce")
const MOSS := Color("82d7bd")
var demo
var previous_mode := Input.MOUSE_MODE_VISIBLE
var hover := -2
var font: Font
var hits: Array[Rect2] = []

func setup(scene) -> void:
	demo = scene
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	font = ThemeDB.fallback_font
	hide()

func toggle() -> void:
	if visible:
		hide()
		Input.mouse_mode = previous_mode
	else:
		previous_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hover = -2
		show()
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		hover = -2
		for i in hits.size():
			if hits[i].has_point(event.position):
				hover = i
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if hover>=0 else CURSOR_ARROW
		queue_redraw()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and hover>=0:
		var site := hover
		toggle()
		if site==6:
			demo._reset_player()
		else:
			demo.visit(site)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		accept_event()

func _label(where: Vector2, msg: String, px: int, tint: Color) -> void:
	draw_string(font,where,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

func _draw() -> void:
	if not visible:
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color("0b1119f6"))
	var k := minf(size.x/1140.0,size.y/670.0)
	var base := (size-Vector2(1140,670)*k)/2
	draw_set_transform(base,0,Vector2.ONE*k)
	var realm: int = demo.realm_index
	var pos := Vector2(demo.player.position.x,demo.player.position.z)
	var center := Vector2(322,329)
	var scale_map := 0.29
	draw_rect(Rect2(31,38,582,582),Color("15282c"))
	for i in range(-5,6):
		draw_line(center+Vector2(-290,i*58),center+Vector2(290,i*58),Color("234046"))
		draw_line(center+Vector2(i*58,-290),center+Vector2(i*58,290),Color("234046"))
	for i in range(-1000,1000,25):
		if realm==0:
			draw_line(center+Vector2(i,demo.terrain.river(i))*scale_map,center+Vector2(i+25,demo.terrain.river(i+25))*scale_map,Color("417da4"),4,true)
		draw_line(center+Vector2(demo.terrain.road(i),i)*scale_map,center+Vector2(demo.terrain.road(i+25),i+25)*scale_map,GOLD,1.8,true)
	for side in [-1,1]:
		for a in range(0,720,8):
			var x: int = side*a
			var end_x: int = side*(a+8)
			draw_line(center+Vector2(x,MAP.pass_z(side*maxi(a,1)))*scale_map,center+Vector2(end_x,MAP.pass_z(end_x))*scale_map,GOLD,2,true)
	for i in range(-560,560,10):
		draw_line(center+Vector2(i,MAP.crossroad(i))*scale_map,center+Vector2(i+10,MAP.crossroad(i+10))*scale_map,GOLD,2,true)
	draw_rect(Rect2(31,38,582,582),Color("647776"),false,1)
	_label(Vector2(52,76),"N  ↑",18,GOLD)
	_label(Vector2(49,599),"200 m per square",14,PAPER)
	_label(Vector2(659,67),"N O C T E R N A     /     R O A D   A T L A S",15,GOLD)
	_label(Vector2(657,114),demo.LOOKS[realm].title,37,PAPER)
	hits.clear()
	for i in 7:
		var dest: Vector2 = MAP.SITES[i] if i<6 else Vector2.ZERO
		var spot := center+dest*scale_map
		var title: String = MAP.TITLES[realm][i] if i<6 else MAP.HOME[realm]
		var line: String = MAP.TYPES[i] if i<6 else "Starting settlement"
		var key: String = ["I","L","K","J","U","O","R"][i]
		var rect := Rect2(659,127+i*64,439,59)
		hits.append(Rect2(base+rect.position*k,rect.size*k))
		var ink := GOLD if i==hover else PAPER
		draw_rect(rect,Color("37413c") if i==hover else Color("192730"))
		draw_rect(Rect2(rect.position,Vector2(3,59)),ink)
		_label(rect.position+Vector2(19,24),title,21,ink)
		_label(rect.position+Vector2(19,47),line+"   /   "+str(roundi(pos.distance_to(dest)))+" m",15,Color("b8c6c6"))
		_label(rect.position+Vector2(391,35),"["+key+"]",17,GOLD)
		draw_circle(spot,10,GOLD)
		draw_circle(spot,6,Color("132126"))
		var label_at := spot+Vector2(14,-13)
		if i==1:
			label_at = spot+Vector2(-font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x/2,32)
		if i==4:
			label_at = spot+Vector2(-55,-16)
		if i==3:
			label_at = spot+Vector2(-82,-16)
		_label(label_at,title,15,ink)
	for i in 2:
		var pin: Vector2 = center + MAP.RELICS[i]*scale_map
		draw_arc(pin,7,0,TAU,16,MOSS,2,true)
		var name_text: String = MAP.RUINS[realm][i]
		_label(pin+Vector2(-font.get_string_size(name_text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x/2,25),name_text,14,MOSS)
	if realm==0:
		var waterfall := center+MAP.basin()*scale_map
		draw_circle(waterfall,5,Color("71dcff"))
		_label(waterfall+Vector2(-45,-12),"Veilwater [B]",14,PAPER)
	var grove := center+Vector2(360,MAP.pass_z(360))*scale_map
	draw_circle(grove,4,MOSS)
	_label(grove+Vector2(-42,27),"Old Gate [H]",14,MOSS)
	draw_circle(center+Vector2(0,80)*scale_map,4,PAPER)
	_label(center+Vector2(-94,18),"Crossroads",13,PAPER)
	var here := center+pos*scale_map
	var forward := Vector2.UP.rotated(-demo.player.rotation.y)
	draw_circle(here,7,MOSS)
	draw_line(here,here+forward*18,MOSS,3,true)
	_label(Vector2(660,599),"Choose a town or press its key to travel.",17,PAPER)
	_label(Vector2(660,619),"Tab / Esc   Close       •       Arrow   You    •    Circles   Ruins",15,MOSS)
