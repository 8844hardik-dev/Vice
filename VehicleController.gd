extends VehicleBody3D
## Unified Vehicle Controller:
## - AI Car (calm ~40 km/h) vs Player Car (high speed)
## - Collision Damage -> White Smoke -> Black Smoke -> Fire -> Explosion
## - Bike speed-based lean/tilt (+-35 deg)
## - High-speed Jet banking tilt (45-60 deg) & Bomb Drop radial impulse

enum VehicleKind { CAR, BIKE, HELICOPTER, JET }

@export var kind: VehicleKind = VehicleKind.CAR
@export var is_player_controlled: bool = false
@export var visual_body: Node3D
@export var smoke_particles: GPUParticles3D
@export var fire_particles: GPUParticles3D
@export var bomb_scene: PackedScene

var hp: float = 100.0
var exploded: bool = false
var _last_speed: float = 0.0

func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	if exploded:
		return
	var speed := linear_velocity.length()
	_last_speed = speed

	if kind == VehicleKind.JET and is_player_controlled:
		_process_jet(delta)
		return
	elif kind == VehicleKind.HELICOPTER and is_player_controlled:
		_process_heli(delta)
		return

	var steer := 0.0
	var throttle := 0.0
	if is_player_controlled:
		steer = Input.get_axis("move_right", "move_left") * 0.45
		throttle = Input.get_axis("move_back", "move_forward")
		var max_force := 900.0 if kind == VehicleKind.BIKE else 1200.0
		engine_force = throttle * max_force * (hp / 100.0 + 0.35)
		steering = move_toward(steering, steer, 3.0 * delta)
	else:
		# AI traffic cruises calmly (~40 km/h)
		engine_force = 240.0 if speed < 11.5 else 0.0

	if kind == VehicleKind.BIKE and visual_body:
		var target_lean := clamp(-steering * (speed / 18.0) * deg_to_rad(35.0), deg_to_rad(-35.0), deg_to_rad(35.0))
		visual_body.rotation.z = lerp_angle(visual_body.rotation.z, target_lean, 8.0 * delta)

func _process_jet(delta: float) -> void:
	gravity_scale = 0.05
	var roll_in := Input.get_axis("move_right", "move_left")
	var pitch_in := Input.get_axis("move_back", "move_forward")
	# High-speed jet thrust & responsive banking tilt
	linear_velocity = (-global_transform.basis.z * 68.0).lerp(linear_velocity, 0.85)
	rotate_object_local(Vector3.UP, roll_in * 1.4 * delta)
	rotate_object_local(Vector3.RIGHT, pitch_in * 1.1 * delta)
	if visual_body:
		visual_body.rotation.z = lerp_angle(visual_body.rotation.z, roll_in * deg_to_rad(55.0), 6.0 * delta)
	if Input.is_action_just_pressed("bomb_drop"):
		drop_bomb()

func _process_heli(delta: float) -> void:
	gravity_scale = 0.0
	var lift := 12.0 if Input.is_action_pressed("jump") else 0.0
	linear_velocity.y = move_toward(linear_velocity.y, lift, 15.0 * delta)

func drop_bomb() -> void:
	if bomb_scene:
		var b := bomb_scene.instantiate() as RigidBody3D
		get_parent().add_child(b)
		b.global_position = global_position + Vector3(0.0, -1.2, 0.0)
		b.linear_velocity = linear_velocity

func _on_body_entered(_body: Node) -> void:
	if _last_speed > 8.0:
		apply_damage((_last_speed - 7.0) * 3.2)

func apply_damage(dmg: float) -> void:
	if exploded:
		return
	hp = max(0.0, hp - dmg)
	if smoke_particles and hp < 60.0:
		smoke_particles.emitting = true
	if fire_particles and hp < 22.0:
		fire_particles.emitting = true
	if hp <= 0.0:
		_trigger_explosion()

func _trigger_explosion() -> void:
	exploded = true
	# Radial blast impulse on nearby RigidBody3D / VehicleBody3D
	var space := get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = 12.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = global_transform
	for hit in space.intersect_shape(q, 16):
		var col = hit["collider"]
		if col is RigidBody3D and col != self:
			var away := (col.global_position - global_position).normalized()
			col.apply_impulse(away * 450.0 + Vector3.UP * 280.0)
