extends Node3D

const Run = preload("res://game/run.gd")
const Interface = preload("res://ui/interface.gd")
const RoomViews = preload("res://room/views.gd")
const RoomSound = preload("res://game/sound.gd")
const Prop = preload("res://props/interactable_prop.gd")
const Tape = preload("res://room/tape.gd")
const Archive = preload("res://game/archive.gd")
var archive := Archive.new()
var tape: Tape
var tape_reason := ""
var target_prop := &""
var page := 0
var play_timed := false
const SETTINGS_FILE := "user://preferences.cfg"
const SETTINGS := {
	&"sensitivity": 0.0025, &"master": 0.83, &"music": 0.69,
	&"effects": 0.88, &"subtitles": true, &"reduced": false, &"hints": true, &"fullscreen": false, &"economy": false, &"minimal": true,
}

var settings := SETTINGS.duplicate()
var run: Run
var panel: StringName = &"main"
var settings_back: StringName = &"main"
var ui: Interface
var views: RoomViews
var sound: RoomSound
var props: Dictionary = {}
var loop_count := 0
var start_transform: Transform3D
var hall_seconds := 0.0
var played_tv_voice := false
var pending_tv_voice := 0.0
var saved_pitch := -0.12
const MIRROR_FOOT := Vector3(0.21, 0.0, -1.79)
var mirror_origin := Vector3.INF
var phone_raised := false
var phone_camera_on := false
var voicemail_playing := 0.0
var breaker_open := false

@onready var player = $Player
@onready var tv = $Props/Television


func _ready() -> void:
	start_transform = player.transform
	player.game = self
	player.camera.cull_mask = 1 | 4
	player.camera.far = 95.0
	tv.game = self
	tv.set_meta("gaze", &"tv")
	views = RoomViews.new()
	add_child(views)
	views.setup(self)
	_bind_props()
	archive.open()
	tape = Tape.new()
	add_child(tape)
	tape.setup(self)
	sound = RoomSound.new()
	add_child(sound)
	sound.setup(player.camera)
	ui = Interface.new()
	ui.game = self
	add_child(ui)
	ui.apply_player_font(player)
	_load_settings()
	_new_run()
	set_panel(&"main")
	get_window().focus_exited.connect(_pause_room)


func _new_run() -> void:
	tape.active = false
	player.camera.environment = null
	tape.hide()
	tape_reason = ""
	archive.standalone = false
	run = Run.new()
	run.timed = play_timed
	run.message_received.connect(_message_arrived)
	run.cue.connect(_cue)
	run.beat_started.connect(_beat_started)
	run.beat_finished.connect(_beat_finished)
	run.phase_changed.connect(_phase_changed)
	run.chase_started.connect(_chase_started)
	run.ending_reached.connect(_ending)
	run.changed.connect(_update_prompt)
	run.begin(loop_count)
	player.transform = start_transform
	player.velocity = Vector3.ZERO
	player.camera.rotation.x = saved_pitch
	player.headlamp.hide()
	player.step_time = 0.0
	views.apparition.hide()
	views.history.clear()
	views.trail.clear()
	views.framed = false
	views.next_capture = 0.0
	views.lamp_on = true
	views.since_off = 0.0
	views.tv_was_on = false
	hall_seconds = 0.0
	mirror_origin = Vector3.INF
	phone_raised = false
	phone_camera_on = false
	voicemail_playing = 0.0
	breaker_open = false
	played_tv_voice = false
	pending_tv_voice = 0.0
	sound.reset()
	ui.clear_notifications()
	views.set_art.draw(1.,run,self)
	views.handset.hide()
	views.handset.position = (views.handset.useful+Vector3.DOWN*.36)*views.handset.scale.x
	views.echo_actor.hide()
	views.reflection_ghost.hide()
	views.courtyard.fracture.hide()
	views.courtyard.balcony_figure.hide()
	views.courtyard.firework.emitting = false
	views.courtyard.afterglow = 0.
	_update_prompt()


func continue_run() -> void:
	if archive.checkpoint.is_empty():
		return
	_new_run()
	archive.restore(run)
	views.set_art.draw(1.,run,self)
	loop_count = run.loop_number
	play_timed = run.timed
	set_panel(&"")
	ui.disturb(0.42)
	ui.show_notice("已回放至  " + run.clock_text(false))


