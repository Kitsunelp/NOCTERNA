extends Resource
class_name NocternaRealmLook
## An editable palette and atmosphere configuration for a single realm.

@export var title: String = "Verdant"
@export var atmosphere: String = "Cozy and nostalgic"
@export_group("Sky")
@export var zenith: Color = Color("#406894")
@export var horizon: Color = Color("#eac78e")
@export var nadir: Color = Color("#727a65")
@export var sun_color: Color = Color("#fff0bd")
@export_range(0.0, 1.0) var stars: float = 0.0
@export_range(0.0, 1.0) var aurora: float = 0.0
@export_group("Lighting")
@export var key_color: Color = Color("#ffe6bb")
@export_range(0.0, 3.0) var key_energy: float = 1.2
@export var ambient_color: Color = Color("#b4c4d8")
@export_range(0.0, 2.0) var ambient_energy: float = 0.55
@export var light_rotation: Vector3 = Vector3(-34, -35, 0)
@export_group("Atmosphere")
@export var fog_color: Color = Color("#c3bfa5")
@export_range(0.0, 0.15, 0.001) var fog_density: float = 0.009
@export var terrain_tint: Color = Color("#b4c28e")
@export var foliage_tint: Color = Color("#91ad79")
@export var architecture_tint: Color = Color("#e5d2ac")
