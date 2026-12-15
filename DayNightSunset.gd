extends Node
## Sunset-First Day/Night Cycle: Keeps Golden-Hour Sunset longest and most vivid.

@export var sun: DirectionalLight3D
@export var cycle_speed: float = 0.004
var time_of_day: float = 0.72  # 0.72 = Hero Golden Sunset

func _process(delta: float) -> void:
	# Slow down during Sunset window (0.68 - 0.78) so sunset lasts longer
	var mult := 0.25 if (time_of_day > 0.68 and time_of_day < 0.78) else 1.0
	time_of_day = fmod(time_of_day + cycle_speed * mult * delta, 1.0)
	if sun:
		sun.rotation.x = lerp(-0.12, -2.9, time_of_day)
