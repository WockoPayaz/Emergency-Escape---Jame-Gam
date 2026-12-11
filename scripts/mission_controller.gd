extends Node

@onready var mission_timer: Timer = $MissionTimer

@export var time_label: Label

func _ready() -> void:
	mission_timer.start()
	
func _process(_delta: float) -> void:
	var seconds_left = ceili(mission_timer.time_left)
	
	time_label.text = str(seconds_left)
	
	if seconds_left <= 10:
		time_label.modulate = Color("#D96750")
	else:
		time_label.modulate = Color("#E8DFCA")
