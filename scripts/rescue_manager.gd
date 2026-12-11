extends Node


const ElevatorScript = preload("res://scripts/elevator.gd")


const NPC_SCENES = [
	preload("res://scenes/npc_1.tscn"),
	preload("res://scenes/npc_2.tscn"),
	preload("res://scenes/npc_3.tscn"),
	preload("res://scenes/npc_4.tscn")
]

@export var floor_feet_y: Array[float] = [
	1074.0,
	894.0,
	739.0,
	587.0,
	436.0,
	283.0,
	131.0
]

@export var elevator_node: Node2D
@export var npc_container: Node2D
@export var rescue_label: Label

@onready var elevator = elevator_node

const TOTAL_NPCS = 11
const CAPACITY = 4


var npcs: Array[RescueCivilian] = []
var rescued_count: int = 0
var assigned_floor: int =-1


@export var exit_clear_x:float = 650
@export var evacuation_exit_x: float = 1750



func _ready() -> void:
	
	elevator.doors_opened.connect(_on_doors_opened)
	elevator.rescue_reset_requested.connect(spawn_npcs)
	spawn_npcs()
	
	
	
func spawn_npcs() -> void:
	
	for npc in npcs:
		npc.hide()
		npc.queue_free()
	
	npcs.clear()
	rescued_count = 0
	
	var counts: Array[int] = [0,1,1,1,1,1,1]
	
	for i in range(TOTAL_NPCS -6):
		
		var available_floors: Array[int] = []
		
		for floor_number in range(1, 7):
			if counts[floor_number] < 3:
				available_floors.append(floor_number)
		
		var chosen_floor: int = available_floors.pick_random()
		counts[chosen_floor] += 1
		
	for floor_number in range(1,7):
		
		var spawn_positions = [650, 770, 890]
		spawn_positions.shuffle()
	
		for i in range(counts[floor_number]):
			var npc = NPC_SCENES.pick_random().instantiate() as RescueCivilian
			
			npc.floor_number = floor_number
			
			npc.position = Vector2(
				spawn_positions[i] + randf_range(-15, 15), floor_feet_y[floor_number]
			)
			
			npc_container.add_child(npc)
			npcs.append(npc)
	
	print("floor distribution: ", counts)
	print("total npcs: ", npcs.size())
	
	choose_next_floor()
	update_status()
		
		
		
		
		
		
func waiting_at(floor_number: int) -> Array[RescueCivilian]:
	var result: Array[RescueCivilian] = []
	
	for npc in npcs:
		
		if npc.floor_number == floor_number:
			if npc.state == RescueCivilian.RescueState.WAITING:
				result.append(npc)
	return result
		

func choose_next_floor() -> void:
	var available_floors: Array[int] = []
	
	for floor_number in range(1,7):
		if not waiting_at(floor_number).is_empty():
			available_floors.append(floor_number)
	
	if available_floors.is_empty():
		assigned_floor = -1
	else: assigned_floor = available_floors.pick_random()
	
	
	print("assigned floor: ", assigned_floor)


func onboard_count() -> int:
	var count: int = 0
	
	for npc in npcs:
		if npc.state == RescueCivilian.RescueState.BOARDING:
			count += 1
		elif npc.state == RescueCivilian.RescueState.RIDING:
			count += 1
		elif npc.state == RescueCivilian.RescueState.EXITING:
			count += 1
	return count
		
		
func get_target_floor() -> int:
	
	if onboard_count() >= CAPACITY:
		return 0
	
	if assigned_floor == -1 and onboard_count() > 0:
		return 0
	return assigned_floor
	
	
func update_status() -> void:
	var target := get_target_floor()
	var objective: String
	
	if rescued_count == TOTAL_NPCS:
		objective = "ALL NPCS RESCUED!"
	elif target == 0:
		objective = "RETURN TO GROUND"
	elif target == -1:
		objective = "NPCS HEADING TO EXIT"
	else: objective = "RESCUE FLOOR %d" % target
	
	rescue_label.text = "%s | Capacity: %d/%d | Rescued: %d/%d" % [
		objective, onboard_count(), CAPACITY, rescued_count, TOTAL_NPCS
	]
	
	
func cabin_position(npc: RescueCivilian) -> Vector2:
	return npc_container.to_local(elevator.to_global(npc.cabin_offset))

func _on_doors_opened(floor_number: int) -> void:
	if floor_number == 0:
		start_evacuation()
		return
		
	if floor_number != get_target_floor():
		print("Wong floor!")
		return
	
	var space_left := CAPACITY - onboard_count()
	var waiting = waiting_at(floor_number)
	
	for npc in waiting:
		
		if space_left <= 0:
			break
		var slot := onboard_count()
		
		npc.cabin_offset = Vector2(-58 + slot * 39, 64)
		
		npc.destination = cabin_position(npc)
		
		npc.state = RescueCivilian.RescueState.BOARDING
		
		space_left -= 1
		
		elevator.service_in_progress = true
		
		print("Npc beginning to board")
		
		
		
func _physics_process(delta: float) -> void:
	
	if not elevator.mission_active:
		return
	
	var was_serving: bool = elevator.service_in_progress
	var busy: bool = false
	
	for npc in npcs:
		
		match npc.state:
			
			RescueCivilian.RescueState.BOARDING:
				
				if npc.walk_to(npc.destination, delta):
					npc.state= RescueCivilian.RescueState.RIDING
					print("npc boarded")
					
				else: busy=true
				
			RescueCivilian.RescueState.RIDING:
					
					npc.position = cabin_position(npc)
					npc.visible = (elevator.door_state == ElevatorScript.DoorState.OPEN)
			RescueCivilian.RescueState.EXITING:
				if npc.walk_to(npc.destination, delta):
					npc.state = RescueCivilian.RescueState.EVACUATING
					npc.destination = Vector2(evacuation_exit_x, floor_feet_y[0])
				else: busy = true
			RescueCivilian.RescueState.EVACUATING:

				if npc.walk_to(npc.destination, delta):
					npc.state = RescueCivilian.RescueState.SAFE
					rescued_count += 1
					npc.sprite.play("celebrate")
					var celebration = npc.create_tween()
					celebration.tween_interval(0.6)
					celebration.tween_callback(npc.hide)
					print("Rescued: ", rescued_count, "/11")
	elevator.service_in_progress = busy
	
	if was_serving and not busy:
		
		if assigned_floor != -1:
			if waiting_at(assigned_floor).is_empty():
				choose_next_floor()
	update_status()



func start_evacuation() -> void:
	
	var exit_index: int=0
	
	for npc in npcs:
		
		if npc.state != RescueCivilian.RescueState.RIDING:
			continue
		
		npc.position = cabin_position(npc)
		npc.show()
		
		npc.destination = Vector2(exit_clear_x + exit_index * 35, floor_feet_y[0])
		
		npc.state = RescueCivilian.RescueState.EXITING
		
		exit_index += 1
		
		elevator.service_in_progress = true
		
		
func freeze_npcs() -> void:
	for npc in npcs:
		npc.sprite.pause()
		
		
		
func update_npc_mood(panicking: bool) -> void:
	for npc in npcs:
		if npc.state != RescueCivilian.RescueState.WAITING:
			continue
		var animation_name = "panic" if panicking else "idle"
		
		if npc.sprite.animation != animation_name:
			npc.sprite.play(animation_name)
