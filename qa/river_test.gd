extends SceneTree
var game: Node
var failures := 0
var passes := 0

func _initialize() -> void:
	call_deferred("story")

func verify(test: bool, label: String) -> void:
	if test:
		passes += 1
	else:
		failures += 1
	print("PASS " if test else "FAIL ", label)

func key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event,true)
	for frame in 4:
		await physics_frame

func story() -> void:
	game = preload("res://room/room.tscn").instantiate()
	root.add_child(game)
	root.focus_exited.disconnect(game._pause_room)
	game.start_game(false)
	var r = game.run
	game.player.pointer_position = root.get_visible_rect().get_center()
	await key(KEY_G)
	verify(game.player.focused == game.props[&"memory"],"photograph reachable from spawn")
	await key(KEY_E)
	verify(game.panel == &"memory" and not r.has(&"photo_back"),"inspect front")
	await key(KEY_E)
	verify(game.panel == &"reverse" and r.has(&"photo_back"),"turn print and receive code")
	await key(KEY_E)
	verify(game.panel == &"","return to room")
	game.player.position = Vector3(.48,0,.09)
	await key(KEY_G)
	verify(game.player.focused == game.props[&"curtain"],"curtain reachable")
	await key(KEY_E)
	await key(KEY_G)
	await key(KEY_TAB)
	await key(KEY_C)
	verify(r.curtain_open and game.lanterns_visible(),"viewfinder sees the three lamps")
	game._look_at(Vector3(-2,1.35,0))
	verify(not game.lanterns_visible(),"turning away prevents offscreen exposure")
	await key(KEY_G)
	for light in [0,1,0,2,1]:
		r.live_seconds = light*1.82+.16
		await physics_frame
		await physics_frame
		await key(KEY_R)
		if light==1 and not r.has(&"beacon"):
			verify(r.exposure==0,"out-of-order exposure resets")
	verify(r.has(&"beacon") and r.exposure==3,"sequence locks lamps together")
	game.continue_run()
	r = game.run
	verify(r.has(&"beacon") and r.has(&"photo_back") and r.exposure==3,"reload restores print and signal")
	r.phase = 3
	r.locked = true
	r.elapsed = 8.
	for id in [&"clock_ok",&"tv_ok",&"mirror_ok",&"call_ok",&"power_restored",&"tape_secured",&"rescued"]:
		r._mark(id)
	r.confirm_window()
	for i in 95:
		r.hold_window(.1,true)
		r.advance(.1,&"window",&"")
	verify(r.ending==&"river" and game.archive.endings.has(&"river"),"fifth ending and gallery record")
	if DisplayServer.get_name() != "headless":
		await create_timer(2.7).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../qa4/ferry.png"))
	game.start_game(false)
	verify(not game.run.has(&"beacon") and game.run.exposure==0,"new game clears puzzle")
	print("RIVER %d passed, %d failed" % [passes,failures])
	game.sound.silence()
	await create_timer(.5).timeout
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
