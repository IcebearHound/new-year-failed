extends SceneTree

const Room = preload("res://room/room.tscn")
const Archive = preload("res://game/archive.gd")
var failures := 0
var passes := 0


func check(value: bool, info: String) -> void:
	if value:
		passes += 1
		print("PASS ",info)
	else:
		failures += 1
		printerr("FAIL ",info)


func _initialize() -> void:
	call_deferred("_test")


func _test() -> void:
	var game := Room.instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.start_game(false)
	var r = game.run
	for i in 1500:
		r.advance(0.1,&"",&"")
	check(r.phase == 1 and r.elapsed > 86, "investigation waits for evidence")
	var archive := Archive.new()
	archive.file_path = "user://qa_3_%d.dat" % OS.get_process_id()
	r._mark(&"duplicate")
	r._mark(&"clock_ok")
	r._mark(&"mirror_ok")
	r.tv_evidence.assign(["00:00:00","00:00:10"])
	for i in 12:
		r.advance(0.1,&"",&"")
	check(r.phase == 2, "evidence releases clock")
	archive.enabled = true
	archive.capture(r)
	archive.record(&"normal")
	r._mark(&"invalid")
	r.messages.clear()
	var restored := Archive.new()
	restored.file_path = archive.file_path
	restored.read_disk()
	game.archive = restored
	restored.enabled = false
	game.continue_run()
	r = game.run
	check(restored.endings.get(&"normal") == 1 and r.phase == 2 and not r.timed,"save replaces existing disk file and preserves mode")
	check(r.messages.size()>=4 and r.tv_evidence.size()==2 and r.has(&"mirror_ok") and not r.has(&"invalid"),"typed arrays and flags restore separately")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(archive.file_path))
	for id in [&"power_restored",&"tape_secured",&"call_ok",&"tv_ok"]:
		r._mark(id)
	r.locked = true
	r.tv_on = false
	r._advance_phase()
	check(r.can_play_tape(),"B side available before window defense")
	var tape = game.tape
	var home: Transform3D = game.player.transform
	tape.enter()
	game.set_panel(&"pause")
	var before: float = tape.duration
	game._physics_process(0.65)
	check(is_equal_approx(tape.duration,before), "pause freezes stalker")
	game.set_panel(&"")
	tape.flip()
	tape.update(17)
	check(game.panel == &"lost", "overexposure catches player")
	game.retry_tape()
	check(tape.active and not tape.negative and tape.index==0 and game.panel==&"", "retry resets tape")
	for k in 5:
		tape.types = [k,1,2,3,4]
		tape.choices[0] = -1
		game.player.position.z = tape.BASE - tape.DIST[0]
		tape.flip()
		tape.update(0.15)
		var door = tape.doors[&"unit_0_-1"]
		var differences := [door.plaque.text=="0317",absf(door.fu.rotation.z)>3,not door.doll.visible,door.shadow.visible,door.strips[1].text.begins_with("不")]
		check(differences.count(true)==1 and differences[k],"visible anomaly %d" % k)
		tape.flip()
		check(door.doll.visible and not door.shadow.visible and door.plaque.text=="0311" and door.fu.rotation.z==0,"positive image restored %d" % k)
	tape.choose(&"unit_0_1")
	check(tape.mistakes == 1 and tape.left<11 and tape.index==0, "wrong door takes exposure budget")
	for i in 3:
		game.player.position.z = tape.BASE - tape.DIST[i]
		tape.flip()
		tape.update(0.1)
		tape.choose(StringName("unit_%d_%d" % [i,tape.choices[i]]))
	check(tape.index == 3 and not tape.gate.visible,"third choice starts chase")
	tape.update(8.0)
	check(game.panel == &"lost","elevator chase can fail")
	game.stop_tape()
	check(not tape.active and game.player.transform.is_equal_approx(home) and r.can_play_tape(),"leaving tape restores apartment")
	tape.enter()
	for i in 3:
		game.player.position.z = tape.BASE - tape.DIST[i]
		tape.flip()
		tape.update(0.1)
		tape.choose(StringName("unit_%d_%d" % [i,tape.choices[i]]))
	tape.choose(&"lift")
	check(r.has(&"rescued") and restored.best_time > 0,"successful return unlocks time trial")
	game.continue_run()
	r = game.run
	check(r.has(&"rescued") and not r.can_play_tape(),"return checkpoint preserves rescue")
	r.toggle_curtain()
	r.confirm_window()
	for i in 250:
		r.hold_window(0.1,true)
		r.advance(0.1,&"window",&"")
	check(r.ending == &"together" and restored.endings.has(&"together"),"fourth ending")
	game.start_game(false)
	r = game.run
	r.phase = 2
	r._mark(&"double")
	r.call_pending = true
	r.answer_call(false)
	check(r.has(&"call_answered") and not r.has(&"call_ok"),"answering creates recoverable error")
	game.lift_phone()
	game.phone_camera_on = true
	game.player.position = Vector3(0,0,-0.5)
	game.views._capture_devices(game)
	r.live_seconds += 7.1
	game.player.position.z = 0.65
	game._look_at(Vector3(0,1.47,-0.5))
	game.views._capture_devices(game)
	check(game.views.framed and game.views.echo_actor.visible,"phone sees the seven-second trail")
	game.operate_phone(false)
	check(r.has(&"call_ok") and r.has(&"echo_saved"),"photo breaks unanswered echo")
	restored.capture(game.run)
	game.practice()
	check(tape.active and restored.standalone,"time trial starts")
	game.back_to_menu()
	check(restored.checkpoint.flags.has(&"echo_saved") and game.player.camera.environment==null,"time trial leaves main save and lighting intact")
	print("TAPE %d passed, %d failed" % [passes, failures])
	game.sound.silence()
	await create_timer(0.4).timeout
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)