func start_timed() -> void:
	play_timed = true
	start_game(false, true)


func practice() -> void:
	_new_run()
	archive.standalone = true
	set_panel(&"")
	tape.enter()


func tape_lost(reason: String) -> void:
	tape_reason = reason
	ui.disturb(0.55)
	sound.play(&"surge",-5)
	set_panel(&"lost")


func retry_tape() -> void:
	if not tape.active:
		practice()
		return
	tape.leave(false)
	set_panel(&"")
	tape.enter()


func stop_tape() -> void:
	if archive.standalone:
		back_to_menu()
		return
	tape.leave(false)
	set_panel(&"")


func start_game(after_failure: bool, timed := false) -> void:
	if not after_failure:
		play_timed = timed
	archive.attempts += 1
	loop_count = loop_count + 1 if after_failure else 0
	_new_run()
	set_panel(&"")
	archive.capture(run)
	ui.disturb(0.4)
	ui.show_notice("阿遥  /  1 条语音    Tab", &"phone")
	run.describe("12 月 31 日。阿遥还没到。楼下的烟花已经响了。", &"firework")


func back_to_menu() -> void:
	loop_count = 0
	_new_run()
	set_panel(&"main")


func quit_game() -> void:
	get_tree().quit()


func player_enabled() -> bool:
	return panel == &"" and not run.hiding


func _pause_room() -> void:
	if panel in [&"", &"peephole"]:
		set_panel(&"pause")


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or (event is InputEventKey and event.pressed
			and not event.echo and event.physical_keycode == KEY_ESCAPE):
		if panel in [&"journal",&"memory",&"reverse"]:
			set_panel(&"")
		elif panel == &"gallery":
			set_panel(&"main")
		elif panel == &"settings":
			close_settings()
		else:
			_pause_room()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and phone_raised and player_enabled():
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			if event.button_index == MOUSE_BUTTON_LEFT and not phone_camera_on and not run.call_pending \
					and run.phase > 0 and not run.has(&"clock_ok") and player.focused in [props[&"clock"],props[&"clock_dock"]]:
				player.interaction_requested = true
			else:
				operate_phone(event.button_index == MOUSE_BUTTON_RIGHT)
			get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_F11:
		set_setting(&"fullscreen", not settings.fullscreen)
		return
	if event.physical_keycode == KEY_J and panel == &"journal":
		set_panel(&"")
		return
	if panel in [&"memory",&"reverse"] and event.physical_keycode == KEY_E:
		turn_photo()
		get_viewport().set_input_as_handled()
		return
	if player_enabled() and event.physical_keycode == KEY_H:
		ui.reveal_hint()
		_update_prompt()
		if not tape.active and target_prop != &"":
			var point: Vector3 = target_position()
			_look_at(point)
			player.center_pointer()
			ui.locate(point)
		get_viewport().set_input_as_handled()
		return
	if player_enabled() and tape.active and event.physical_keycode != KEY_F2:
		if event.physical_keycode == KEY_C:
			tape.flip()
		elif event.physical_keycode == KEY_F:
			player.headlamp.visible = not player.headlamp.visible
		return
	match event.physical_keycode:
		KEY_J:
			if player_enabled() and run.entity != Run.Entity.CHASE:
				page = 0
				set_panel(&"journal")
		KEY_B:
			if player_enabled() and run.can_play_tape():
				archive.capture(run)
				tape.enter()
		KEY_G:
			if player_enabled() and run.entity != Run.Entity.CHASE and not run.has(&"window_ok"):
				var point: Vector3 = props[&"memory"].position
				if run.has(&"photo_back"):
					point = Vector3(2.15,1.421,.21) if run.curtain_open else props[&"curtain"].position
				_look_at(point)
				player.center_pointer()
				ui.locate(point)
		KEY_F2:
			if player_enabled():
				player.toggle_mouse_lock()
		KEY_TAB:
			if player_enabled() and (phone_raised or run.entity != Run.Entity.CHASE):
				lift_phone()
		KEY_C:
			if phone_raised and player_enabled() and not run.call_pending:
				phone_camera_on = not phone_camera_on
				play_effect(&"button")
		KEY_R, KEY_Q:
			if phone_raised and player_enabled():
				operate_phone(event.physical_keycode == KEY_Q)
		KEY_F:
			if player_enabled():
				player.headlamp.visible = not player.headlamp.visible
				play_effect(&"button")
		KEY_E:
			if panel == &"peephole":
				set_panel(&"")
			elif run.hiding and panel == &"":
				leave_hide()
			else:
				return
		KEY_F1:
			if OS.is_debug_build():
				ui.debug_visible = not ui.debug_visible
		_: return
	get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if run == null:
		return
	if tape.active:
		if panel == &"":
			tape.update(delta)
		if tape.active:
			views.handset.hide()
			sound.update_mix(delta, self)
			_update_prompt()
			return
	if panel in [&"main",&"gallery"]:
		sound.update_mix(delta,self)
		return
	if panel == &"peephole":
		hall_seconds += delta
		run.inspect_peephole(hall_seconds)
	if panel == &"":
		run.advance_breaker(delta)
	if panel == &"":
		var target := &""
		if not run.hiding:
			var collider: Node = player.gaze_collider()
			if is_instance_valid(collider):
				target = collider.get_meta("gaze", &"")
		var standing: Vector3 = player.global_position
		if run.has(&"mirror_test") and not run.has(&"mirror_ok"):
			# Glancing at the mirror from across the room must not pin the origin there.
			if mirror_origin == Vector3.INF or standing.distance_to(MIRROR_FOOT) < mirror_origin.distance_to(MIRROR_FOOT):
				mirror_origin = standing
		var retreated := mirror_origin != Vector3.INF and standing.distance_to(mirror_origin) >= 0.54 \
			and standing.distance_to(MIRROR_FOOT) >= 1.30
		if run.has(&"window_ok"):
			var bracing: bool = player.focused == props[&"window_latch"] and (Input.is_action_pressed(&"interact") or (not phone_raised and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)))
			run.hold_window(delta, bracing)
		run.advance(delta, target, panel, retreated)
		if player_enabled():
			archive.capture_progress(run)
		voicemail_playing = maxf(0.0, voicemail_playing - delta)
		if run.entity == Run.Entity.CHASE:
			_update_chase(delta)
		if pending_tv_voice > 0.0:
			pending_tv_voice -= delta
			if pending_tv_voice <= 0.0 and run.tv_on and not run.blackout:
				play_effect(&"voice_tv")
				if not settings.minimal:
					ui.show_caption("电视里的主持人向观众道了声新年好。")
	else:
		run.advance(delta, &"", panel)
	views.update_view(delta, self)
	sound.update_mix(delta, self)
	_update_prompt()


