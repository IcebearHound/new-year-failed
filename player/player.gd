extends CharacterBody3D

@export_range(0.5, 5.0, 0.1) var walk_speed: float = 2.4
@export_range(0.0005, 0.01, 0.0001) var mouse_sensitivity: float = 0.0025

const Interactable = preload("res://interaction/bpi_interactable.gd")

const RETICLE_IDLE := Color(0.94, 0.94, 0.94, 0.88)
const RETICLE_FOCUSED := Color(1.0, 0.84, 0.51, 1.0)
const KEYBOARD_LOOK_SPEED := 1.8
const INTERACTION_RANGE := 2.2
const GAZE_RANGE := 12.0
const AIM_MASK := 5

var focused: Interactable
var interaction_requested: bool = false
var game: Node
var moving := false
var sprinting := false
var crouching := false
var step_time := 0.0
var headlamp: SpotLight3D
var pointer_position := Vector2.INF
var capture_requested := true
var control_enabled := false

@onready var reticle: ColorRect = %Reticle
@onready var prompt: Label = %Prompt
@onready var controls: Label = %Controls
@onready var camera: Camera3D = %ViewCamera


func _ready() -> void:
	controls.hide()
	headlamp = SpotLight3D.new()
	headlamp.light_color = Color(0.69, 0.81, 1.0)
	headlamp.light_energy = 1.34
	headlamp.spot_attenuation = 1.15
	headlamp.spot_range = 4.0
	headlamp.spot_angle = 35.0
	headlamp.hide()
	camera.add_child(headlamp)
	get_window().focus_entered.connect(_apply_mouse_mode)
	get_window().mouse_entered.connect(_sync_pointer)
	get_window().mouse_exited.connect(_clear_pointer)
	get_viewport().size_changed.connect(_sync_pointer)
	_sync_pointer()


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		pointer_position = event.position
	# Captured motion must also pass through HUD controls under the crosshair.
	if event is InputEventMouseMotion and control_enabled and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(event.screen_relative * mouse_sensitivity)


func _unhandled_input(event: InputEvent) -> void:
	if game == null or not game.player_enabled():
		return

	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			return
		if (event.button_mask & MOUSE_BUTTON_MASK_MIDDLE) != 0 or (not game.phone_raised and event.button_mask & MOUSE_BUTTON_MASK_RIGHT):
			_look(event.screen_relative * mouse_sensitivity)
	elif event.is_action_pressed(&"interact") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not game.phone_raised):
		interaction_requested = true
		get_viewport().set_input_as_handled()


func _look(radians: Vector2) -> void:
	rotate_y(-radians.x)
	camera.rotation.x = clampf(camera.rotation.x - radians.y, deg_to_rad(-85.0), deg_to_rad(85.0))


func set_control(enabled: bool) -> void:
	control_enabled = enabled
	prompt.visible = enabled
	interaction_requested = false
	_apply_mouse_mode()


func _apply_mouse_mode() -> void:
	# Menus temporarily suspend capture without changing the player's F2 choice.
	var capture := control_enabled and capture_requested and get_window().has_focus()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE
	_sync_pointer()
	reticle.visible = control_enabled and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


func toggle_mouse_lock() -> void:
	capture_requested = not capture_requested
	_apply_mouse_mode()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	var movement := Vector2.ZERO
	var enabled: bool = game != null and game.player_enabled()
	if enabled:
		movement = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		var keyboard_look := Input.get_vector(&"ui_left", &"ui_right", &"ui_up", &"ui_down")
		_look(keyboard_look * delta * KEYBOARD_LOOK_SPEED)
	sprinting = enabled and Input.is_physical_key_pressed(KEY_SHIFT)
	crouching = enabled and Input.is_physical_key_pressed(KEY_CTRL)
	var speed := walk_speed
	if crouching:
		speed *= 0.58
	elif sprinting:
		speed *= 1.50
	var direction := global_basis * Vector3(movement.x, 0.0, movement.y)
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	move_and_slide()
	moving = get_real_velocity().length_squared() > 0.14 and movement.length_squared() > 0.1
	var eye_height := 1.07 if crouching else 1.62
	if game != null and game.run.hiding:
		eye_height = 0.39
	camera.position.y = lerpf(camera.position.y, eye_height, minf(1.0, delta * 11.0))
	if moving and is_on_floor():
		step_time += delta
		if step_time >= (0.29 if sprinting else 0.44):
			step_time = 0.0
			game.footstep(crouching)
	else:
		step_time = 0.19

	_update_interaction()


func _update_interaction() -> void:
	var enabled: bool = game != null and game.player_enabled()
	var locked := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var aim_position := _aim_position()
	var target: Interactable
	if enabled:
		target = _collider_at(aim_position, INTERACTION_RANGE) as Interactable

	if focused != target:
		if is_instance_valid(focused):
			focused.on_focus_end(self)
		focused = target
		if is_instance_valid(focused):
			focused.on_focus_begin(self)

	var available := is_instance_valid(focused) and focused.can_interact(self)
	if interaction_requested and available:
		focused.interact(self)
		available = is_instance_valid(focused) and focused.can_interact(self)
	interaction_requested = false

	reticle.visible = control_enabled and locked
	reticle.color = RETICLE_FOCUSED if available else RETICLE_IDLE
	prompt.text = ""
	if available:
		var minimal: bool = game.settings.minimal and game.ui.hint_left <= 0.
		if minimal:
			var action: StringName = focused.action if focused != game.tv else &"tv"
			prompt.text = {&"handle":"E  开门", &"peephole":"E  猫眼", &"bolt":"E  反锁" if not game.run.locked else "E  解锁", &"clock_dock":"E  校时", &"eject":"E  退带"}.get(action,"E")
			if action == &"tv" and game.run.tv_recording:
				prompt.text = "●  REC    E  停止"
			elif action == &"clock" and game.run.phase > 0 and not game.run.has(&"clock_ok"):
				prompt.text = "E  校时"
			if game.run.has(&"window_ok") or game.lanterns_visible():
				prompt.text = ""
		else:
			prompt.text = "E  ·  " + focused.get_interaction_text()
	if available:
		var view := get_viewport().get_visible_rect()
		var below := Vector2(-prompt.size.x * 0.5, 47.0 if locked else 19.0)
		prompt.position = (aim_position + below).clamp(view.position, (view.end - prompt.size).max(view.position))


func gaze_collider() -> Node:
	return _collider_at(_aim_position(), GAZE_RANGE)


func _sync_pointer() -> void:
	pointer_position = get_viewport().get_mouse_position()


func _clear_pointer() -> void:
	pointer_position = Vector2.INF


func _aim_position() -> Vector2:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return get_viewport().get_visible_rect().get_center()
	return pointer_position


func _collider_at(point: Vector2, distance: float) -> Node:
	if not get_viewport().get_visible_rect().has_point(point):
		return null
	var start := camera.project_ray_origin(point)
	var end := start + camera.project_ray_normal(point) * distance
	var query := PhysicsRayQueryParameters3D.create(start, end, AIM_MASK)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.get("collider") as Node

func center_pointer() -> void:
	pointer_position = get_viewport().get_visible_rect().get_center()
	if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and DisplayServer.get_name() != "headless":
		get_viewport().warp_mouse(pointer_position)
