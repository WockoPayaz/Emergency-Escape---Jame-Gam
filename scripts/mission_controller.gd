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


@export var results_panel: PanelContainer
@export var results_label: Label

@export var minor_damage: Node2D
@export var moderate_damage: Node2D
@export var severe_damage: Node2D
var damage_stage: int = 0

@export var world_animation: AnimationPlayer
@export var world: Node2D
var world_rest_position: Vector2


@export var bonus_animation: AnimationPlayer
@export var bonus_label: Label

func _ready() -> void:
	mission_timer.timeout.connect(finish_mission)
	elevator.rescue_reset_requested.connect(start_mission)
	
	world_rest_position = world.position
	elevator.elevator_crashed.connect(play_crash_shake)
	
	start_mission()
	elevator.perfect_stop_acheived.connect(add_bonus_time)
	
	world_animation.animation_finished.connect(_on_world_animation_finished)
	
func _process(_delta: float) -> void:
	var seconds_left = ceili(mission_timer.time_left)
	
	time_label.text = str(seconds_left)
	
	if seconds_left <= 10:
		time_label.modulate = Color("#D96750")
	else:
		time_label.modulate = Color("#E8DFCA")
	
	if game_state == Gamestate.PLAYING:
		update_damage(seconds_left)
		rescue_manager.update_npc_mood(damage_stage >=2)
		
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
	
	world_animation.stop()
	world.position = world_rest_position
	
	update_damage(0)
	world_animation.play("collapse")
		
		
		
		
func show_results() -> void:
	
	var heading: String
	
	if game_state == Gamestate.VICTORY:
		heading = "Mission Successfull!"
	else: heading="Mission Failed :<"
	
	results_label.text = (
		"%s\n\n" + "NPCS rescued: %d/%d\n" + "Crashes: %d\n" + "Perfect Stops: %d\n\n" + "Press R to restart") % [
			heading,
			rescue_manager.rescued_count,
			rescue_manager.TOTAL_NPCS,
			elevator.crash_count,
			elevator.perfect_stops
		]
	results_panel.show()
	
	
	
func start_mission() -> void:
	world.modulate = Color.WHITE
	game_state = Gamestate.PLAYING
	
	results_panel.hide()
	time_label.modulate = Color("#E8DFCA")
	
	mission_timer.start(60)
	
	damage_stage=0
	minor_damage.hide()
	moderate_damage.hide()
	severe_damage.hide()
	
	
	world_animation.stop()
	world.position = world_rest_position
	
	bonus_animation.stop()
	bonus_label.modulate.a = 0
	


func add_bonus_time() ->void:
	if game_state != Gamestate.PLAYING:
		return
	mission_timer.start(mission_timer.time_left +3)
	
	print("+3 seconds!")
	bonus_animation.stop()
	bonus_animation.play("bonus")
	
	
	
func update_damage(seconds_left: int) -> void:
	if seconds_left <= 10:
		damage_stage = maxi(damage_stage, 3)
	elif seconds_left <= 20:
		damage_stage = maxi(damage_stage,2)
	elif seconds_left <= 40:
		damage_stage = maxi(damage_stage, 1)
	
	minor_damage.visible = damage_stage >= 1
	moderate_damage.visible = damage_stage >=2
	severe_damage.visible = damage_stage >=3
	
	match damage_stage:
		0:
			world.modulate= Color.WHITE
		1: 
			world.modulate= Color.WHITE
		2: 
			world.modulate= Color("#FFE0BF")
		3: 
			world.modulate= Color("#FFB0A0")
			



func play_crash_shake() -> void:
	if game_state != Gamestate.PLAYING:
		return
		
	world_animation.stop()
	world.position = world_rest_position
	world_animation.play("crash_shake")
	
	
func _on_world_animation_finished(animation_name: StringName) -> void:
	if animation_name == "collapse":
		if game_state != Gamestate.PLAYING:
			show_results()