func _bind_props() -> void:
	_bind($Props/Door/Slab, &"door")
	_bind($Props/Phone/Body, &"phone")
	_bind($Props/Clock/Case, &"clock")
	_bind($Props/Mirror/Frame, &"mirror")
	_bind($Props/Window/Frame, &"window")
	_bind($Props/Breaker/Case, &"breaker")
	_bind($Props/Bed/Base, &"bed")
	_bind($Props/Bed/Mattress, &"bed")
	_bind($Props/Bed/Headboard, &"bed")
	_bind($Props/Desk/Top, &"desk")
	_hit(&"memory", Vector3(.294,1.42,1.81),Vector3(.517,.52,.064))
	_hit(&"peephole", Vector3(-0.64, 1.55, -1.791), Vector3(0.21, 0.21, 0.073), &"door")
	_hit(&"bolt", Vector3(-0.30, 1.217, -1.706), Vector3(0.15, 0.13, 0.074), &"door")
	_hit(&"handle", Vector3(-0.998, 1.08, -1.802), Vector3(0.145, 0.18, 0.075), &"door")
	_hit(&"light", Vector3(-0.078, 1.22, -1.809), Vector3(0.14, 0.19, 0.070))
	_hit(&"drink", Vector3(-1.72, 0.855, -0.34), Vector3(0.13, 0.13, 0.13), &"desk")
	_hit(&"note", Vector3(-1.747, 0.807, 0.27), Vector3(0.14, 0.045, 0.18), &"desk")
	_hit(&"duplicate", Vector3(1.78, 0.852, -1.40), Vector3(0.258, 0.116, 0.166))
	for id in [&"curtain",&"right_curtain"]:
		_hit(id,Vector3(1.995,1.56,-.28 if id==&"curtain" else .60),Vector3(.072,1.52,.866),&"window")
	_hit(&"window_latch", Vector3(2.049, 1.343, 0.18), Vector3(0.10, 0.18, 0.18), &"window")
	_hit(&"lamp", Vector3(-2.01, 1.50, 0.89), Vector3(0.25, 0.59, 0.25))
	_hit(&"clock_dock", Vector3(-1.861, 0.828, -0.220), Vector3(0.125, 0.113, 0.14), &"clock")
	_hit(&"breaker_cover", Vector3(-1.55, 1.66, -1.695), Vector3(0.43, 0.13, 0.10), &"breaker")
	for i in 3:
		_hit([&"isolate", &"feed", &"light_circuit"][i], Vector3(-1.672 + i * 0.111, 1.46, -1.691), Vector3(0.107, 0.16, 0.081), &"breaker")
	_hit(&"eject", Vector3(1.155, 0.637, -1.296), Vector3(0.12, 0.10, 0.09), &"tv")
	_hit(&"recording", Vector3(1.40, 0.633, -1.262), Vector3(0.214, 0.069, 0.116))
	_hit(&"corner", Vector3(2.10, 0.67, -1.78), Vector3(0.20, 1.12, 0.20))


