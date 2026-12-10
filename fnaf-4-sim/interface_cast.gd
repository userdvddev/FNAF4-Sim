extends Node2D

enum playerPosition { LEFT, RIGHT, MIDDLE }
enum playerState { LOOKING_LEFT, CLOSE_LEFT, LOOKING_RIGHT, CLOSE_RIGHT, IDLE, DEAD }
enum enemyState { HESITATE, IDLE, READY }

@export var current_playerstate: playerState = playerState.IDLE
@export var current_playerposition: playerPosition = playerPosition.MIDDLE
@export var look_offset: float = 75.0
@onready var me_start_pos: Vector2 = $Me.global_position
#Delete Later
@onready var left_door_default: Color = $LeftDoor.modulate
@onready var right_door_default: Color = $RightDoor.modulate

@onready var adjacency: Dictionary = {
	$Main: [$LeftCorner, $RightCorner],
	$LeftCorner: [$Main, $LeftHallway],
	$RightCorner: [$Main, $RightHallway],
	$LeftHallway: [$LeftCorner, $LeftDoor],
	$RightHallway: [$RightCorner, $RightDoor],
	$LeftDoor: [$LeftHallway],
	$RightDoor: [$RightHallway]
}

@onready var red: Dictionary = {
	"name": "Red",
	"sprite": $Red,
	"timer": $Red/MoveTimer,
	"state": enemyState.IDLE,
	"room": $Main,
	"move_chance": 0.6,
	"kill_timer": $Red/KillTimer
}

@onready var blue: Dictionary = {
	"name": "Blue",
	"sprite": $Blue,
	"timer": $Blue/MoveTimer,
	"state": enemyState.IDLE,
	"room": $Main,
	"move_chance": 0.4,
	"kill_timer": $Blue/KillTimer
}

func _ready() -> void:
	init_enemy(red)
	init_enemy(blue)
	print("Game Start!")


func init_enemy(enemy: Dictionary) -> void:
	enemy["state"] = enemyState.IDLE
	enemy["room"] = $Main
	enemy["sprite"].global_position = $Main.global_position
	enemy["kill_timer"].one_shot = true
	enemy["kill_timer"].stop()
	enemy["timer"].timeout.connect(_on_enemy_MoveTimer_timeout.bind(enemy))
	enemy["kill_timer"].timeout.connect(_on_enemy_KillTimer_timeout.bind(enemy))


func _process(delta: float) -> void:
	if Input.is_key_pressed(KEY_QUOTELEFT):
		enemyReset(red)
		enemyReset(blue)
		current_playerstate = playerState.IDLE
	
	updatePlayer()
	enemyTry(red)
	enemyTry(blue)


func enemyTry(enemy: Dictionary) -> void:
	if enemy["state"] == enemyState.READY:
		print("Enemy Moved")
		enemyMove(enemy)


func _on_enemy_MoveTimer_timeout(enemy: Dictionary) -> void:
	if randf() < 0.1 and enemy["state"] != enemyState.HESITATE:
		print("Enemy Hesitated")
		enemy["state"] = enemyState.HESITATE
		return

	if enemy["state"] == enemyState.HESITATE:
		print("Enemy Idled")
		enemy["state"] = enemyState.IDLE
		return

	if randf() < enemy["move_chance"]:
		print("Enemy Ready")
		enemy["state"] = enemyState.READY


func enemyMove(enemy: Dictionary) -> void:
	enemy["state"] = enemyState.IDLE
	var neighbors: Array = adjacency[enemy["room"]]

	if enemy["room"] != $Main and neighbors.size() > 1:
		enemy["room"] = neighbors[0] if randf() < 0.10 else neighbors[1]
	else:
		if(enemy["name"] == "Red"):
			enemy["room"] = neighbors[0]
		if(enemy["name"] == "Blue"):
			enemy["room"] = neighbors[1]
		#enemy["room"] = neighbors.pick_random()

	enemy["sprite"].global_position = enemy["room"].global_position
	
	if enemy["room"] == $LeftDoor or enemy["room"] == $RightDoor:
		enemy["timer"].stop()
		enemy["kill_timer"].start()


func enemyReset(enemy: Dictionary) -> void:
	enemy["kill_timer"].stop()
	enemy["room"] = $Main
	enemy["state"] = enemyState.IDLE
	enemy["sprite"].global_position = $Main.global_position
	enemy["timer"].start()


func updatePlayer() -> void:
	if current_playerstate == playerState.DEAD:
		return

	# Check if look keys are held; release returns to MIDDLE
	if Input.is_key_pressed(KEY_A):
		current_playerposition = playerPosition.LEFT
	elif Input.is_key_pressed(KEY_D):
		current_playerposition = playerPosition.RIGHT
	else:
		current_playerposition = playerPosition.MIDDLE

	# True while SPACE is held, false the moment you let go
	var holding_door: bool = Input.is_key_pressed(KEY_SPACE)

	match current_playerposition:
		playerPosition.LEFT:
			$Me.global_position = me_start_pos + Vector2(-look_offset, 0)
			current_playerstate = playerState.CLOSE_LEFT if holding_door else playerState.LOOKING_LEFT
		playerPosition.RIGHT:
			$Me.global_position = me_start_pos + Vector2(look_offset, 0)
			current_playerstate = playerState.CLOSE_RIGHT if holding_door else playerState.LOOKING_RIGHT
		playerPosition.MIDDLE:
			$Me.global_position = me_start_pos
			current_playerstate = playerState.IDLE
	
	$LeftDoor.modulate = Color.YELLOW if current_playerstate == playerState.CLOSE_LEFT else left_door_default
	$RightDoor.modulate = Color.YELLOW if current_playerstate == playerState.CLOSE_RIGHT else right_door_default


func _on_enemy_KillTimer_timeout(enemy: Dictionary) -> void:
	if current_playerstate == playerState.DEAD:
		return

	var blocked_left: bool = enemy["room"] == $LeftDoor and current_playerstate == playerState.CLOSE_LEFT
	var blocked_right: bool = enemy["room"] == $RightDoor and current_playerstate == playerState.CLOSE_RIGHT

	if blocked_left or blocked_right:
		print("Enemy Blocked!")
		enemyReset(enemy)
	else:
		print("Player Died!")
		current_playerstate = playerState.DEAD
