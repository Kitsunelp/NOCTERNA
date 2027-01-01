extends RefCounted
## X east, Z south. Towns share a road network. Local +Z is the main entrance.
const SITES := [Vector2(0,-480),Vector2(480,80),Vector2(0,480),Vector2(-480,80)]
const TYPES := ["Walled capital","Ring market","Farm country","Canal ward"]
const TITLES := [
	["Crownmere","Bellfair","Barley Cross","Millwater"],
	["Vesperhold","Cinder Exchange","Thornfield","Black Quay"],
	["Moon Stair","Paper Garden","Plum Terrace","Mirror Run"],
	["Helion","The Orrery","Laurel Fields","Glasswater"],
	["Winterfast","Hearthring","Pale Acres","Rimehaven"],
	["The Carapace","Molt Basin","Spore Orchard","Veinmouth"]
]
const YAW := [0.0,-PI/2,PI,PI/2]
const GATE := [98.0,86.0,80.0,86.0]
const HOME := ["Verdant Village","Belfry Row","Lantern Reach","The Sun Court","Frosthaven","The Hollow Choir"]

static func position_of(i: int) -> Vector3:
	var p: Vector2 = SITES[i]
	return Vector3(p.x,0,p.y)

static func entrance(i: int) -> Vector3:
	return position_of(i)+Vector3.BACK.rotated(Vector3.UP,YAW[i])*GATE[i]+Vector3.UP*0.3

static func district(x: float,z: float) -> int:
	if absf(x)<190 and absf(absf(z)-480)<190:
		return 0 if z<0 else 2
	if absf(z-80)<190 and absf(absf(x)-480)<190:
		return 1 if x>0 else 3
	return -1

static func west_depth(x: float,z: float) -> float:
	# Western town local coordinates. Two channels crossed by three bridges each.
	var bank := absf(absf(z-80)-20)
	var bridge := minf(absf(x+480),absf(absf(x+480)-44))
	return -1.18*(1-smoothstep(2,4,bank))*(1-smoothstep(63,68,absf(x+480)))*smoothstep(2,4,bridge)

static func grade(x: float,z: float,y: float) -> float:
	var ruin := ruin_site(x,z)
	if ruin>=0:
		var distance_to_ruin: float = RELICS[ruin].distance_to(Vector2(x,z))
		if distance_to_ruin<85:
			return lerpf(12.0 if ruin==0 else 4.0,y,smoothstep(29,85,distance_to_ruin))
	if absf(x)<160 and absf(z-80)<116:
		return y*smoothstep(0,1,maxf((absf(x)-47)/113,(absf(z-80)-30)/86))
	var i := district(x,z)
	if i<0:
		return y
	var p: Vector2 = SITES[i]
	var d := maxf(absf(x-p.x),absf(z-p.y))
	return lerpf(west_depth(x,z) if i==3 else 0.0,y,smoothstep(106,188,d))

static func crossroad(x: float) -> float:
	var a := absf(x)
	return 80+smoothstep(48,140,a)*(1-smoothstep(240,365,a))*(14*sin(x/57)+6*sin(x/24))

static func clear_plot(x: float,z: float) -> bool:
	var ruin := ruin_site(x,z)
	if ruin>=0 and RELICS[ruin].distance_to(Vector2(x,z))<30:
		return true
	if absf(x)<47 and absf(z-80)<29:
		return true
	if absf(x)<565 and absf(z-crossroad(x))<4:
		return true
	var i := district(x,z)
	if i<0:
		return false
	var p: Vector2 = SITES[i]
	return maxf(absf(x-p.x),absf(z-p.y)) < 94

# Paired landmarks beyond the outer roads. Flat foundations blend into hills.
const RELICS := [Vector2(-660,-640),Vector2(670,620)]
const RUINS := [
	["The Broken Crown","Sunken Cloister"],
	["Widows' Bells","The Black Nave"],
	["Foxfire Steps","Shrine of Rain"],
	["Nine Suns","The Fallen Court"],
	["Winter Pyre","Hall of Echoes"],
	["The Last Tooth","Nest of Glass"]
]
static func ruin_site(x: float,z: float) -> int:
	if x < -575 and z < -555:
		return 0
	if x > 585 and z > 535:
		return 1
	return -1
