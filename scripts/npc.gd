extends Node2D

class_name RescueCivilian

enum RescueState {
	WAITING,
	BOARDING,
	RIDING,
	EXITING,
	EVACUATING,
	SAFE
}

var state: RescueState = RescueState.WAITING

var floor_number: int = -1
var destination: Vector2
var cabin_offset: Vector2

@export var walk_speed: float = 550
@onready var sprite: AnimatedSprite2D = $sprite

func _ready() -> void:
	sprite.play("idle")
	


func walk_to(target: Vector2, delta: float) -> bool:
	
	if absf(target.x - position.x) > 0.5:
		sprite.flip_h = target.x > position.x
	
	if sprite.animation != "walk":
		sprite.play("walk")
	
	position = position.move_toward(
		target, walk_speed * delta
	)
	
	if position.distance_to(target) <= 0.1:
		position = target
		play_idle()
		return true
	return false

func play_idle()->void:
	sprite.flip_h = false
	
	if sprite.animation != "idle":
		sprite.play("idle")
		
	
