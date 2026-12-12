extends SceneTree

const Room = preload("res://room/room.tscn")

var room: Node
var start_msec := 0
var last_action := 0
var longest_wait := 0
var views := ""


func _initialize() -> void:
	call_deferred("_play")


func _play() -> void:
	views = OS.get_environment("NYF_PLAY_VIEWS")
	room = Room.instantiate()
	root.add_child(room)
	await _delay(0.45)
	start_msec = Time.get_ticks_msec()
	if not await _click("进入房间"):
		return
	if DisplayServer.get_name() != "headless":
		if not _require(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "entering the room captures the mouse"):
			return
		await _key(KEY_F2)
		if not _require(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "F2 releases the mouse"):
			return
		await _key(KEY_F2)
		if not _require(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "F2 locks the mouse on request"):
			return
	await _key(KEY_ESCAPE)
	if not _require(room.panel == &"pause" and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Escape opens pause and frees the Windows cursor"):
		return
	if not await _click("继续游戏"):
		return
	if DisplayServer.get_name() != "headless":
		if not _require(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Continue captures the mouse"):
			return
	room.run.phase_changed.connect(func(phase: int) -> void: _log("phase %d %s" % [phase + 1, room.run.clock_text()]))
	room.run.beat_started.connect(func(id: StringName) -> void: _log("event %s" % id))
	var tv_pos := Vector3(0.49, 0.0, -0.42)
	var screen := Vector3(1.38, 1.15, -1.545)
	if not await _use(&"tv", tv_pos, screen):
		return
	await _key(KEY_TAB)
	await _key(KEY_R)
	await _key(KEY_J)
	if not _require(room.panel == &"journal", "J opens received messages"):
		return
	await _key(KEY_J)
	await _key(KEY_TAB)
	if not await _wait_for(func() -> bool: return room.run.phase == 1, 45.0, "first disturbance"):
		return
	if not await _face_prop(&"tv", tv_pos, screen):
		return
	if not await _wait_for(func() -> bool: return room.run.clock_sample_count() == 2, 19.0, "television shows the same seven seconds"):
		return
	if not await _use(&"duplicate", Vector3(0.89, 0.0, -0.52), Vector3(1.78, 0.855, -1.40)):
		return
	if not await _use(&"mirror", Vector3(0.28, 0.0, -0.54), Vector3(0.21, 1.44, -1.79)):
		return
	await _key(KEY_TAB)
	if not await _use(&"clock_dock", Vector3(-0.69, 0.0, -0.36), Vector3(-1.861, 0.83, -0.22)):
		return
	await _key(KEY_TAB)
	if not _require(room.run.has(&"clock_ok"), "physical dock calibrated clock"):
		return
	if not await _walk(Vector3(-0.54, 0.0, 0.36)):
		return
	if not await _wait_for(func() -> bool: return room.run.has(&"mirror_ok"), 7.0, "mirror retreat"):
		return
	await _finish_story(tv_pos, screen)


func _finish_story(tv_pos: Vector3, screen: Vector3) -> void:
	if not await _wait_for(func() -> bool: return room.run.phase == 2, 90.0, "recorded double"):
		return
	if not await _face_prop(&"tv", tv_pos, screen):
		return
	if not await _wait_for(func() -> bool: return room.run.has(&"double"), 19.0, "double on tape"):
		return
	await _key(KEY_E)
	if not await _use(&"eject", tv_pos, Vector3(1.155, 0.637, -1.296)):
		return
	if not await _use(&"recording", tv_pos, Vector3(1.40, 0.633, -1.262)):
		return
	if not _require(room.run.has(&"tape_secured"), "recording ejected and taken from the VCR"):
		return
	if not await _wait_for(func() -> bool: return room.run.call_pending, 22.0, "telephone impersonation"):
		return
	if not await _resolve_call():
		return
	if not await _wait_for(func() -> bool: return room.run.blackout, 37.0, "blackout"):
		return
	var electrical := Vector3(-0.71, 0.0, -0.67)
	if not await _use(&"breaker_cover", electrical, Vector3(-1.55, 1.67, -1.65)):
		return
	if not await _use(&"isolate", electrical, Vector3(-1.672, 1.46, -1.65)):
		return
	await _delay(1.64)
	if not await _use(&"feed", electrical, Vector3(-1.561, 1.46, -1.65)):
		return
	if not await _use(&"light_circuit", electrical, Vector3(-1.450, 1.46, -1.65)):
		return
	if not _require(room.run.has(&"power_restored"), "live physical breakers restored the light"):
		return
	if not await _wait_for(func() -> bool: return room.run.knock_time >= 0.0, 49.0, "knocks"):
		return
	var door_pos := Vector3(-0.64, 0.0, -0.65)
	if not await _use(&"peephole", door_pos, Vector3(-0.64, 1.55, -1.77)):
		return
	await _delay(2.87)
	if not _require(room.run.has(&"door_face"), "the double approached in the physical passage"):
		return
	await _key(KEY_E)
	if not await _use(&"bolt", door_pos, Vector3(-0.30, 1.217, -1.67)):
		return
	if not await _wait_for(func() -> bool: return room.run.phase == 3, 39.0, "midnight"):
		return
	var window_pos := Vector3(0.72, 0.0, -0.05)
	if not await _side_b():
		return
	if not room.run.curtain_open:
		if not await _use(&"curtain", window_pos, Vector3(2.055, 1.59, -0.33)):
			return
	if not await _use(&"window_latch", window_pos, Vector3(2.01, 1.342, 0.18)):
		return
	Input.action_press(&"interact")
	var finished := await _wait_for(func() -> bool: return room.run.ending != &"", 31.0, "holding the latch while the figure climbs up")
	Input.action_release(&"interact")
	if not finished:
		return
	var ending: StringName = room.run.ending
	_log("ENDING %s | guarded %s | longest deliberate wait %.1fs | live %.1fs" % [
		ending, room.run.has(&"window_guarded"), longest_wait / 1000.0, room.run.live_seconds])
	if not views.is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(views.path_join("ending.png"))
	room.set_physics_process(false)
	room.sound.silence()
	await _delay(0.3)
	quit(0 if ending == &"together" else 1)


func _resolve_call() -> bool:
	await _key(KEY_TAB)
	await _key(KEY_Q)
	await _key(KEY_TAB)
	return _require(room.run.has(&"call_ok"), "handset rejected the call")


func _require(value: bool, description: String) -> bool:
	if not value:
		_error(description)
	else:
		_log(description)
	return value


func _use(id: StringName, standing: Vector3, point: Vector3) -> bool:
	if not await _face_prop(id, standing, point):
		return false
	await _key(KEY_E)
	return true


func _log(words: String) -> void:
	print("%6.1fs  %s" % [(Time.get_ticks_msec() - start_msec) / 1000.0, words])


func _wait_for(condition: Callable, maximum: float, label: String) -> bool:
	var began := Time.get_ticks_msec()
	while not condition.call():
		if Time.get_ticks_msec() - began >= maximum * 1000.0 or room.panel == &"ending":
			_error("timed out at " + label)
			return false
		await _delay(0.15)
	var duration := Time.get_ticks_msec() - began
	longest_wait = maxi(longest_wait, duration)
	_log("wait %s %.1fs" % [label, duration / 1000.0])
	return true


func _walk(point: Vector3) -> bool:
	var began := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	while Vector2(room.player.position.x - point.x, room.player.position.z - point.z).length() > 0.12:
		_aim(point)
		await physics_frame
		if Time.get_ticks_msec() - began > 6500:
			Input.action_release(&"move_forward")
			_error("walk stalled heading to %s from %s" % [point, room.player.position])
			return false
	Input.action_release(&"move_forward")
	return true


func _face_prop(id: StringName, standing: Vector3, point: Vector3) -> bool:
	if not await _walk(standing):
		return false
	# Keep aiming through the settling frames as real OS motion can also arrive.
	for frame in 15:
		_aim(point)
		await physics_frame
	var focused: Node = room.player.focused
	var expected: Node = room.tv if id == &"tv" else room.props[id]
	if focused != expected:
		_log("pointer %s yaw %s pitch %s expected world ray %s" % [room.player.pointer_position, room.player.rotation.y,room.player.camera.rotation.x,room.player.camera.unproject_position(point)])
		_error("aim %s: found %s from %s" % [id, focused, room.player.position])
		return false
	_log("aimed at %s" % id)
	return true


func _aim(point: Vector3) -> void:
	var player: Node = room.player
	var heading: Vector3 = point - player.camera.global_position
	var want_yaw := atan2(-heading.x, -heading.z)
	var want_pitch := atan2(heading.y, Vector2(heading.x, heading.z).length())
	want_pitch = clampf(want_pitch, deg_to_rad(-84.9), deg_to_rad(84.9))
	var movement := InputEventMouseMotion.new()
	movement.relative = Vector2(wrapf(player.rotation.y - want_yaw, -PI, PI),
		player.camera.rotation.x - want_pitch) / player.mouse_sensitivity
	movement.screen_relative = movement.relative
	movement.button_mask = MOUSE_BUTTON_MASK_MIDDLE
	movement.position = root.get_visible_rect().get_center()
	movement.global_position = movement.position
	root.push_input(movement, true)


func _key(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		root.push_input(event, true)
	await _delay(0.27)


func _click(label: String) -> bool:
	await _delay(0.25)
	for item in room.ui.content.find_children("*", "Button", true, false):
		var button := item as Button
		if button.text != label:
			continue
		var point := button.get_global_rect().get_center()
		for held in [true, false]:
			var pointer := InputEventMouseButton.new()
			pointer.button_index = MOUSE_BUTTON_LEFT
			pointer.pressed = held
			pointer.position = point
			pointer.global_position = point
			root.push_input(pointer, true)
		await _delay(0.25)
		_log("clicked %s" % label)
		return true
	_error("button was unavailable: " + label)
	return false


func _error(words: String) -> void:
	printerr("PLAYTHROUGH FAILED: %s | phase=%s elapsed=%.2f clock=%s TV=%s panel=%s gaze=%s pose=%s speed=%s" % [
		words, room.run.phase + 1, room.run.elapsed, room.run.clock_text(), room.run.tv_on,
		room.panel, room.run.gaze, room.player.position, Engine.time_scale])
	room.sound.silence()
	quit(1)


func _delay(seconds: float) -> void:
	await create_timer(seconds).timeout

func _side_b() -> bool:
	var original_time: float = room.run.live_seconds
	await _key(KEY_B)
	if not _require(room.tape.active, "B enters the tape"):
		return false
	for i in 3:
		var z: float = room.tape.BASE-room.tape.DIST[i]
		var side: int = room.tape.choices[i]
		var at := Vector3(0,0,z)
		var target := Vector3(side*1.18,1.45,z)
		var id := StringName("unit_%d_%d" % [i,side])
		if not await _face_prop(id,at,target):
			return false
		await _key(KEY_C)
		if not _require(room.tape.negative and room.tape.seen.has(i),"negative recorded near door"):
			return false
		await _key(KEY_C)
		await _key(KEY_E)
		if not _require(room.tape.index == i+1, "correct anomaly erased"):
			return false
	var lift: float = room.tape.BASE+room.tape.EXIT
	if not await _use(&"lift",Vector3(0,0,lift+1.35),Vector3(0,1.53,lift)):
		return false
	return _require(not room.tape.active and room.run.has(&"rescued") and room.run.live_seconds-original_time<1.0,"lift returns to frozen apartment")
