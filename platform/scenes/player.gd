class_name Player extends CharacterBody2D

#region PLAYER CONSTANTS
const MOVE_SPEED = 180
const ACCELERATION = 20
const DECELERATION = 30

const JUMP_SPEED = -400
const GRAVITY_JUMP = 900
const GRAVITY_FALL = 1600
const MAX_FALL_SPEED = 900
const VARIABLE_JUMP_MOD = 0.3

const WALL_SLIDE_SPEED = 30

const DASH_SPEED = 500
const DASH_MOMENTUM_MOD = 0.25

const WALL_JUMP_VSPEED = -300
const WALL_JUMP_HSPEED = 400

const COYOTE_TIME = 0.15
const JUMP_BUFFER_TIME = 0.4
const DASH_TIME = 0.4
const MAX_JUMPS = 2
const MAX_DASHES = 1
#endregion

#region STATE MANAGEMENT
enum {NULL, IDLE, RUN, JUMP, FALL, DASH, WALL_SLIDE, WALL_JUMP}
const STATE_NAME : Array = ["NULL","IDLE","RUN","JUMP","FALL","DASH", "WALL_SLIDE", "WALL_JUMP"]
var curr_state : int = NULL
var next_state : int = NULL
#endregion

#region PLAYER PROPERTIES
var facing : int = 1
var jumps : int = 0
var dashes : int = 0
var wall_direction : int = 0	# -1 : left    +1 : right
var last_wall_direction : int = 0
#endregion

#region INPUT VARIABLES
var keyLeftPressed : bool = false
var keyRightPressed : bool = false
var keyJumpPressed : bool = false
var keyJumpJustPressed : bool = false
var keyDashPressed : bool = false
var keyDashJustPressed : bool = false
var keyAttackPressed : bool = false
var keyAttackJustPressed : bool = false
#endregion

#region NODE VARIABLE
@onready var sprite: Sprite2D = $Sprite
@onready var collider: CollisionShape2D = $Collider
@onready var animator: AnimationPlayer = $Animator
@onready var jump_buffer_timer: Timer = $Timers/JumpBufferTimer
@onready var coyote_timer: Timer = $Timers/CoyoteTimer
@onready var dash_timer: Timer = $Timers/DashTimer
@onready var dash_ghost: CPUParticles2D = $DashGhost
@onready var rc_left_top: RayCast2D = $Raycasts/rcLeftTop
@onready var rc_left_bottom: RayCast2D = $Raycasts/rcLeftBottom
@onready var rc_right_top: RayCast2D = $Raycasts/rcRightTop
@onready var rc_right_bottom: RayCast2D = $Raycasts/rcRightBottom
#endregion

#===================================================================================================

func _ready() -> void:
	change_state(FALL)

func _physics_process(delta: float) -> void:
	set_input_keys()
	set_wall_direction()
	update_state(delta)
	move_and_slide()
	check_change_state()

#===================================================================================================

func set_input_keys() -> void:
	keyLeftPressed = Input.is_action_pressed("keyLeft")
	keyRightPressed = Input.is_action_pressed("keyRight")
	keyJumpPressed = Input.is_action_pressed("keyJump")
	keyJumpJustPressed = Input.is_action_just_pressed("keyJump")
	keyDashPressed = Input.is_action_pressed("keyDash")
	keyDashJustPressed = Input.is_action_just_pressed("keyDash")
	keyAttackPressed = Input.is_action_pressed("keyAttack")
	keyAttackJustPressed = Input.is_action_just_pressed("keyAttack")

func set_wall_direction() -> void:
	wall_direction = 0
	if rc_left_bottom.is_colliding():
		wall_direction = -1
	elif rc_right_bottom.is_colliding():
		wall_direction = 1
#===================================================================================================

func update_state(delta:float) -> void:
	match curr_state:
		IDLE:
			do_movement()
			if handle_jump() : return
			if handle_dash() : return
			if handle_falling() : return
			if velocity.x != 0:
				change_state(RUN)
				return
		RUN:
			do_movement()
			if handle_jump() : return
			if handle_dash() : return
			if handle_falling() : return
			if velocity.x == 0:
				change_state(IDLE)
				return
		JUMP:
			do_movement()
			do_gravity(delta, GRAVITY_JUMP)
			if handle_wall_jump() : return
			if handle_jump() : return
			if handle_dash() : return
			if velocity.y >= 0:
				change_state(FALL)
				return
			if not keyJumpPressed:
				velocity.y *= VARIABLE_JUMP_MOD
				change_state(FALL)
				return
		FALL:
			do_movement()
			do_gravity(delta, GRAVITY_FALL)
			if handle_jump() : return
			if handle_dash() : return
			if handle_landing(): return
			if handle_wall_slide() : return
		DASH:
			if velocity.x == 0:
				dash_timer.stop()
				dash_ghost.emitting = false
				change_state(FALL)
				return
			if dash_timer.time_left <= 0 or not keyDashPressed:
				velocity.x *= DASH_MOMENTUM_MOD
				dash_timer.stop()
				dash_ghost.emitting = false
				change_state(FALL)
				return
		WALL_SLIDE: #11:34
			if wall_direction == 0:
				change_state(FALL)
				return
			if handle_wall_jump() : return
			if handle_landing() : return
			if (wall_direction == -1 and keyLeftPressed) or (wall_direction == 1 and keyRightPressed):
				velocity.y = WALL_SLIDE_SPEED
			else:
				change_state(FALL)
				return
		WALL_JUMP:
			do_movement()
			if last_wall_direction == -1:
				sprite.flip_h = true
			else:
				sprite.flip_h = false
			do_gravity(delta, GRAVITY_JUMP)
			if handle_jump() : return
			if handle_dash() : return
			if velocity.y >= 0:
				change_state(FALL)
				return
			if not keyJumpPressed:
				velocity.y *= VARIABLE_JUMP_MOD
				change_state(FALL)
				return

