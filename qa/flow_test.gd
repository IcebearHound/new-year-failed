extends "res://qa/windows_playthrough.gd"

# Exercise H and E from a 23:53 checkpoint. An optional file after -- is read only.
func _play() -> void:
	room = Room.instantiate()
	root.add_child(room)
	await _delay(0.3)
	start_msec = Time.get_ticks_msec()
	if not _require(not room.archive.enabled, "test never writes the player save"):
		return
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		room.start_game(false)
		room.run.toggle_curtain()
		room.run.toggle_tv()
		room.run.open_phone()
		room.run.take_drink()
		room.settings.hints = true
		room.settings.minimal = true
		var pose: Transform3D = room.player.camera.global_transform
		await _delay(13.0)
		if not _require(room.ui.objective.visible and room.player.camera.global_basis.is_equal_approx(pose.basis), "idle hint leaves camera alone"):
			return
		await _delay(3.0)
		if not _require(not room.ui.objective.visible, "idle hint fades"):
			return
		if not _require(room.run.phase == 0, "picking up the phone does not skip the message"):
			return
		room.run.play_voicemail()
		await _delay(0.3)
	else:
		room.archive.file_path = args[0]
		room.archive.read_disk()
	room.continue_run()
	await _delay(0.2)
	if not _require(room.run.phase == 1 and room.run.tv_on and room.run.curtain_open, "resume with open curtain"):
		return
	await _key(KEY_H)
	await _delay(2.7)
	if not _require(room.run.tv_recording and room.run.clock_sample_count()==0, "first pattern transition is not a real loop"):
		return
	await _key(KEY_G)
	await _key(KEY_J)
	var stopped: float = room.run.tv_time
	await _delay(1.0)
	if not _require(room.run.tv_time == stopped, "journal pauses recording"):
		return
	await _key(KEY_J)
	if not await _wait_for(func() -> bool: return room.run.clock_sample_count()==2, 16.0, "recording continues away from the TV"):
		return
	if not _require(room.run.tv_evidence == ["00:00:00","00:00:10"], "real countdown wrap recorded"):
		return
	room.continue_run()
	await _delay(0.2)
	if not _require(room.run.clock_sample_count()==2, "reload retains recording"):
		return
	if not await _hint_use(&"clock",Vector3(-0.69,0.0,-0.36)):
		return
	if not _require(room.run.has(&"clock_ok") and not room.phone_raised, "calibrate on clock without lifting phone"):
		return
	room.continue_run()
	await _delay(0.2)
	if not _require(room.run.has(&"clock_ok"), "reload retains calibration"):
		return
	if not await _hint_use(&"duplicate", Vector3(0.89,0.0,-0.52)):
		return
	if not _require(room.run.has(&"duplicate"), "inspect second phone"):
		return
	if not await _hint_use(&"mirror",Vector3(0.23,0.0,-0.62)):
		return
	await _key(KEY_G)
	await _delay(3.25)
	if not _require(not room.run.has(&"mirror_ok"), "turning in place cannot finish the mirror"):
		return
	if not await _walk(Vector3(-0.4,0.0,0.29)):
		return
	await _delay(3.2)
	if not _require(room.run.has(&"mirror_ok"), "walk away from mirror"):
		return
	await _finish_story(Vector3(0.49,0.0,-0.42),Vector3(1.38,1.15,-1.545))


func _hint_use(id: StringName, standing: Vector3) -> bool:
	if not await _walk(standing):
		return false
	await _key(KEY_H)
	if not _require(room.player.focused == room.props[id], "H targets " + str(id) + " from " + str(standing)):
		return false
	await _key(KEY_E)
	return true

func _resolve_call() -> bool:
	await _key(KEY_TAB)
	await _key(KEY_R)
	if not _require(room.run.has(&"call_answered") and not room.run.has(&"call_ok"), "incoming call accepted"):
		return false
	var origin: Vector3 = room.player.global_position
	await _delay(7.1)
	await _key(KEY_C)
	if not await _walk(Vector3(-0.61,0,-0.20)):
		return false
	_aim(origin + Vector3.UP * 1.47)
	await _delay(0.24)
	if not _require(room.views.framed, "seven-second echo in view"):
		return false
	await _key(KEY_R)
	await _key(KEY_TAB)
	if not _require(room.run.has(&"echo_saved") and room.run.has(&"call_ok"), "photograph hangs up the call"):
		return false
	room.continue_run()
	await _delay(0.25)
	return _require(room.run.has(&"call_ok") and room.run.has(&"tape_secured"), "save keeps tape and resolved call")
