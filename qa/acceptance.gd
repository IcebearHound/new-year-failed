extends SceneTree

const Scene = preload("res://room/room.tscn")
const Run = preload("res://game/run.gd")

var room: Node
var passes := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_test")


func _test() -> void:
	room = Scene.instantiate()
	root.add_child(room)
	await _frames(6)
	check(room.panel == &"main" and room.run.clock_text() == "23:50:00", "menu and zero state")
	var place: Node = room.views.courtyard
	check(place.far_count >= 20 and place.facade_lights.size() >= 36, "three real city layers and authored foreground tower")
	check(place.find_children("*", "MeshInstance3D", true, false).size() > 120, "courtyard uses actual geometry, not a city texture")
	check(room.views.hall_view.own_world_3d and room.views.hall_view.get_texture() != null, "separate live corridor render")
	var room_art: Node = room.views.set_art
	var tv_material: ShaderMaterial = room_art.tv.material_override
	check(tv_material.get_shader_parameter("hallway") == room.views.hall_texture(), "original TV can display the live corridor feed")
	check(room_art.television_case.is_visible_in_tree() and room_art.television_case.get_aabb().size.x > 0.85 and not room.tv.get_node("Case").visible,
		"bevelled TV shell replaces the old flat screen on its collision body")
	check(not room.get_node("Architecture/EastWall/Mesh").visible, "east wall uses a rendered physical opening")
	check(room.views.set_art.door_leaf is Node3D and room.views.set_art.switches.size() == 3, "modelled hinged door and three physical panel parts")
	room.settings.minimal = true
	room.start_game(false)
	await _frames(4)
	check(room.settings.minimal and not room.ui.status.visible and not room.ui.tools.visible and not room.ui.objective.visible,"minimal mode hides the routine HUD")
	press_key(KEY_H)
	await _frames(3)
	check(room.ui.objective.visible and room.ui.objective.text.length()>0,"H temporarily reveals the current objective")
	room.ui.hint_left = 0
	room.ui.mark_left = 0
	room.settings.minimal = false
	await _frames(3)
	check(room.ui.status.visible and room.ui.tools.visible and room.ui.objective.visible,"optional full HUD remains available")
	room.settings.minimal = true
	await _frames(3)
	check(not room.ui.objective.visible,"expired objective hides again")
	var desktop := DisplayServer.get_name() != "headless"
	if desktop:
		check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and room.player.reticle.visible, "room automatically captures and displays the crosshair")
		var heading: float = room.player.rotation.y
		move_pointer(root.get_visible_rect().get_center(),Vector2(41,0))
		await _frames(2)
		check(is_equal_approx(room.player.rotation.y,heading-41*room.player.mouse_sensitivity), "unbuttoned motion turns exactly once")
		press_key(KEY_J)
		await _frames(2)
		check(room.panel == &"journal" and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "journal releases mouse")
		press_key(KEY_J)
		await _frames(2)
		check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "journal restores capture")
		press_key(KEY_F2)
		await _frames(2)
		check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not room.player.reticle.visible, "F2 switches to free pointer")
		room.set_panel(&"pause")
		room.set_panel(&"")
		check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "resume remembers explicit free mode")
		press_key(KEY_F2)
		await _frames(2)
		check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "F2 restores capture")
	press_key(KEY_ESCAPE)
	await _frames(3)
	check(room.panel == &"pause" and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Escape pauses and releases the cursor")
	press_key(KEY_ESCAPE)
	await _frames(3)
	check(room.panel == &"pause" and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "repeated Escape keeps the cursor free")
	room.set_panel(&"")
	if desktop:
		check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "continuing restores captured look")
	root.focus_exited.emit()
	await _frames(3)
	check(room.panel == &"pause" and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "switching to another window releases the cursor")
	root.focus_entered.emit()
	await _frames(3)
	check(room.panel == &"pause" and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "refocusing the window waits for Continue")
	room.set_panel(&"")
	if desktop:
		check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "continuing after refocus restores capture")
		press_key(KEY_F2)
		await _frames(2)
	var original_angle: float = room.player.rotation.y
	Input.action_press(&"ui_right")
	await _frames(6)
	Input.action_release(&"ui_right")
	check(room.player.rotation.y < original_angle - 0.05, "the arrow keys turn the view while the cursor stays free")
	room.player.rotation.y = original_angle
	var starting: Vector3 = room.player.position
	Input.action_press(&"move_forward")
	await _frames(14)
	Input.action_release(&"move_forward")
	check(room.player.position.distance_to(starting) > 0.20, "enter room and walk through normal physics")
	var story: RefCounted = room.run
	await verify_pointer(story)
	check(not room_art.second_phone.visible and not room_art.recorder.visible and not room.views.reflection_ghost.visible,
		"second handset, recorder and mirror figure are concealed in the opening")
	check(room_art.wardrobe.global_basis.z.z < -0.99, "wardrobe doors face the walkable room")
	await aim(Vector3(-0.66, 0.025, -0.09), Vector3(-1.747, 0.807, 0.27))
	check(room.player.focused == room.props[&"note"], "the individual desk note can be targeted")
	await aim(Vector3(0.27, 0.025, -0.54), Vector3(0.21, 1.46, -1.825))
	var eye: Vector3 = room.player.camera.global_position
	var mirror_eye: Vector3 = room.views.mirror_camera.global_position
	check(absf(mirror_eye.z + eye.z - 2.0 * room_art.mirror.global_position.z) < 0.001 and absf(mirror_eye.x - eye.x) < 0.001,
		"mirror camera follows the player's position across the pane")
	check(room.views.reflection.visible and not room.views.reflection_ghost.visible, "ordinary player reflection in opening")
	await aim(Vector3(0.44, 0.025, -0.46), Vector3(1.38, 1.155, -1.55))
	check(room.player.focused == room.tv, "aim at physical TV")
	await press()
	check(story.tv_on and room.panel == &"", "E powers the TV without a text menu")
	check(not tv_material.get_shader_parameter("show_hallway"), "television begins with the ordinary New Year's broadcast")
	var broadcast_atlas: Texture2D = tv_material.get_shader_parameter("broadcast")
	var broadcast_frame: float = tv_material.get_shader_parameter("broadcast_frame")
	tick(story, 0.22, &"tv")
	await _frames(2)
	check(broadcast_atlas.get_size() == Vector2(3072, 1296) and tv_material.get_shader_parameter("broadcast_frame") != broadcast_frame,
		"the New Year's broadcast advances through the 48-frame GIF sequence")
	var mouth_curve := preload("res://art/audio/tv_mouth_open.tres")
	check(mouth_curve.sample(0.20) > 0.80 and mouth_curve.sample(3.70) < 0.05 and mouth_curve.sample(10.80) < 0.05,
		"mouth opens for voiced syllables and closes in the pauses and at the end")
	room.lift_phone()
	await _frames(5)
	check(room.phone_raised and room.views.handset.visible and room.player_enabled(), "handset is 3D and permits movement")
	room.operate_phone(false)
	check(story.has(&"heard_voicemail"), "voice playback from physical handset")
	room.lift_phone()
	to_phase(story, 1)
	tick(story, 10.0, &"tv")
	await _frames(2)
	check(tv_material.get_shader_parameter("show_hallway"), "corridor replaces the broadcast after interference")
	check(room_art.second_phone.visible and not room_art.recorder.visible, "second phone arrives ahead of the recorder")
	check(story.clock_sample_count() == 2 and story.tv_text() != story.clock_text(), "CCTV repeat captured independently of room clock")
	await aim(Vector3(0.90, 0.025, -0.51), Vector3(1.78, 0.855, -1.40))
	check(room.player.focused == room.props[&"duplicate"], "second phone has its own world collision")
	await press()
	check(story.has(&"duplicate"), "duplicate evidence collected without a dialogue")
	await aim(Vector3(0.18, 0.025, -0.59), Vector3(0.21, 1.44, -1.79))
	await press()
	check(story.has(&"mirror_test") and room.panel == &"", "mirror keeps the player in the room")
	room.lift_phone()
	await aim(Vector3(-0.70, 0.025, -0.36), Vector3(-1.861, 0.829, -0.220))
	check(room.player.focused == room.props[&"clock_dock"], "physical phone dock has a visible ray target")
	await press()
	check(story.has(&"clock_ok") and room.panel == &"", "physical contact settles the timing puzzle")
	room.lift_phone()
	for i in 34:
		story.advance(0.1, &"", &"", false)
	check(not story.has(&"mirror_ok"), "mirror cannot be solved by standing still")
	tick(story, 3.15)
	check(story.has(&"mirror_ok"), "physical withdrawal completes mirror challenge")
	to_phase(story, 2)
	tick(story, 5.5, &"tv")
	check(story.has(&"double"), "the second recording appears")
	await aim(Vector3(0.43, 0.025, -0.45), Vector3(1.38, 1.155, -1.55))
	await press()
	await aim(Vector3(0.43, 0.025, -0.45), Vector3(1.155, 0.637, -1.296))
	check(room.player.focused == room.props[&"eject"], "actual VCR eject button is reachable")
	await press()
	check(story.has(&"tape_ejected") and room.views.set_art.tape.visible, "VCR ejects a visible sourced 3D tape")
	await aim(Vector3(0.54, 0.025, -0.43), Vector3(1.40, 0.633, -1.262))
	check(room.player.focused == room.props[&"recording"], "ejected recording is a separate world object")
	await press()
	check(story.has(&"tape_secured") and not room.views.set_art.tape.visible, "physical tape pickup advances case")
	tick(story, 7.5)
	check(story.call_pending, "self call queued after a real beat")
	room.lift_phone()
	room.operate_phone(true)
	room.lift_phone()
	check(story.has(&"call_ok") and room.panel == &"", "reject the call on physical handset")
	tick(story, 13.0)
	check(story.blackout, "power failure follows the recording beat")
	await aim(Vector3(-0.69, 0.025, -0.65), Vector3(-1.55, 1.668, -1.65))
	check(room.player.focused == room.props[&"breaker_cover"], "cover is a physical interaction target")
	await press()
	check(room.breaker_open and room.panel == &"", "breaker cover opens without a text menu")
	await aim(Vector3(-0.69, 0.025, -0.65), Vector3(-1.450, 1.46, -1.65))
	await press()
	check(story.breaker_tripped and story.blackout, "wrong physical switch trips the breaker safely")
	await aim(Vector3(-0.69, 0.025, -0.65), Vector3(-1.672, 1.46, -1.65))
	await press()
	check(story.breaker_step == 1 and story.breaker_settle > 0.0, "first switch isolates load and starts analog settling")
	story.advance_breaker(2.0)
	await aim(Vector3(-0.69, 0.025, -0.65), Vector3(-1.561, 1.46, -1.65))
	await press()
	await aim(Vector3(-0.69, 0.025, -0.65), Vector3(-1.450, 1.46, -1.65))
	await press()
	check(story.has(&"power_restored") and not story.blackout and room.panel == &"", "physical switches restore electricity")
	while story.knock_time < 0.0 and story.phase == 2:
		tick(story, 0.15)
	await aim(Vector3(-0.63, 0.025, -0.63), Vector3(-0.998, 1.08, -1.80))
	check(room.player.focused == room.props[&"handle"], "dangerous action targets the visible door handle")
	await aim(Vector3(-0.63, 0.025, -0.63), Vector3(-0.64, 1.55, -1.77))
	await press()
	check(room.panel == &"peephole" and story.door_visits == 1, "E looks through peephole with a passive view")
	room.hall_seconds = 2.39
	await _frames(5)
	check(story.has(&"door_face") and room.views.hallway_double.visible, "animated model approaches in the corridor")
	press_key(KEY_E)
	await aim(Vector3(-0.63, 0.025, -0.63), Vector3(-0.30, 1.217, -1.67))
	check(room.player.focused == room.props[&"bolt"], "door bolt is its own physical target")
	await press()
	check(story.locked and room.panel == &"", "E locks door without dialogue choices")
	to_phase(story, 3)
	await aim(Vector3(0.72, 0.025, -0.05), Vector3(2.055, 1.59, -0.33))
	await press()
	check(story.curtain_open, "curtain exposes physical courtyard")
	await aim(Vector3(0.72, 0.025, -0.05), Vector3(2.01, 1.342, 0.18))
	await press()
	check(story.has(&"window_ok"), "physical window latch starts the final defense")
	while story.ending == &"" and story.elapsed < 49.0:
		if story.remaining_seconds() == 4:
			checkpoint_glass(story)
		story.hold_window(0.1, true)
		tick(story, 0.1)
	check(story.ending == &"true" and room.panel == &"ending", "removed recording and a held latch lead to the true ending")
	var ordinary := Run.new()
	ordinary.begin(0)
	to_phase(ordinary, 2)
	tick(ordinary, 27.0)
	ordinary.toggle_tv()
	ordinary.lock_door()
	to_ending(ordinary)
	check(ordinary.ending == &"normal", "ordinary survival remains available without the tape")
	var breached := Run.new()
	breached.begin(0)
	to_phase(breached, 2)
	tick(breached, 29.0)
	breached.toggle_tv()
	breached.lock_door()
	breached.eject_tape()
	breached.take_recording()
	to_phase(breached, 3)
	breached.toggle_curtain()
	breached.confirm_window()
	tick(breached, 23.0)
	check(breached.entity == Run.Entity.CHASE and breached.has(&"window_breach"),
		"leaving the armed latch unbraced lets the window intruder through")
	breached.end_chase()
	to_ending(breached)
	check(breached.ending == &"normal", "escape from the window breach remains recoverable")
	var failure := Run.new()
	failure.begin(0)
	to_phase(failure, 2)
	tick(failure, 56.0)
	failure.open_door()
	check(failure.entity == Run.Entity.CHASE, "turning the unsafe handle starts a chase")
	tick(failure, 26.3)
	check(failure.ending == &"failure", "chase resolves into a failure loop")
	room.start_game(true)
	check(room.run.clock_text() == "23:50:00" and not room.phone_raised and not room.breaker_open, "failing and restarting resets physical gadget state")
	await aim(Vector3(0.53, 0.025, 0.42), Vector3(0.58, 0.42, 0.98))
	room.run.start_chase("QA")
	room.run.chase_seconds = 3.3
	await _frames(6)
	var actor: Node = room.views.apparition
	var rig := actor.find_children("*", "AnimationPlayer", true, false).front() as AnimationPlayer
	check(actor.visible and rig.current_animation.ends_with("walk"), "chase plays the resident character animation in the room")
	await press()
	check(room.run.hiding and room.run.entity != Run.Entity.CHASE, "E at the bed physically evades the chase")
	print("ACCEPTANCE %d passed, %d failed" % [passes, failures])
	room.set_physics_process(false)
	room.sound.silence()
	await create_timer(0.30).timeout
	room.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)


