extends CharacterBody3D

@export var walk_speed := 4.5
@export var sprint_speed := 8.0
@export var jump_speed := 5.0
@export_range(0.0002, 0.01, 0.0001) var sensitivity := 0.002
@export_range(0.0, 0.08) var bob_height := 0.025

@onready var eyes: Camera3D = $Eyes
var _stride := 0.0
var _jump := false

func reset_at(point: Vector3) -> void:
	position = point
	rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	eyes.rotation.x = -0.065
	eyes.position.y = 1.62
	_stride = 0.0
	_jump = false
	reset_physics_interpolation()

func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		rotate_y(-event.screen_relative.x * sensitivity)
		eyes.rotation.x = clampf(eyes.rotation.x - event.screen_relative.y * sensitivity, -1.35, 1.35)
	elif event is InputEventKey and event.keycode == KEY_SPACE and event.pressed and not event.echo:
		_jump = true

func _physics_process(delta: float) -> void:
	var axis := Vector2.ZERO
	var active := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if active:
		axis.x = int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A))
		axis.y = int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W))
	step_motion(delta, axis, Input.is_key_pressed(KEY_SHIFT), active and _jump)
	_jump = false

func step_motion(delta: float, axis: Vector2, sprint: bool, jump: bool) -> void:
	var speed := sprint_speed if sprint else walk_speed
	var target := basis * Vector3(axis.x, 0, axis.y).limit_length() * speed
	var acceleration := 28.0 if is_on_floor() else 9.0
	var planar := Vector2(velocity.x, velocity.z).move_toward(Vector2(target.x, target.z), acceleration * delta)
	velocity.x = planar.x
	velocity.z = planar.y
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif jump:
		velocity.y = jump_speed
	move_and_slide()

	# Count distance actually travelled so pushing against a wall doesn't bob the view.
	var travel := get_position_delta()
	var distance := Vector2(travel.x, travel.z).length()
	var offset := 0.0
	if is_on_floor() and distance > 0.0001:
		_stride += distance * 3.6
		offset = sin(_stride) * bob_height
	eyes.position.y = lerpf(eyes.position.y, 1.62 + offset, 1.0 - exp(-16.0 * delta))