func enter_state() -> void:
	match curr_state:
		IDLE:
			animator.play("idle")
		RUN:
			animator.play("run")
		JUMP:
			jumps += 1
			velocity.y = JUMP_SPEED
			animator.play("jump")
		FALL:
			animator.play("fall")
		DASH:
			dashes += 1
			velocity = Vector2(facing * DASH_SPEED, 0)
			dash_ghost.position.x = -facing * 8
			dash_ghost.lifetime = DASH_TIME
			dash_ghost.restart()
			dash_timer.start(DASH_TIME)
			animator.play("dash")
		WALL_SLIDE:
			dashes = 0
			jumps = 1
			velocity = Vector2.ZERO
			if wall_direction == -1:
				velocity.x = -50
			elif wall_direction == 1:
				velocity.x = 50
			animator.play("wall_slide")
		WALL_JUMP:
			dashes = 0
			jumps = 1
			last_wall_direction = wall_direction
			velocity = Vector2(WALL_JUMP_HSPEED * -wall_direction, WALL_JUMP_VSPEED)
			animator.play("jump")

func change_state(new_state:int) -> void:
	if new_state:
		next_state = new_state
	else:
		next_state = NULL

func check_change_state() -> void:
	if next_state and next_state != curr_state:
		print("Start Change from : " + STATE_NAME[curr_state] + " to " + STATE_NAME[next_state])
		curr_state = next_state
		enter_state()
		next_state = NULL

#===================================================================================================
	
#region NON-STATE CHANGING HANDLERS
	
func do_movement() -> void:
	# SET X VELOCITY
	var direction = Input.get_axis("keyLeft", "keyRight")	#-1, 0, 1
	if direction == 0:
		velocity.x = move_toward(velocity.x, 0,  DECELERATION)
	else:
		velocity.x = move_toward(velocity.x, direction * MOVE_SPEED, ACCELERATION)
	
	# FLIP THE SPRITE CORRECTLY
	if velocity.x > 0:
		facing = 1
		sprite.flip_h = false
	elif velocity.x < 0:
		facing = -1
		sprite.flip_h = true

func do_gravity(delta:float, gravity:float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta
		if velocity.y > MAX_FALL_SPEED:
			velocity.y = MAX_FALL_SPEED

#endregion

#region STATE CHANGING HANDLERS

func handle_landing() -> bool:
	if is_on_floor():
		jumps = 0
		dashes = 0
		change_state(IDLE)
		return true
	return false

func handle_falling() -> bool:
	if not is_on_floor():
		coyote_timer.start(COYOTE_TIME)
		change_state(FALL)
		return true
	return false

func handle_jump() -> bool:
	if is_on_floor():
		if jumps < MAX_JUMPS:
			if keyJumpJustPressed or jump_buffer_timer.time_left > 0:
				jump_buffer_timer.stop()
				change_state(JUMP)
				return true
	else:
		#HANDLE AIR JUMPS
		if keyJumpJustPressed and jumps < MAX_JUMPS and jumps > 0:
			change_state(JUMP)
			return true
		#HANDLE COYOTE TIME JUMPS
		elif keyJumpJustPressed and jumps < MAX_JUMPS and coyote_timer.time_left > 0:
			coyote_timer.stop()
			print("coyote jump")
			change_state(JUMP)
			return true
		elif keyJumpJustPressed:
			print("set jump buffer")
			jump_buffer_timer.start(JUMP_BUFFER_TIME)
	return false

func handle_dash() -> bool:
	if keyDashJustPressed and dashes < MAX_DASHES:
		change_state(DASH)
		return true
	return false

func handle_wall_slide() -> bool:
	var colliding_left : bool = rc_left_top.is_colliding() and rc_left_bottom.is_colliding()
	var colliding_right : bool = rc_right_top.is_colliding() and rc_right_bottom.is_colliding()
	
	if wall_direction == -1 and colliding_left and keyLeftPressed:
		change_state(WALL_SLIDE)
		return true
	if wall_direction == 1 and colliding_right and keyRightPressed:
		change_state(WALL_SLIDE)
		return true
		
	return false

func handle_wall_jump() -> bool:
	if (keyJumpJustPressed or jump_buffer_timer.time_left > 0) and (wall_direction != 0):
		change_state(WALL_JUMP)
		return true
	return false
#endregion