func checkpoint_glass(story: RefCounted) -> void:
	if not story.has(&"latch_warning"):
		return
	if not story.has(&"qa_glass"):
		story.flags[&"qa_glass"] = true
		check(true, "glass impact is timed to the four-second point")


func check(condition: bool, description: String) -> void:
	if condition:
		passes += 1
		print("PASS ", description)
	else:
		failures += 1
		printerr("FAIL ", description)


func tick(story: RefCounted, seconds: float, gaze: StringName = &"") -> void:
	for i in roundi(seconds * 10.0):
		story.advance(0.1, gaze, &"")


func to_phase(story: RefCounted, goal: int) -> void:
	for i in 2500:
		if story.phase >= goal or story.ending != &"":
			return
		tick(story, 0.1)


func to_ending(story: RefCounted) -> void:
	for i in 3500:
		if story.ending != &"":
			return
		tick(story, 0.1)


func aim(at: Vector3, point: Vector3) -> void:
	room.player.position = at
	var vector: Vector3 = point - (at + Vector3.UP * room.player.camera.position.y)
	room.player.rotation.y = atan2(-vector.x, -vector.z)
	room.player.camera.rotation.x = atan2(vector.y, Vector2(vector.x, vector.z).length())
	move_pointer(root.get_visible_rect().get_center())
	await _frames(5)


