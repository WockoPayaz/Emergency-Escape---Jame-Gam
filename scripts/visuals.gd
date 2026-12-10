extends Node2D


const ElevatorScript = preload("res://scripts/elevator.gd")

@onready var elevator = get_parent()

@onready var top_flame = $Effects/topflame
@onready var bottom_flame = $Effects/bottomflame

@onready var top_smoke = $Effects/topsmoke
@onready var bottom_smoke = $Effects/bottomsmoke

@onready var left_sparks = $Effects/leftsparks
@onready var right_sparks = $Effects/rightsparks

@onready var speed_lines = $Effects/speedlines

@onready var left_brake = $leftbrake
@onready var right_brake = $rightbrake

var left_brake_rest: float
var right_brake_rest: float

@onready var left_door: Sprite2D = $leftdoor
@onready var right_door: Sprite2D = $rightdoor


@onready var left_door_opening = $leftdooropening
@onready var left_door_open = $leftdooropen

@onready var right_door_opening = $rightdooropening
@onready var right_door_open = $rightdooropen

func _ready() -> void:
	left_brake_rest = left_brake.position.x
	right_brake_rest = right_brake.position.x


func _process(delta: float) -> void:
	var upward: bool = elevator.thrust_direction <0
	var downward: bool = elevator.thrust_direction >0
	var brake_active: bool = elevator.braking
	var speed: float = absf(elevator.velocity_y)
	
	bottom_flame.visible = upward
	bottom_smoke.visible = upward
	
	top_flame.visible = downward
	top_smoke.visible = downward
	
	var left_target := left_brake_rest
	var right_target := right_brake_rest
	
	if brake_active:
		left_target -= 12
		right_target += 12
		
	left_brake.position.x = move_toward(left_brake.position.x, left_target, 180 * delta)
	right_brake.position.x = move_toward(right_brake.position.x, right_target, 180 * delta)
	
	left_sparks.visible = brake_active and speed > 30
	right_sparks.visible = brake_active and speed > 30
	
	speed_lines.visible = speed > 600
	
	speed_lines.modulate.a = clampf((speed - 600) / 800, 0, 1)
	
	update_door_visuals()
	
	
func update_door_visuals() -> void:
	var closed = elevator.door_state == ElevatorScript.DoorState.CLOSED
	
	var opening = (
		elevator.door_state == ElevatorScript.DoorState.OPENING
		or elevator.door_state == ElevatorScript.DoorState. CLOSING
	)
	
	var opened = elevator.door_state == ElevatorScript.DoorState.OPEN
	
	left_door.visible = closed
	right_door.visible = closed
	
	left_door_opening.visible = opening
	right_door_opening.visible = opening
	
	left_door_open.visible = opened
	right_door_open.visible = opened