func _bind(body: StaticBody3D, action: StringName, gaze: StringName = &"") -> void:
	body.set_script(Prop)
	body.action = action
	body.game = self
	body.set_meta("gaze", action if gaze == &"" else gaze)
	props[action] = body


func _hit(action: StringName, where: Vector3, size: Vector3, gaze: StringName = &"") -> void:
	var body := StaticBody3D.new()
	body.name = "Hit_" + str(action)
	body.position = where
	body.collision_layer = 4
	body.collision_mask = 0
	add_child(body)
	var box := BoxShape3D.new()
	box.size = size
	var hit := CollisionShape3D.new()
	hit.shape = box
	body.add_child(hit)
	_bind(body, action, gaze)


func prop_prompt(action: StringName) -> String:
	if not player_enabled():
		return ""
	if tape.active:
		return tape.prompt(action)
	if run.entity == Run.Entity.CHASE and action not in [&"light", &"breaker", &"breaker_cover", &"isolate", &"feed", &"light_circuit", &"bed"]:
		return ""
	match action:
		&"memory": return "取下十月的合照" if not run.has(&"window_ok") else ""
		&"bolt": return "拨开反锁" if run.locked else "扣上反锁"
		&"handle": return "拧门把手"
		&"peephole": return "查看猫眼"
		&"tv":
			if run.blackout and not run.tv_on:
				return "检查电视电源"
			if run.tv_on and run.needs_tv_recording():
				return "录制倒数" if not run.tv_recording else "正在录制 · 关机将中断"
			return "关掉电视" if run.tv_on or run.final_flash else "打开电视"
		&"phone": return "拿起手机" if not phone_raised else ""
		&"clock", &"clock_dock":
			if run.phase > 0 and not run.has(&"clock_ok"):
				return "用手机校时"
			return "按电子钟的报时键" if action == &"clock" else ""
		&"mirror": return "靠近看倒影" if not run.has(&"mirror_ok") else "检查倒影"
		&"curtain",&"right_curtain":
			return "合上窗帘" if run.curtain_open else "拉开窗帘"
		&"window_latch": return ("按住窗扣" if run.phase == 3 else "试试窗扣") if run.curtain_open else "拉开窗帘"
		&"breaker", &"breaker_cover": return "合上配电箱盖" if breaker_open else "掀开配电箱盖"
		&"isolate": return "拨开负载" if breaker_open and run.blackout else ("掀开配电箱盖" if not breaker_open else "合上配电箱盖")
		&"feed": return "合上市电" if breaker_open and run.blackout else ("掀开配电箱盖" if not breaker_open else "合上配电箱盖")
		&"light_circuit": return "接通照明" if breaker_open and run.blackout else ("掀开配电箱盖" if not breaker_open else "合上配电箱盖")
		&"eject": return "按录像机退带键" if run.has(&"double") and not run.has(&"tape_ejected") else ""
		&"recording": return "拿走 0317 号录像带" if run.has(&"tape_ejected") and not run.has(&"tape_secured") else ""
		&"bed": return "躲到床侧" if run.entity == Run.Entity.CHASE else "检查床底"
		&"note": return "查看桌上的维修便签"
		&"drink": return "" if run.has(&"drink") else "拿起杯子"
		&"duplicate": return "检查第二部手机" if run.duplicate_available() and not run.has(&"duplicate") else ""
		&"light": return "按动开关" if run.blackout else ("关灯" if run.light_on else "开灯")
		&"lamp": return "关台灯" if views.lamp_on else "开台灯"
	return ""


