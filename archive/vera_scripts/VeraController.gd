class_name VeraController
extends CharacterBody2D
## VeraController — Vera Osei's complete movement and interaction controller.
## GDD-accurate parameters: 32px = 1m, 60Hz physics tick.
## Handles: run, jump, slide, wall-cling, Notary Needle activation.

# ─── Movement Constants (GDD Spec) ───────────────────────────────────────────
const RUN_SPEED        := 240.0   ## px/s
const ACCELERATION     := 1800.0  ## px/s²
const GROUND_FRICTION  := 2200.0  ## px/s²
const JUMP_VELOCITY    := -520.0  ## px/s (negative = upward in Godot)
const JUMP_HANG_SCALE  := 0.45    ## Gravity multiplier at jump apex
const JUMP_HANG_WINDOW := 0.12    ## Seconds at apex where hang applies
const COYOTE_TIME      := 0.10    ## Seconds after leaving ground where jump is valid
const JUMP_BUFFER_TIME := 0.12    ## Seconds jump input is buffered before landing
const WALL_CLING_MAX   := 1.8     ## Seconds wall cling lasts before fatigue
const WALL_SLIDE_SPEED := 60.0    ## px/s slide speed while clinging
const SLIDE_SPEED      := 320.0   ## px/s slide velocity
const SLIDE_DURATION   := 0.4     ## Seconds a slide lasts
const SLIDE_HEIGHT_MOD := 0.54    ## Collision height reduction during slide (54%)

# ─── Groups ──────────────────────────────────────────────────────────────────
## Vera is always in group "vera" so other nodes can find her.

# ─── Node References (assign in scene) ───────────────────────────────────────
@onready var sprite: Node = get_node_or_null("AnimatedSprite2D")
@onready var visual: Node2D = get_node_or_null("VeraVisual")
@onready var collision_stand: CollisionShape2D = $CollisionStand
@onready var collision_slide: CollisionShape2D = $CollisionSlide
@onready var wall_cling_ray_left: RayCast2D = $WallClingRayLeft
@onready var wall_cling_ray_right: RayCast2D = $WallClingRayRight
@onready var needle_range: Area2D = $NotaryNeedleRange
@onready var coyote_timer: Timer = $CoyoteTimer
@onready var jump_buffer_timer: Timer = $JumpBufferTimer

# ─── State Tracking ──────────────────────────────────────────────────────────
enum MoveState { RUNNING, AIRBORNE, SLIDING, WALL_CLINGING, DEAD, NEGOTIATING }
var move_state: MoveState = MoveState.AIRBORNE

var _wall_cling_timer: float = 0.0
var _slide_timer: float = 0.0
var _jump_hang_timer: float = 0.0
var _is_coyote_valid: bool = false
var _jump_buffered: bool = false
var _was_on_floor_last_frame: bool = false
var _facing_right: bool = true

## Carried hazard (for riding bound hazards)
var _carried_by: Node = null   ## Set by bound hazard when Vera rides it

func _ready() -> void:
	add_to_group("vera")
	_setup_timers()
	GameState.vera_died.connect(_on_vera_died)
	OathEngine.negotiation_started.connect(_on_negotiation_started)
	OathEngine.negotiation_ended.connect(_on_negotiation_ended)

func _setup_timers() -> void:
	if not coyote_timer:
		coyote_timer = Timer.new()
		coyote_timer.one_shot = true
		add_child(coyote_timer)
	coyote_timer.wait_time = COYOTE_TIME
	coyote_timer.timeout.connect(func(): _is_coyote_valid = false)

	if not jump_buffer_timer:
		jump_buffer_timer = Timer.new()
		jump_buffer_timer.one_shot = true
		add_child(jump_buffer_timer)
	jump_buffer_timer.wait_time = JUMP_BUFFER_TIME
	jump_buffer_timer.timeout.connect(func(): _jump_buffered = false)