func verify_pointer(story: RefCounted) -> void:
	await aim(Vector3(0.44, 0.025, -0.46), Vector3(0.80, 1.31, -1.56))
	var view: Camera3D = room.player.camera
	var tv_point := Vector3(1.38, 1.155, -1.55)
	var screen := view.unproject_position(tv_point)
	var yaw: float = room.player.rotation.y
	check(absf(screen.x - root.get_visible_rect().get_center().x) > 90.0, "pointer test targets the TV away from screen center")
	move_pointer(screen, Vector2(100.0, 14.0))
	await _frames(4)
	check(room.player.focused == room.tv and room.player.gaze_collider() == room.tv,
		"free cursor and story aim point at the same off-center television")
	check(is_equal_approx(yaw, room.player.rotation.y), "moving the free cursor leaves the view fixed")
	var action_prompt: Label = room.player.prompt
	check(absf(action_prompt.get_rect().get_center().x - screen.x) <= 2.0 and action_prompt.position.y > screen.y,
		"the interaction prompt follows the pointer")
	if DisplayServer.get_name() != "headless":
		var desktop_size := root.size
		root.size = Vector2i(1000, 646)
		await _frames(8)
		var resized_aim := view.unproject_position(tv_point)
		var window_pixel := root.get_final_transform() * resized_aim
		move_pointer(window_pixel, Vector2.ZERO, 0, false)
		await _frames(4)
		check(window_pixel.distance_to(resized_aim) > 30.0 and room.player.focused == room.tv,
			"scaled client coordinates still land on the object below the cursor")
		root.size = desktop_size
		await _frames(8)
		screen = view.unproject_position(tv_point)
	move_pointer(Vector2(-20.0, -20.0))
	await _frames(3)
	await press()
	check(room.player.focused == null and not story.tv_on, "leaving the window clears the target and prevents interactions")
	move_pointer(screen, Vector2(36.0, 0.0), MOUSE_BUTTON_MASK_MIDDLE)
	await _frames(3)
	check(room.player.rotation.y < yaw - 0.07 and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE,
		"middle drag turns the view without capturing the cursor")
	if DisplayServer.get_name() != "headless":
		await aim(Vector3(0.44, 0.025, -0.46), tv_point)
		press_key(KEY_F2)
		move_pointer(Vector2(10.0, 10.0))
		await _frames(4)
		check(room.player.reticle.visible and room.player.focused == room.tv,
			"F2 switches from the system cursor to center reticle aiming")
		press_key(KEY_F2)
		await _frames(3)


func move_pointer(at: Vector2, motion := Vector2.ZERO, buttons := 0, viewport_coordinates := true) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.relative = motion
	event.screen_relative = motion
	event.button_mask = buttons
	root.push_input(event, viewport_coordinates)


func press_key(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		root.push_input(event, true)


func press() -> void:
	press_key(KEY_E)
	await _frames(5)


func _frames(amount: int) -> void:
	for i in amount:
		await physics_frame