func use_prop(action: StringName) -> void:
	if prop_prompt(action).is_empty():
		return
	if tape.active:
		tape.choose(action)
		return
	match action:
		&"tv":
			if run.blackout and not run.tv_on:
				run.notify("电视没有电。", &"button")
				return
			if run.tv_on and run.needs_tv_recording() and not run.tv_recording:
				run.start_tv_recording()
				return
			if run.tv_on:
				run.see_tv()
				sound.stop(&"voice_tv")
				sound.stop(&"voice_double")
			run.toggle_tv()
			if run.tv_on and run.needs_tv_recording():
				run.start_tv_recording()
			if run.tv_on and run.phase == 0 and not played_tv_voice:
				pending_tv_voice = 0.18
				played_tv_voice = true
		&"phone": lift_phone()
		&"clock", &"clock_dock":
			if not run.has(&"clock_ok") and run.phase > 0:
				run.dock_phone(true)
			else:
				run.notify("电子钟报时 " + run.clock_text(), &"clock")
		&"memory":
			play_effect(&"cloth")
			set_panel(&"memory")
		&"mirror":
			mirror_origin = player.global_position
			run.begin_mirror()
		&"curtain",&"right_curtain": run.toggle_curtain()
		&"window_latch":
			if run.curtain_open:
				run.confirm_window()
			else:
				run.toggle_curtain()
		&"bolt": run.lock_door()
		&"handle": run.open_door()
		&"peephole": open_peephole()
		&"light":
			run.toggle_light()
		&"lamp":
			views.lamp_on = not views.lamp_on
			play_effect(&"button")
		&"breaker", &"breaker_cover":
			breaker_open = not breaker_open
			play_effect(&"handle")
		&"isolate", &"feed", &"light_circuit":
			if not breaker_open or not run.blackout:
				breaker_open = not breaker_open
				play_effect(&"handle")
			else:
				run.use_breaker(&"light" if action == &"light_circuit" else action)
		&"eject": run.eject_tape()
		&"recording": run.take_recording()
		&"note":
			run.notify("维修便签：断负载，待表针归稳，再合市电。照明最后接。", &"cloth")
		&"drink": run.take_drink()
		&"duplicate": run.find_duplicate()
		&"bed": hide_at_bed()


func turn_photo() -> void:
	play_effect(&"cloth")
	if panel == &"memory":
		run._mark(&"photo_back")
		run._send(&"lamp_code")
		set_panel(&"reverse")
	else:
		set_panel(&"")


func lanterns_visible() -> bool:
	if not phone_raised or not phone_camera_on or not run.has(&"photo_back") or run.has(&"beacon") or not run.curtain_open or run.has(&"window_ok"):
		return false
	var eye: Vector3 = player.camera.global_position
	var line := Vector3(8.04, .755, 1.97)-eye
	var crossing := eye+line*((2.16-eye.x)/line.x)
	return absf(crossing.z-.16)<.78 and crossing.y>.98 and line.normalized().dot(-player.camera.global_basis.z)>.82


func lift_phone() -> void:
	phone_raised = not phone_raised
	if phone_raised:
		views.framed = false
		run.open_phone()
	else:
		phone_camera_on = false
	play_effect(&"button")


func operate_phone(alternate: bool) -> void:
	if run.call_pending:
		run.answer_call(alternate)
	elif phone_camera_on:
		if not alternate:
			if lanterns_visible() and not (views.framed and run.has(&"call_answered")):
				run.expose_lamp(views.courtyard.lit)
				if run.has(&"beacon"):
					archive.capture(run)
			elif views.framed and not run.has(&"echo_saved"):
				run.capture_echo()
				ui.disturb(0.41)
			else:
				run.record_frame()
		else:
			phone_camera_on = false
	elif not alternate:
		voicemail_playing = 5.0
		run.play_voicemail()


func open_peephole() -> void:
	run.look_peephole()
	hall_seconds = 0.0
	set_panel(&"peephole")


