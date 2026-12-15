extends CharacterBody3D
## 3rd-Person Player Controller (Webview WASD+Mouse & Mobile Touch Joystick)

@export var walk_speed: float = 4.8
@export var sprint_speed: float = 8.5
@export var jump_velocity: float = 5.2
@export var mouse_sensitivity: float = 0.003

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var cam: Camera3D = $SpringArm3D/Camera3D
@onready var model_root: Node3D = $VisualRoot

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var touch_move_vec: Vector2 = Vector2.ZERO
var is_sprinting: bool = false
var current_vehicle: Node = null
var health: float = 100.0
var cash: int = 500
var current_weapon: String = "Unarmed"  # Unarmed, Pistol, SMG, M4

func _ready() -> void:
	if spring_arm:
		spring_arm.spring_length = 3.4

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		if spring_arm:
			spring_arm.rotate_x(-event.relative.y * mouse_sensitivity)
			spring_arm.rotation.x = clamp(spring_arm.rotation.x, deg_to_rad(-45), deg_to_rad(30))

func _physics_process(delta: float) -> void:
	if current_vehicle != null:
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	var kb_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move_2d := kb_dir if kb_dir.length() > 0.05 else touch_move_vec
	var spd := sprint_speed if (Input.is_action_pressed("sprint") or is_sprinting) else walk_speed
	var dir := (transform.basis * Vector3(move_2d.x, 0.0, move_2d.y)).normalized()

	if dir != Vector3.ZERO:
		velocity.x = dir.x * spd
		velocity.z = dir.z * spd
		if model_root:
			model_root.rotation.y = lerp_angle(model_root.rotation.y, atan2(-dir.x, -dir.z), 10.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, spd * 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, spd * 8.0 * delta)

	move_and_slide()

func fire_weapon() -> void:
	if current_weapon == "Unarmed":
		return
	var space := get_world_3d().direct_space_state
	var origin := cam.global_position
	var target := origin - cam.global_transform.basis.z * 80.0
	var query := PhysicsRayQueryParameters3D.create(origin, target)
	query.exclude = [self]
	var hit := space.intersect_ray(query)
	if hit and hit.collider.has_method("apply_damage"):
		hit.collider.apply_damage(25.0)
