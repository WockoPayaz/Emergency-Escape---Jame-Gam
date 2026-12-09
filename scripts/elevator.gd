extends Node2D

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

func _ready() -> void:
	starting_position = position


func _physics_process(delta: float) -> void:
	
	if Input.is_action_just_pressed("restart"):
		reset_elevator()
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
			recovery_remaining = recovery_duration
			thrust_direction = 0
			braking = false
			
			print("noobie u crashed this many times: ", crash_count)
			
		position.y = clampf(next_y, top_limit, bottom_limit)
		
		velocity_y = 0
	
	else:
		position.y = next_y
		
		
		
		
func reset_elevator() -> void:
	position = starting_position
	velocity_y = 0
	thrust_direction = 0
	braking = false
	recovery_remaining = 0
	crash_count = 0