func hide_at_bed() -> void:
	if run.entity == Run.Entity.CHASE:
		run.end_chase()
	var now_hidden: bool = not run.hiding
	run.hiding = now_hidden
	player.camera.position.y = 0.39
	player.set_control(false)
	run.notify("你伏在床侧。按 E 起身。" if not run.has(&"bed_phone") else "床底的声音停了。按 E 起身。", &"cloth")


func leave_hide() -> void:
	run.hiding = false
	player.set_control(true)


func player_near_mirror() -> bool:
	return player.global_position.distance_to(Vector3(0.21, 0.0, -1.79)) < 3.6 and \
		player.camera.global_basis.z.dot(player.camera.global_position - Vector3(0.21, 1.44, -1.79)) > 0.4


func _update_chase(delta: float) -> void:
	var figure := views.apparition
	var current: float = run.chase_seconds
	var to_player: Vector3 = player.global_position - figure.position
	to_player.y = 0.0
	if panel != &"":
		return
	figure.visible = current >= 2.8
	if current < 3.2 or to_player.length_squared() < 0.0001:
		return
	figure.rotation.y = atan2(to_player.x, to_player.z)
	var advance := to_player.normalized() * minf(delta * 2.77, to_player.length())
	var ahead := figure.position + advance
	if ahead.z >= 0.91 and ahead.x > -0.52 and ahead.x < 1.66:
		ahead = Vector3(move_toward(figure.position.x, -0.66 if player.position.x < 0.5 else 1.78, delta * 2.54),
			0.0, minf(ahead.z, 0.90))
	if ahead.x < -1.58 and absf(ahead.z) < 0.63:
		ahead.x = -1.55
	if ahead.x > 0.81 and ahead.z < -1.34:
		ahead.z = -1.34
	figure.position = ahead
	RoomViews.Models.clip(figure, "walk")
	sound.shadow_step(delta, figure.position + Vector3.UP * 0.15)
	if to_player.length() < 0.43 and current > 5.2:
		run.fail("它追上了你。开灯或在床边躲开它，可以争取一点时间。")


func _chase_started() -> void:
	ui.disturb(0.55)
	var near_door: bool = player.global_position.distance_to(Vector3(-0.64, 0.0, -1.32)) < 1.5
	var was_hiding: bool = run.hiding
	views.apparition.position = Vector3(1.72, 0.0, 0.74) if near_door else Vector3(-0.64, 0.0, -1.32)
	if run.has(&"window_breach"):
		views.apparition.position = Vector3(1.94, 0.0, 0.25)
		sound.play(&"glass_hit", -4.0)
	sound.voices[&"steps"].position = views.apparition.position
	run.light_on = false
	run.hiding = false
	phone_raised = false
	phone_camera_on = false
	if panel != &"" or was_hiding:
		set_panel(&"")
	ui.show_notice("Shift 冲刺 · 开灯或去床侧",&"chase")
	play_effect(&"steps")


func _beat_started(id: StringName) -> void:
	if id in [&"tv_stare", &"blackout", &"knock", &"tv_double", &"final_tv"]:
		ui.disturb(0.32)
	match id:
		&"tv_stare": sound.stop(&"voice_tv")
		&"tv_double": sound.play(&"voice_double", -4.0, 0.85)
		&"blackout":
			sound.stop(&"voice_tv")
			sound.stop(&"voice_double")
			sound.voices[&"steps"].position = Vector3(-1.48, 0.16, -1.46)
			sound.play(&"steps", -4.0)
		&"bed_phone":
			sound.voices[&"vibrate"].position = Vector3(0.62, 0.16, 1.35)
			sound.play(&"vibrate", -3.0)
		&"knock": sound.door_voice_timer = 1.24
		&"breach": sound.play(&"creak", -10.0)
		&"final_tv": sound.play(&"surge", -20.0)
		&"last_voice": sound.play(&"voice_final", -7.0, 0.81)
		&"self_call": sound.last_ringing = run.live_seconds
		&"corner":
			sound.voices[&"steps"].position = Vector3(1.92, 0.08, -1.37)
			sound.play(&"steps", -8.0)


func _beat_finished(id: StringName, aborted: bool) -> void:
	if id == &"bed_phone":
		sound.voices[&"vibrate"].position = RoomSound.LOCATIONS[&"vibrate"]
	if aborted and id == &"tv_double":
		sound.stop(&"voice_double")


