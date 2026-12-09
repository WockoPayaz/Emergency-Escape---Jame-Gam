extends Node2D


@onready var elevator = $World/elevator
@onready var debug_label: Label = $DebugLabel

func _process(_delta: float) -> void:
	debug_label.text = (
		"position: %.1f | Velocity: %.1f | Crashes: %d | Floor: %d"
		% [
			elevator.position.y,
			elevator.velocity_y,
			elevator.crash_count,
			elevator.get_nearby_floor()
		]
	)
