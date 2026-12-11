extends Node

@onready var mission_timer: Timer = $MissionTimer

@export var time_label: Label


enum Gamestate {
	PLAYING,
	VICTORY,
	DEFEAT
}

var game_state: Gamestate = Gamestate.PLAYING

@export var elevator_node: Node2D
@export var rescue_manager_node: Node
@onready var elevator = elevator_node
@onready var rescue_manager = rescue_manager_node


func _ready() -> void:
	mission_timer.timeout.connect(finish_mission)
	mission_timer.start()
	
func _process(_delta: float) -> void:
	var seconds_left = ceili(mission_timer.time_left)
	
	time_label.text = str(seconds_left)
	
	if seconds_left <= 10:
		time_label.modulate = Color("#D96750")
	else:
		time_label.modulate = Color("#E8DFCA")
		
func finish_mission()->void:
	if game_state != Gamestate.PLAYING:
		return
		
	elevator.stop_gameplay()
	rescue_manager.freeze_npcs()
		
	if rescue_manager.rescued_count == rescue_manager.TOTAL_NPCS:
		game_state = Gamestate.VICTORY
		print("VICTORY!!")
	
	else: 
		game_state = Gamestate.DEFEAT
		print("You lost noobie")
	
	print("Rescued: ", rescue_manager.rescued_count)
	print("crashes: ", elevator.crash_count)
	print("perfect stops: ", elevator.perfect_stops)
		
		