func _phase_changed(phase: int) -> void:
	if phase == 1 and not run.has(&"photo_back"):
		run._send(&"memory")
	archive.capture(run)
	ui.disturb(0.33)
	if phase == 3:
		sound.stop(&"voice_tv")
		sound.stop(&"voice_double")


func _message_arrived() -> void:
	ui.show_notice("收到短信    /    J 阅读",&"mail")
	sound.play(&"vibrate", -7.0)


func _cue(id: StringName, words: String, compact: String) -> void:
	ui.show_caption(compact if settings.minimal else words)
	if id != &"":
		sound.play(id)


func play_effect(id: StringName) -> void:
	sound.play(id)


func footstep(quiet: bool) -> void:
	sound.footstep(quiet)


func _ending(finale: StringName) -> void:
	sound.reset()
	views.apparition.hide()
	archive.record(finale)
	ui.disturb(0.75)
	if finale == &"river":
		sound.play(&"last_ferry",-6.)
	if finale == &"failure":
		sound.play(&"spool",-4.0,0.65)
	if finale in [&"true",&"together",&"river"]:
		_look_at(Vector3(2.08, 1.47, 0.16))
		sound.play(&"firework", 1.0)
	elif finale == &"normal":
		_look_at(Vector3(0.21, 1.42, -1.79))
		sound.play(&"mirror", -8.0)
	set_panel(&"ending")


func _look_at(point: Vector3) -> void:
	if player.camera.global_position.distance_squared_to(point) < 0.05:
		return
	var heading: Vector3 = point - player.camera.global_position
	player.rotation.y = atan2(-heading.x, -heading.z)
	player.camera.rotation.x = atan2(heading.y, Vector2(heading.x, heading.z).length())


func target_position() -> Vector3:
	return _prop_position(target_prop)


func _prop_position(id: StringName) -> Vector3:
	if id == &"tv":
		return Vector3(1.38,1.17,-1.545)
	if id == &"mirror":
		return Vector3(0.21,1.44,-1.79)
	if id == &"bed":
		return Vector3(0.44,0.55,1.2)
	return props[id].global_position


func _goal() -> String:
	target_prop = &""
	if tape.active:
		return tape.objective()
	if run.hiding:
		return "E  起身"
	if run.entity == Run.Entity.CHASE:
		target_prop = &"bed" if run.blackout else &"light"
		return "Shift 冲刺 · 去床侧按 E 躲藏" if run.blackout else "Shift 冲刺 · 开主灯或在床侧按 E 躲藏"
	views.apparition.hide()
	if run.phase == 0:
		if not run.tv_on:
			target_prop = &"tv"
			return "打开电视，等阿遥回来"
		if not run.has(&"heard_voicemail"):
			if phone_camera_on:
				return "Q 退出取景，再按 R 听留言"
			return "R 听留言" if phone_raised else "Tab 拿起手机，再按 R 听留言"
		return "等跨年直播开始   /   G 看床头合照" if not run.has(&"photo_back") else "等跨年直播开始   /   G 看窗外"
	if run.has(&"window_ok"):
		target_prop = &"window_latch"
		return "对准窗扣，按住 E 直到零点"
	if run.call_pending:
		return "R 接听  ·  Q 拒接" if phone_raised else "Tab 看来电  ·  R 接听  ·  Q 拒接"
	if run.blackout:
		if not breaker_open:
			target_prop = &"breaker_cover"
			return "打开门边配电箱   /   F 补光"
		if run.breaker_settle > 0:
			return "等指针归稳    %.1f s" % run.breaker_settle
		target_prop = [&"isolate",&"feed",&"light_circuit"][run.breaker_step]
		return ["断开负载","合上市电","接通照明"][run.breaker_step]
	if run.phase == 1:
		if not run.has(&"clock_ok"):
			if run.clock_sample_count() < 2:
				if run.tv_recording:
					return "正在录制，等倒数跳回十"
				target_prop = &"tv"
				return "对准电视，自动录下倒数" if run.tv_on else "按 E 打开电视"
			target_prop = &"clock"
			return "到桌边，对准电子钟按 E 校时"
		if run.has(&"mirror_test") and not run.has(&"mirror_ok"):
			return "别回头，等脚步停下" if run.mirror_away > 0 else "转身，走到房间中央或床边"
		if not run.has(&"duplicate"):
			target_prop = &"duplicate"
			return "按 E 检查电视柜右侧的第二部手机"
		if not run.has(&"mirror_ok"):
			target_prop = &"mirror"
			return "走到门边，对准镜子按 E"
		return "听，楼道里有人"
	if run.has(&"double") and run.tv_on:
		target_prop = &"tv"
		return "切断电视信号"
	if run.knock_time >= 0 and not run.locked:
		target_prop = &"peephole" if run.door_visits == 0 else &"bolt"
		return "从猫眼看看是谁" if run.door_visits == 0 else "扣紧门右侧的反锁"
	if run.has(&"double") and not run.has(&"tape_secured"):
		target_prop = &"recording" if run.has(&"tape_ejected") else &"eject"
		var reminder := "拿走 0317 号带" if run.has(&"tape_ejected") else "按电视下方录像机的退带键"
		return reminder+"   /   或直接去窗边" if run.phase == 3 else reminder
	if run.has(&"call_answered") and not run.has(&"call_ok") and run.has(&"double"):
		if not phone_camera_on:
			return "按 C 取景，走几步再回头" if phone_raised else "Tab 拿起手机，按 C 取景"
		return "按 R 拍下人影" if views.framed else "走几步再回头，拍下七秒前的自己"
	if run.phase == 2:
		if not run.has(&"double"):
			target_prop = &"tv"
			return "留意电视，等第二个人影出现"
		if not run.has(&"power_restored"):
			return "留意门边的配电箱"
		return "等敲门声" if run.knock_time < 0 else "门锁好了，听楼道里的声音"
	if not run.curtain_open:
		target_prop = &"curtain"
		return "准备好后拉开窗帘"
	target_prop = &"window_latch"
	return "对准窗扣按住 E，开始最后七秒"


