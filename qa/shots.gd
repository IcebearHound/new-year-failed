extends SceneTree
var game
func _initialize() -> void:
	call_deferred("shoot")

func shot(n: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../qa4/")
	DirAccess.make_dir_recursive_absolute(path)
	root.get_texture().get_image().save_png(path.path_join(n+".png"))

func shoot() -> void:
	game = preload("res://room/room.tscn").instantiate()
	root.add_child(game)
	root.focus_exited.disconnect(game._pause_room)
	await shot("title")
	game.set_panel(&"gallery")
	await shot("gallery")
	game.open_settings()
	await shot("options")
	game.start_game(false)
	game.use_prop(&"tv")
	game.ui.interference = 0
	await shot("flat")
	game._look_at(Vector3(-1.88,1.05,-.13))
	await shot("desk")
	game._look_at(Vector3(.15,1.27,1.86))
	await shot("bed")
	game.use_prop(&"memory")
	await create_timer(.33).timeout
	await shot("print")
	game.turn_photo()
	await shot("reverse")
	game.turn_photo()
	game._look_at(Vector3(.21,1.49,-1.83))
	game.player.position = Vector3(.21,0,-.96)
	await shot("mirror")
	game.player.position = Vector3(.5,0,.12)
	game.run.curtain_open = true
	game._look_at(Vector3(2.05,1.52,.16))
	for i in 38:
		await process_frame
	await shot("river")
	game.lift_phone()
	game.phone_camera_on = true
	await create_timer(.4).timeout
	await shot("signal")
	game.lift_phone()
	game.run.curtain_open = false
	game.player.transform = game.start_transform
	game.lift_phone()
	await create_timer(.4).timeout
	await shot("mobile")
	game.set_panel(&"journal")
	await shot("log")
	game.set_panel(&"")
	game.run.phase = 2
	game.run._mark(&"double")
	game.player.position = Vector3(0,0,-0.5)
	game.views.trail.clear()
	game.views._capture_devices(game)
	game.run.live_seconds += 7.1
	game.player.position.z = 0.64
	game.phone_camera_on = true
	game._look_at(Vector3(0,1.47,-0.5))
	await shot("photo")
	game.phone_camera_on = false
	game.phone_raised = false
	game.ui.clear_notifications()
	game.player.position = Vector3(-1.28,0,-.93)
	game._look_at(Vector3(-1.55,1.48,-1.81))
	game.breaker_open = true
	game.run.blackout = true
	game.player.headlamp.show()
	await create_timer(.52).timeout
	await shot("fuse")
	game.run.blackout = false
	game.player.headlamp.hide()
	game.run.knock_time = game.run.live_seconds
	game.open_peephole()
	game.hall_seconds = 2.69
	await shot("peephole")
	game.set_panel(&"")
	game.tape.enter()
	game.ui.interference = 0
	game.tape.types = [1,3,2,0,4]
	game.tape.choices.assign([-1,1,-1])
	await shot("tape")
	game.player.position.z -= 3.25
	game._look_at(Vector3(-1.36,1.5,-43.8))
	await shot("door")
	game.tape.flip()
	await shot("negative")
	game.tape.choose(&"unit_0_-1")
	game._look_at(Vector3(0,1.2,-37))
	await shot("behind")
	game.tape.leave(true)
	game.run._end(&"together")
	game.ui.overlay.modulate.a = 1
	await create_timer(2.7).timeout
	await shot("end")
	game.start_game(false)
	game.run.phase = 3
	game.run.curtain_open = true
	game.player.position = Vector3(0.69,0,0.05)
	game._look_at(Vector3(2.049,1.343,0.18))
	game.run.elapsed = 14.0
	game.run.confirm_window()
	game.ui.interference = 0
	game.run.finale_clock_start = 593
	game.run.finale_end = 15.6
	for i in 9:
		await process_frame
	await shot("latch")
	game.back_to_menu()
	await shot("title2")
	game.start_game(false)
	game.settings.economy = true
	game._apply_quality()
	game.use_prop(&"tv")
	game.ui.interference = 0
	await shot("performance")
	game.sound.silence()
	await create_timer(.4).timeout
	game.queue_free()
	await process_frame
	quit()


