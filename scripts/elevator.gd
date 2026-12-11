extends Node2D


signal doors_opened(floor_number: int)
signal rescue_reset_requested

var service_in_progress: bool = false



var velocity_y: float=0.0
@export var acceleration: float = 2400.0
@export var max_speed: float = 1650
@export var brake_strength: float = 5000
@export var passive_drag: float= 70
@export var crash_speed: float = 550
@export var recovery_duration: float= 0.35
var top_limit: float= 82
var bottom_limit: float=990

var thrust_direction: float = 0
var braking: bool = false

var recovery_remaining: float = 0
var crash_count: int = 0

var starting_position: Vector2

@export var floor_y: Array[float] = [998.0, 824.0, 673.0, 523.0, 371.0, 218.0, 82.0]

@export var stop_tolerance: float = 20

@export var stop_speed: float = 90

var current_floor: int = -1
var last_serviced_floor: int =0

@export var perfect_tolerance: float =5
@export var perfect_speed: float = 30

var perfect_stops: int = 0
var last_stop_perfect: bool = false

enum DoorState {
	CLOSED,
	OPENING,
	OPEN,
	CLOSING
}
var door_state: DoorState = DoorState.CLOSED

@export var door_animation_time: float = 0.15
@export var door_hold_time: float = 0.65
var door_time_remaining: float = 0

var mission_active: bool = true


signal perfect_stop_acheived

signal elevator_crashed

var crashed: bool = false

func _ready() -> void:
	top_limit = floor_y[6]
	bottom_limit = floor_y[0]
	position.y = bottom_limit
	starting_position = position


func _physics_process(delta: float) -> void:
	
	
	if Input.is_action_just_pressed("restart"):
		reset_elevator()
		door_state = DoorState.CLOSED
		door_time_remaining = 0
		return
	
	if not mission_active:
		return
		
	if door_state != DoorState.CLOSED:
		update_doors(delta)
		return
	
	if recovery_remaining > 0:
		recovery_remaining = maxf(recovery_remaining - delta, 0)
		thrust_direction = 0
		braking = false
		return
	
	var direction := Input.get_axis("thrust_up", "thrust_down")
	
	braking = Input.is_action_pressed("brake")
	thrust_direction = 0
	
	if braking:
		velocity_y = move_toward(velocity_y, 0, brake_strength * delta)
		
	elif direction != 0:
		thrust_direction = direction
		velocity_y += direction * acceleration * delta
	
	else:
		velocity_y = move_toward(velocity_y, 0, passive_drag * delta)
	
	velocity_y = clampf(velocity_y, -max_speed, max_speed)
	
	var next_y := position.y + velocity_y * delta
	
	if next_y < top_limit or next_y > bottom_limit:
		
		if absf(velocity_y) >= crash_speed:
			crash_count += 1
			crashed = true
			recovery_remaining = recovery_duration
			thrust_direction = 0
			braking = false
			
			print("noobie u crashed this many times: ", crash_count)
			
			elevator_crashed.emit()
			
		position.y = clampf(next_y, top_limit, bottom_limit)
		
		velocity_y = 0
	
	else:
		position.y = next_y
		
	check_floor_stop()
		
		
		
		
func reset_elevator() -> void:
	position = starting_position
	velocity_y = 0
	thrust_direction = 0
	braking = false
	recovery_remaining = 0
	crash_count = 0
	current_floor= -1
	last_serviced_floor = 0
	door_state = DoorState.CLOSED
	door_time_remaining = 0
	perfect_stops = 0
	last_stop_perfect = false
	service_in_progress = false
	
	mission_active=true
	
	crashed= false
	
	rescue_reset_requested.emit()
	
	
func get_nearby_floor() -> int:
	for i in range(floor_y.size()):
		var distance = absf(position.y -floor_y[i])
		
		if distance <= stop_tolerance:
			return i
	return -1
	
	
func check_floor_stop() -> void:
		var nearby_floor := get_nearby_floor()
		if nearby_floor != 0 and nearby_floor != floor_y.size() -1:
			crashed = false
		
		if last_serviced_floor != -1:
			var distance = absf(position.y - floor_y[last_serviced_floor])
			
			if distance > stop_tolerance + 10:
				last_serviced_floor= -1
		
		if nearby_floor == -1:
			return
			
		if nearby_floor == last_serviced_floor:
			return
			
		if recovery_remaining > 0:
			return
		
		if thrust_direction != 0:
			return
		
		if absf(velocity_y) > stop_speed:
			return
			
			
		var stop_error = absf(position.y - floor_y[nearby_floor])
		
		last_stop_perfect = (
			stop_error <= perfect_tolerance
			and absf(velocity_y) <= perfect_speed
			and not crashed
		)
		
		if last_stop_perfect:
			perfect_stops +=1
			print("PERFECT STOP WOW")
			perfect_stop_acheived.emit()
		
			
		position.y = floor_y[nearby_floor]
		velocity_y = 0
		thrust_direction = 0
		braking = false
		
		current_floor = nearby_floor
		last_serviced_floor = nearby_floor
		
		print("stopped at floor ", current_floor)
		
		start_door_cycle()
		
		
func start_door_cycle() -> void:
	door_state = DoorState.OPENING
	door_time_remaining= door_animation_time

func update_doors(delta: float) -> void:
	
	if door_state == DoorState.OPEN and service_in_progress:
		return
		
	door_time_remaining -= delta
	
	if door_time_remaining > 0:
		return
	
	match door_state:
		DoorState.OPENING:
			door_state = DoorState.OPEN
			door_time_remaining = door_hold_time
			print("doors open")
			doors_opened.emit(current_floor)
			
		DoorState.OPEN:
			door_state = DoorState.CLOSING
			door_time_remaining = door_animation_time
			print("doors closing")
		
		DoorState.CLOSING:
			door_state = DoorState.CLOSED
			door_time_remaining = 0
			print("doors closed")
	
func stop_gameplay() -> void:
	mission_active = false
	velocity_y = 0
	thrust_direction = 0
	braking= false
	service_in_progress= false
	
	