func _update_prompt() -> void:
	if ui == null or run == null:
		return
	var previous := target_prop
	var words := _goal()
	if previous != target_prop and ui.mark_left > 0 and previous != &"" and ui.marker == _prop_position(previous):
		ui.mark_left = 0.0
	var vital := tape.active or run.hiding or run.call_pending or run.entity == Run.Entity.CHASE or run.has(&"window_ok")
	if settings.hints and target_prop != &"" and not run.has(&"window_ok"):
		words += "     [H] 定位"
	ui.objective.text = words if settings.hints or vital or ui.hint_left > 0 else ""


func set_panel(next: StringName) -> void:
	panel = next
	get_viewport().disable_3d = panel in [&"main",&"gallery"]
	sound.set_tv_broadcast_paused(panel not in [&"", &"peephole"])
	player.set_control(player_enabled())
	refresh_panel()


func refresh_panel() -> void:
	ui.render(panel)


func open_settings() -> void:
	settings_back = panel
	set_panel(&"settings")


func close_settings() -> void:
	set_panel(settings_back)


func set_setting(id: StringName, setting: Variant) -> void:
	settings[id] = setting
	if id == &"economy":
		_apply_quality()
	if id == &"fullscreen":
		_apply_window()
	player.mouse_sensitivity = settings.sensitivity
	sound.apply_settings(settings)
	var config := ConfigFile.new()
	for key in settings:
		config.set_value("settings", key, settings[key])
	config.save(SETTINGS_FILE)


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_FILE) == OK:
		for key in settings:
			var saved: Variant = config.get_value("settings", key, settings[key])
			if typeof(saved) == typeof(settings[key]):
				settings[key] = saved
	player.mouse_sensitivity = clampf(settings.sensitivity, 0.001, 0.006)
	sound.apply_settings(settings)
	_apply_quality()
	_apply_window()


func _apply_quality() -> void:
	var low: bool = settings.economy
	get_viewport().scaling_3d_scale = .75 if low else 1.
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if low else Viewport.MSAA_4X
	for environment in [$WorldEnvironment.environment,tape.hall_environment]:
		environment.ssao_enabled = not low
		environment.glow_enabled = not low
	for light in tape.lights:
		light.shadow_enabled = not low
	views.mirror_view.size = Vector2i(222,510) if low else Vector2i(365,844)
	views.camera_view.size = Vector2i(256,158) if low else Vector2i(448,276)


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless" or not archive.enabled:
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