# ─── Physics Process ─────────────────────────────────────────────────────────
func _physics_process(delta: float) -> void:
	if move_state == MoveState.DEAD or move_state == MoveState.NEGOTIATING:
		return

	_handle_coyote_time()
	_handle_gravity(delta)
	_handle_horizontal_movement(delta)
	_handle_jump()
	_handle_slide(delta)
	_handle_wall_cling(delta)
	_update_animation()
	move_and_slide()
	_was_on_floor_last_frame = is_on_floor()

# ─── Input Process ───────────────────────────────────────────────────────────
func _unhandled_input(event: InputEvent) -> void:
	if move_state == MoveState.DEAD:
		return

	if event.is_action_pressed("jump"):
		_jump_buffered = true
		jump_buffer_timer.start()

	if event.is_action_pressed("notary_needle"):
		_try_begin_negotiation()

	if event.is_action_pressed("slide") and is_on_floor():
		_start_slide()

# ─── Gravity ─────────────────────────────────────────────────────────────────
func _handle_gravity(delta: float) -> void:
	if is_on_floor():
		return

	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")

	## Apply jump hang at apex
	if abs(velocity.y) < 50.0 and move_state == MoveState.AIRBORNE:
		_jump_hang_timer += delta
		if _jump_hang_timer <= JUMP_HANG_WINDOW:
			gravity *= JUMP_HANG_SCALE
	else:
		_jump_hang_timer = 0.0

	## Wall cling reduces gravity
	if move_state == MoveState.WALL_CLINGING:
		velocity.y += gravity * 0.3 * delta
		velocity.y = minf(velocity.y, WALL_SLIDE_SPEED)
	else:
		velocity.y += gravity * delta

# ─── Horizontal Movement ─────────────────────────────────────────────────────
func _handle_horizontal_movement(delta: float) -> void:
	if move_state == MoveState.SLIDING:
		return  ## Slide handles its own horizontal velocity

	var direction: float = Input.get_axis("move_left", "move_right")

	if direction != 0.0:
		_facing_right = direction > 0.0
		if sprite and "flip_h" in sprite:
			sprite.flip_h = not _facing_right
		velocity.x = move_toward(velocity.x, direction * RUN_SPEED, ACCELERATION * delta)
	else:
		## Apply ground friction or air damping
		var friction: float = GROUND_FRICTION if is_on_floor() else ACCELERATION * 0.3
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

# ─── Jump ────────────────────────────────────────────────────────────────────
func _handle_jump() -> void:
	var can_jump: bool = is_on_floor() or _is_coyote_valid

	if _jump_buffered and can_jump:
		velocity.y = JUMP_VELOCITY
		_jump_buffered = false
		_is_coyote_valid = false
		move_state = MoveState.AIRBORNE
		jump_buffer_timer.stop()

	## Variable jump height — releasing jump early cuts height
	if Input.is_action_just_released("jump") and velocity.y < 0:
		velocity.y *= 0.5

# ─── Coyote Time ─────────────────────────────────────────────────────────────
func _handle_coyote_time() -> void:
	if _was_on_floor_last_frame and not is_on_floor():
		_is_coyote_valid = true
		coyote_timer.start()
	if is_on_floor():
		_is_coyote_valid = false

# ─── Slide ───────────────────────────────────────────────────────────────────
func _start_slide() -> void:
	if move_state == MoveState.SLIDING:
		return
	move_state = MoveState.SLIDING
	_slide_timer = 0.0
	## Reduce collision height
	collision_stand.disabled = true
	collision_slide.disabled = false
	## Apply slide velocity in facing direction
	velocity.x = SLIDE_SPEED * (1.0 if _facing_right else -1.0)

func _handle_slide(delta: float) -> void:
	if move_state != MoveState.SLIDING:
		return
	_slide_timer += delta
	if _slide_timer >= SLIDE_DURATION:
		_end_slide()

