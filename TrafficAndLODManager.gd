extends Node3D
## Distant Horizons 3-Ring LOD Manager + GTA-style Ring Traffic Spawner
## & RayCast3D Obstacle Stopping AI.

@export var player: Node3D
@export var near_nodes: Array[GeometryInstance3D] = []
@export var mid_hlod_nodes: Array[GeometryInstance3D] = []
@export var horizon_nodes: Array[GeometryInstance3D] = []

func _ready() -> void:
	_apply_distant_horizons_ranges()

func _apply_distant_horizons_ranges() -> void:
	# Near: 0-120m | Mid HLOD: 120-350m | Far Horizon: 350-1500m
	for n in near_nodes:
		if n:
			n.visibility_range_begin = 0.0
			n.visibility_range_end = 120.0
	for m in mid_hlod_nodes:
		if m:
			m.visibility_range_begin = 115.0
			m.visibility_range_end = 350.0
	for h in horizon_nodes:
		if h:
			h.visibility_range_begin = 340.0
			h.visibility_range_end = 1500.0

static func check_forward_obstacle(ray: RayCast3D) -> bool:
	return ray != null and ray.is_colliding()