func _end_slide() -> void:
	move_state = MoveState.RUNNING if is_on_floor() else MoveState.AIRBORNE
	collision_stand.disabled = false
	collision_slide.disabled = true

# ─── Wall Cling ──────────────────────────────────────────────────────────────
func _handle_wall_cling(delta: float) -> void:
	if is_on_floor():
		_wall_cling_timer = 0.0
		if move_state == MoveState.WALL_CLINGING:
			move_state = MoveState.RUNNING
		return

	var touching_wall_left: bool = wall_cling_ray_left.is_colliding()
	var touching_wall_right: bool = wall_cling_ray_right.is_colliding()
	var pressing_into_wall: bool = (
		(touching_wall_left and Input.is_action_pressed("move_left")) or
		(touching_wall_right and Input.is_action_pressed("move_right"))
	)

	if pressing_into_wall and _wall_cling_timer < WALL_CLING_MAX:
		move_state = MoveState.WALL_CLINGING
		_wall_cling_timer += delta
		## Wall jump
		if _jump_buffered:
			var wall_jump_dir: float = 1.0 if touching_wall_left else -1.0
			velocity.x = RUN_SPEED * wall_jump_dir
			velocity.y = JUMP_VELOCITY * 0.9
			_jump_buffered = false
			move_state = MoveState.AIRBORNE
			_wall_cling_timer = 0.0
	else:
		if move_state == MoveState.WALL_CLINGING:
			move_state = MoveState.AIRBORNE

# ─── Animation ───────────────────────────────────────────────────────────────
func _update_animation() -> void:
	if not sprite or not sprite.sprite_frames:
		return
	match move_state:
		MoveState.RUNNING:
			if abs(velocity.x) > 10.0:
				sprite.play("run")
			else:
				sprite.play("idle")
		MoveState.AIRBORNE:
			if velocity.y < 0:
				sprite.play("jump")
			else:
				sprite.play("fall")
		MoveState.SLIDING:
			sprite.play("slide")
		MoveState.WALL_CLINGING:
			sprite.play("wall_cling")
		MoveState.NEGOTIATING:
			sprite.play("negotiate")

# ─── Notary Needle Activation ─────────────────────────────────────────────────
func _try_begin_negotiation() -> void:
	## Find the nearest hazard within NEEDLE_CONE_RADIUS and begin negotiation.
	if OathEngine.is_negotiating:
		return
	var nearest: Node = _find_nearest_negotiable_hazard()
	if nearest:
		OathEngine.begin_negotiation(nearest)

func _find_nearest_negotiable_hazard() -> Node:
	var potential_hazards: Array = needle_range.get_overlapping_bodies()
	potential_hazards.append_array(needle_range.get_overlapping_areas())
	var nearest: Node = null
	var nearest_dist: float = INF
	for node in potential_hazards:
		if node.is_in_group("hazard") and node.has_method("get_hazard_id"):
			var dist: float = global_position.distance_to(node.global_position)
			if dist < nearest_dist:
				nearest_dist = dist
				nearest = node
	return nearest

# ─── Damage & Death ──────────────────────────────────────────────────────────
func take_damage(amount: float, source: String = "hazard") -> void:
	if move_state == MoveState.DEAD:
		return
	GameState.damage_vera(amount, source)

func _on_vera_died(_cause: String) -> void:
	move_state = MoveState.DEAD
	velocity = Vector2.ZERO
	if sprite and sprite.sprite_frames:
		sprite.play("death")

# ─── Oath Interactions ───────────────────────────────────────────────────────
func _on_negotiation_started(_hazard: Node) -> void:
	move_state = MoveState.NEGOTIATING
	velocity = Vector2.ZERO

func _on_negotiation_ended(_hazard: Node, _was_sealed: bool) -> void:
	move_state = MoveState.RUNNING if is_on_floor() else MoveState.AIRBORNE

func set_carried_by(carrier: Node) -> void:
	_carried_by = carrier

func release_from_carrier() -> void:
	_carried_by = null
