extends RefCounted

signal changed
signal beat_started(id: StringName)
signal beat_finished(id: StringName, aborted: bool)
signal message_received
signal cue(sound: StringName, caption: String, compact: String)
signal phase_changed(phase_index: int)
signal chase_started
signal ending_reached(id: StringName)

const Story = preload("res://game/story.gd")
enum Entity { DORMANT, OBSERVE, STALK, MANIFEST, BREACH, CHASE, ATTACK, RESET }

var timed := true
var phase := 0
var elapsed := 0.0
var live_seconds := 0.0
var flags: Dictionary = {}
var messages: Array[Dictionary] = []
var fired: Dictionary = {}
var threat := 0.0
var entity := Entity.DORMANT
var ending: StringName = &""
var failure_reason := ""
var active_beat: StringName = &""
var beat_end := 0.0
var next_beat := 0.0
var gaze: StringName = &""
var gaze_time := 0.0
var mirror_away := 0.0
var mirror_hold := 0.0
var tv_on := false
var tv_pattern: StringName = &"normal"
var tv_time := 0.0
var tv_pressure := 0.0
var final_flash := false
var blackout := false
var light_on := true
var curtain_open := false
var locked := false
var call_pending := false
var door_visits := 0
var knock_time := -1.0
var hiding := false
var chase_seconds := 0.0
var phase_elapsed_limits := Vector2.ZERO
var loop_number := 0
var tv_evidence: Array[String] = []
var previous_tv_reading := -1
var tv_recording := false
var phone_evidence := ""
var clock_evidence_rejected := false
var breaker_step := 0
var breaker_settle := 0.0
var breaker_tripped := false
var finale_end := -1.0
var finale_clock_start := 540
var phase_clock_floor := 0
var latch_hold := 0.0
var exposure := 0
var dark_time := 0.0


func begin(loop_count: int) -> void:
	loop_number = loop_count
	phase_elapsed_limits = Vector2(Story.MIN_PHASE[0], Story.MAX_PHASE[0])
	_send(&"hello")
	if loop_count > 0:
		_send(&"last_loop")


func advance(delta: float, target: StringName, panel: StringName, retreated := true) -> void:
	if ending != &"":
		return
	var world_open := panel == &""
	if not world_open:
		_set_gaze(&"", 0.0)
		return
	if entity == Entity.CHASE:
		chase_seconds += delta
		if chase_seconds >= 26.0:
			fail("没能在它追上前抵达开关或躲到床边。")
		return
	live_seconds += delta
	elapsed += delta
	tv_time += delta
	_set_gaze(target, delta)
	if tv_recording and tv_on and not blackout and tv_pattern == &"loop":
		_capture_tv_evidence()
	_check_mirror(delta, retreated)
	_check_tv_pressure(delta)
	if blackout and phase >= 2:
		dark_time += delta
		if dark_time >= 10.0 and not has(&"dark_warning"):
			_mark(&"dark_warning")
			adjust(0.12)
			describe("手边的东西喘了一声。主灯还没有亮。", &"follow")
	if threat >= 1.0 and phase == 3:
		start_chase("电视和门外的声音同时停了。它已经进来了。")
		return
	if active_beat != &"" and live_seconds >= beat_end:
		_finish_beat(false)
	if active_beat == &"" and live_seconds >= next_beat:
		_pick_beat()
	_update_entity()
	if phase == 3:
		_update_finale()
	elif active_beat == &"" and _next_chapter_due():
		_advance_phase()


func _next_chapter_due() -> bool:
	if elapsed >= phase_elapsed_limits.y and (timed or phase == 0):
		return true
	if not _phase_ready():
		return false
	if timed:
		return elapsed >= phase_elapsed_limits.x
	# Let investigations resolve when the last clue has landed.
	return elapsed >= [14.0,12.0,34.0][phase]


func clock_seconds() -> int:
	if ending in [&"true", &"normal", &"together", &"river"]:
		return 600
	if finale_end >= 0.0:
		var progress := clampf(1.0 - (finale_end - elapsed) / Story.FINALE_COUNT, 0.0, 1.0)
		return mini(599, floori(lerpf(finale_clock_start, 600.0, progress)))
	var count: int = Story.CLOCK_MARKS[phase + 1] - Story.CLOCK_MARKS[phase]
	if phase == 3:
		count -= 6
	var fraction := minf(elapsed / lerpf(phase_elapsed_limits.x, phase_elapsed_limits.y, 0.47), 1.0)
	return maxi(phase_clock_floor, Story.CLOCK_MARKS[phase] + mini(floori(count * fraction), count - 1))


func remaining_seconds() -> int:
	if finale_end < 0.0:
		return 0
	return maxi(0, ceili(finale_end - elapsed))


func clock_text(with_seconds := true) -> String:
	var stamp := (23 * 60 * 60 + 50 * 60 + clock_seconds()) % 86400
	var time := "%02d:%02d" % [floori(stamp / 3600.0), floori(stamp / 60.0) % 60]
	return time + (":%02d" % (stamp % 60) if with_seconds else "")


func tv_text() -> String:
	var seconds := 0
	match tv_pattern:
		&"normal": return clock_text()
		&"early": seconds = maxi(0, 10 - floori(tv_time * 1.5))
		&"loop": seconds = 10 - floori(tv_time * 1.6) % 11
		&"reverse": seconds = floori(tv_time * 1.7) % 11
		&"message": return "还 差 一 个" if locked else "看 门 口"
	return "00:00:%02d" % seconds


func has(id: StringName) -> bool:
	return flags.get(id, false)


func _mark(id: StringName) -> void:
	flags[id] = true


func _send(id: StringName) -> void:
	for message in messages:
		if message.id == id:
			return
	var info: Array = Story.TEXT[id]
	messages.append({"id": id, "from": info[0], "text": info[1], "clock": clock_text(false)})
	message_received.emit()


func notify(text: String, sound: StringName = &"") -> void:
	cue.emit(sound, text, text)


# In minimal mode let animation, lighting and sound convey visible actions.
func describe(text: String, sound: StringName, compact := "") -> void:
	cue.emit(sound, text, compact)


func adjust(amount: float) -> void:
	threat = clampf(threat + amount, 0.0, 1.0)


func _set_gaze(target: StringName, delta: float) -> void:
	if target != gaze:
		gaze = target
		gaze_time = 0.0
	gaze_time += delta
	if gaze == &"tv" and tv_on and phase > 0 and gaze_time >= 0.55:
		see_tv()


func see_tv() -> void:
	if phase > 0 and tv_on and not blackout and tv_pattern != &"normal":
		if not has(&"tv_seen"):
			_send(&"tv_warning")
		_mark(&"tv_seen")
		if phase == 1:
			start_tv_recording()
		elif tv_pattern == &"reverse" and timed:
			_capture_tv_evidence()
		if has(&"double"):
			_mark(&"double_seen")


func needs_tv_recording() -> bool:
	return phase == 1 and tv_evidence.is_empty() and not has(&"clock_ok")


func start_tv_recording() -> void:
	if not needs_tv_recording() or not tv_on or blackout or tv_recording:
		return
	tv_recording = true
	previous_tv_reading = -1
	describe("手机开始录下倒数。可以先检查电视柜右侧。", &"button", "正在录制倒数")


func _capture_tv_evidence() -> void:
	if not tv_evidence.is_empty() or tv_pattern == &"message":
		return
	var current := tv_text().get_slice(":", 2).to_int()
	# Only a wrap counts. Normal ticks on the later, reversed tape are not evidence.
	var wrapped := current > previous_tv_reading if tv_pattern == &"loop" else current < previous_tv_reading
	if previous_tv_reading >= 0 and wrapped:
		tv_evidence.assign(["00:00:%02d" % previous_tv_reading, "00:00:%02d" % current])
		tv_recording = false
		describe("录到了报时回跳。去桌边按电子钟校时。", &"resolve", "已录到回跳 · 去桌边校时")
		changed.emit()
	previous_tv_reading = current


func clock_sample_count() -> int:
	return tv_evidence.size()


func _check_tv_pressure(delta: float) -> void:
	if not tv_on or not has(&"double") or blackout:
		return
	tv_pressure += delta
	if tv_pressure >= 10.0 and (phase == 3 or not has(&"tv_pressure_max")):
		var increments := int(flags.get(&"tv_ticks", 0)) + 1
		flags[&"tv_ticks"] = increments
		if increments >= 6:
			_mark(&"tv_pressure_max")
		adjust(0.05)
		tv_pressure = 0.0


func _check_mirror(delta: float, retreated: bool) -> void:
	if not has(&"mirror_test") or has(&"mirror_ok"):
		return
	if gaze == &"mirror":
		mirror_away = 0.0
		_check_mirror_hold(delta)
	else:
		mirror_hold = 0.0
		if not retreated:
			mirror_away = 0.0
			return
		if not has(&"mirror_follow"):
			_mark(&"mirror_follow")
			describe("镜子那边有脚步跟着你。继续走开。", &"follow", "继续走开。")
		mirror_away += delta
		if mirror_away >= 3.0:
			_mark(&"mirror_ok")
			adjust(-0.05)
			describe("身后的刮擦声停了。", &"resolve", "脚步停了。")
			changed.emit()


func _check_mirror_hold(delta: float) -> void:
	mirror_hold += delta
	if mirror_hold >= 3.1 and not has(&"mirror_overstayed"):
		_mark(&"mirror_overstayed")
		adjust(0.10)
		describe("倒影抬起了头。你没有。", &"mirror")


func _pick_beat() -> void:
	var threshold := 0.8 if threat >= 0.60 else 1.25
	for entry in Story.EVENTS:
		var id: StringName = entry.id
		if fired.has(id) or phase != int(entry.phase) or elapsed < float(entry.at):
			continue
		var looking: bool = entry.get("gaze", &"") == gaze and gaze_time >= threshold
		var fallback: bool = elapsed >= float(entry.get("fallback", INF))
		if id == &"door_feet" and elapsed >= 16.0 and has(&"duplicate") and has(&"clock_ok") and has(&"mirror_ok"):
			fallback = true
		if id == &"tv_stare" and tv_recording:
			fallback = true
		if entry.has("gaze") and not looking and not fallback:
			continue
		if id == &"tv_stare" and not tv_on and not fallback:
			continue
		if id == &"window_shape" and not curtain_open:
			continue
		if id == &"self_call" and not (has(&"clock_ok") or has(&"duplicate") or fallback):
			continue
		if id == &"blackout" and not (has(&"tv_ok") or fallback):
			continue
		if id == &"knock" and not (has(&"power_restored") or fallback):
			continue
		if id == &"breach" and locked and threat < 0.60:
			continue
		if id in [&"mirror_point",&"last_voice",&"last_tick",&"breach"] and finale_end >= 0.0:
			continue
		if id == &"mirror_point" and not (has(&"clock_ok") and has(&"mirror_ok") and has(&"power_restored")):
			continue
		_start_beat(id, float(entry.duration), looking)
		return


func _start_beat(id: StringName, duration: float, looking: bool) -> void:
	fired[id] = live_seconds
	active_beat = id
	beat_end = live_seconds + duration
	match id:
		&"warm_signal":
			_send(&"opening")
			describe("楼下有人试放了一束烟花。", &"firework")
		&"self_message":
			tv_pattern = &"early"
			tv_time = 0.0
			_send(&"self_warning")
		&"tv_stare":
			tv_pattern = &"loop"
			previous_tv_reading = -1
			tv_time = 0.0
			_send(&"tv_warning")
			describe("电视里的倒数又从十开始。", &"static")
		&"mirror_delay":
			_send(&"mirror_rule")
			if looking:
				begin_mirror()
		&"door_feet":
			adjust(0.05)
			describe("门缝里挤进一条窄窄的影子。", &"handle")
		&"window_shape":
			adjust(0.05)
			describe("窗外的烟花停在半空。", &"mirror")
		&"bed_phone":
			describe("床底响起了与你手机相同的铃声。", &"vibrate")
		&"corner":
			describe("墙角传来一声很轻的落脚。", &"steps")
		&"tv_double":
			tv_on = true
			tv_recording = false
			previous_tv_reading = -1
			tv_pattern = &"reverse"
			tv_time = 0.0
			_mark(&"double")
			if looking:
				_mark(&"double_seen")
			_send(&"tv_rule")
			describe("录像里出现第二个你。它替你把没做完的动作做完了。", &"static")
		&"across":
			describe("对面楼的灯在一层层熄掉。那道影子在往这一层走。", &"outside_step")
		&"self_call":
			call_pending = true
			describe("手机振动了。来电号码与你的一样。", &"vibrate")
		&"blackout":
			blackout = true
			dark_time = 0.0
			breaker_step = 0
			breaker_settle = 0.0
			breaker_tripped = false
			describe("灯灭了。电闸那边随即响起脚步。", &"power_off")
		&"knock":
			knock_time = live_seconds
			phase_clock_floor = 480
			describe("门外敲了三下。随后有人用你的声音说：“让我进来。”", &"knock", "“让我进来。”")
		&"final_tv":
			tv_pattern = &"message"
			final_flash = not blackout
			describe("电视自己亮了。", &"static")
		&"mirror_point":
			describe("倒影抬手指向你身后的窗。", &"mirror")
		&"last_voice":
			describe("门外再没声音了。玻璃外有人喘气。", &"outside_step")
		&"last_tick":
			describe("钟的下一声格外清楚。窗外还有光。", &"clock")
		&"breach":
			describe("门把手正在慢慢转动。", &"handle")
	beat_started.emit(id)
	changed.emit()


func _finish_beat(aborted: bool) -> void:
	if active_beat == &"":
		return
	var id := active_beat
	active_beat = &""
	final_flash = false
	next_beat = live_seconds + 0.65
	beat_finished.emit(id, aborted)


func _phase_ready() -> bool:
	match phase:
		0: return tv_on and has(&"heard_voicemail")
		1: return has(&"duplicate") and has(&"clock_ok") and (has(&"mirror_ok") or (timed and elapsed >= 55.0))
		2: return fired.has(&"knock") and ((locked and has(&"power_restored") and not call_pending) or (timed and elapsed >= 88.0))
	return false


func _update_finale() -> void:
	var committed := has(&"window_ok") and curtain_open
	if not committed:
		finale_end = -1.0
	if finale_end < 0.0 and committed and (not timed or elapsed >= phase_elapsed_limits.x):
		finale_clock_start = 593
		finale_end = elapsed + Story.FINALE_COUNT
		describe("时钟重新走动。还有七秒。", &"clock")
	if timed and finale_end < 0.0 and elapsed >= phase_elapsed_limits.y - 12.0 and not has(&"deadline"):
		_mark(&"deadline")
		describe("录像只剩十二秒。", &"clock")
	if remaining_seconds() == 4 and not has(&"latch_warning"):
		_mark(&"latch_warning")
		describe("它到窗台了。按住窗扣！", &"glass_hit")
	if (finale_end >= 0.0 and elapsed >= finale_end) or (timed and finale_end < 0.0 and elapsed >= phase_elapsed_limits.y):
		_advance_phase()


func _advance_phase() -> void:
	if phase == 3:
		if true_eligible():
			if has(&"rescued") and has(&"beacon"):
				_end(&"river")
			else:
				_end(&"together" if has(&"rescued") else &"true")
		elif has(&"tape_secured") and has(&"window_ok") and not has(&"window_guarded") and not has(&"window_breach"):
			_mark(&"window_breach")
			start_chase("窗扣被撞开。它钻了进来。开灯，或者躲到床侧！")
		elif has(&"tv_ok") and not tv_on and locked:
			_end(&"normal")
		elif threat >= 0.80:
			start_chase("钟要走到零点了。它在门内。")
		else:
			fail("零点到来时，房门或电视仍然给它留着入口。")
		return
	phase += 1
	elapsed = 0.0
	phase_clock_floor = 0
	phase_elapsed_limits = Vector2(Story.MIN_PHASE[phase], Story.MAX_PHASE[phase])
	match phase:
		1:
			describe("23:53。楼下的声音忽然断了一拍。", &"resolve")
		2:
			_send(&"false_rules")
			_send(&"door_rule")
			describe("楼道里传来拖动鞋底的声音。", &"steps")
		3:
			_send(&"last")
			if has(&"tape_secured") and not has(&"rescued"):
				_send(&"side_b")
			describe("整栋楼安静了。只剩下电子钟。", &"resolve")
	phase_changed.emit(phase)
	changed.emit()


func _update_entity() -> void:
	if active_beat == &"breach" or (knock_time >= 0 and not locked):
		entity = Entity.BREACH
	elif active_beat in [&"mirror_delay", &"mirror_point", &"tv_double", &"window_shape"] or (
			threat >= 0.35 and gaze in [&"mirror", &"tv"]):
		entity = Entity.MANIFEST
	elif phase >= 2 or threat >= 0.35:
		entity = Entity.STALK
	else:
		entity = Entity.OBSERVE if phase > 0 else Entity.DORMANT


func open_phone() -> void:
	_mark(&"phone")
	if clock_sample_count() == 2 and phone_evidence.is_empty() and phase > 0:
		phone_evidence = clock_text()
	changed.emit()


func play_voicemail() -> void:
	_mark(&"heard_voicemail")
	if phase >= 2:
		notify("阿遥留言：“把带子从机器里拿走。它在学你，别把整段动作留给它。”", &"warning_tape")
	elif phase == 1:
		notify("阿遥留言：“电视里那段还没有发生。镜子里的你慢了一拍。别给自己开门。”", &"voicemail_warning")
	else:
		notify("阿遥留言：“我下楼买点喝的。外面挺冷，先开电视等我，我赶在零点前回来。”", &"voicemail")


func capture_echo() -> void:
	if has(&"echo_saved"):
		return
	_mark(&"echo_saved")
	adjust(-0.21)
	_send(&"exposure")
	if has(&"call_answered"):
		_mark(&"call_ok")
		describe("录音里，电话挂断了。那道影子被留在照片上。", &"resolve", "断线。")
	else:
		notify("相片里的人正站在七秒前你站过的位置。", &"resolve")
	changed.emit()


func record_frame() -> void:
	if gaze == &"tv" and tv_on and not blackout:
		if needs_tv_recording():
			start_tv_recording()
		else:
			see_tv()
			describe("电视画面已采样。", &"button", "已采样")
	elif gaze == &"window" and phase > 0:
		_mark(&"recorded_courtyard")
		describe("取景屏的那道影子停了一下。放下手机后，它还在走。", &"button")
		_send(&"window_photo")
	elif gaze == &"mirror" and phase > 0:
		begin_mirror()
		_send(&"mirror_photo")
		describe("镜面影像已保存。", &"button", "已保存")
	else:
		notify("相机没拍到异常。", &"button")


func dock_phone(lifted: bool) -> void:
	if not lifted:
		notify("这是手机校时口。先拿起手机。", &"button")
		return
	open_phone()
	if phone_evidence.is_empty():
		notify("等电视倒数回跳。" if tv_recording else "先对准电视录下倒数。", &"static")
		return
	select_clock_evidence(&"tv")
	calibrate(&"phone")


func eject_tape() -> void:
	if not has(&"double") or has(&"tape_ejected"):
		return
	if blackout:
		notify("录像机没有电，退带键卡着。", &"button")
		return
	_mark(&"tape_ejected")
	describe("机器吐出一盘写着 0317 的带。标签日期是明天。", &"relay", "标签上写着明天。")
	changed.emit()


func take_recording() -> void:
	if not has(&"tape_ejected") or has(&"tape_secured"):
		return
	_mark(&"tape_secured")
	_send(&"side_b")
	adjust(-0.12)
	notify("带子一离开机器，楼道里的响声就停了。还剩窗外那个。", &"warning_tape")
	changed.emit()


func toggle_tv() -> void:
	tv_on = not tv_on and not final_flash
	final_flash = false
	_mark(&"tv_used")
	if not tv_on:
		if tv_recording:
			describe("电视断电，录制中断。重新开机就能再录。", &"button", "录制中断 · E 重新开机")
		tv_recording = false
		previous_tv_reading = -1
		if has(&"double"):
			_mark(&"tv_ok")
		adjust(-0.15)
		if has(&"double") and not has(&"tv_off_reflection"):
			_mark(&"tv_off_reflection")
			describe("黑屏里还有一个没有离座的轮廓。", &"mirror")
		else:
			notify("", &"button")
	else:
		notify("", &"button")
	changed.emit()


func select_clock_evidence(source: StringName) -> void:
	if phone_evidence.is_empty():
		return
	clock_evidence_rejected = source == &"tv"
	if clock_evidence_rejected:
		notify("重复报时已排除。现在决定让哪只钟对时。", &"button")
	else:
		_wrong_clock()


func calibrate(source: StringName) -> bool:
	if phase == 0 or not clock_evidence_rejected or phone_evidence.is_empty():
		return false
	if source != &"phone":
		_wrong_clock()
		clock_evidence_rejected = false
		return false
	if not has(&"clock_ok"):
		_mark(&"clock_ok")
		adjust(-0.10)
		describe("手机和电子钟同时跳了一秒。校时完成。", &"resolve", "校时完成")
		changed.emit()
	return true


func _wrong_clock() -> void:
	tv_pattern = &"loop"
	tv_time = 0.0
	if not has(&"bad_clock"):
		_mark(&"bad_clock")
		adjust(0.07)
	describe("这一路读数又回跳了。再看看记录的两帧。", &"static", "时间又回跳了。")


func take_drink() -> void:
	if not has(&"drink"):
		_mark(&"drink")
		notify("杯子还是温的。", &"button")


func duplicate_available() -> bool:
	return fired.has(&"self_message") or phase >= 2


func find_duplicate() -> void:
	if not duplicate_available():
		return
	if not has(&"duplicate"):
		_mark(&"duplicate")
		_send(&"duplicate")
		describe("第二部手机。屏幕上是你没写过的草稿。", &"vibrate")
		changed.emit()


func answer_call(reject: bool) -> void:
	if not call_pending:
		return
	call_pending = false
	if reject or has(&"echo_saved"):
		_mark(&"call_ok")
		adjust(-0.10)
		describe("已拒绝来自本机的呼叫。" if reject else "照片里传出一声忙音。对方已挂断。", &"resolve")
	else:
		_mark(&"call_answered")
		_send(&"echo")
		adjust(0.25)
		if not has(&"power_restored") and fired.has(&"blackout"):
			blackout = true
		notify("听筒里传来你刚才的呼吸。它在房间里听见了你。", &"steps")
	changed.emit()


func begin_mirror() -> void:
	if phase == 0:
		notify("镜子上有人用手指写了两个字。回来。", &"cloth")
	if phase > 0 and not has(&"mirror_test"):
		_mark(&"mirror_test")
		_send(&"mirror_rule")
		describe("你先转了头。它过了一会儿才动。转身走开，别回头。", &"mirror", "转身走开，别回头。")
		changed.emit()


func look_peephole() -> void:
	if knock_time >= 0:
		door_visits += 1
		if door_visits == 1:
			describe("走廊是空的。敲击声却还在。", &"knock", "敲击声还在。")
	changed.emit()


func inspect_peephole(seconds: float) -> void:
	if knock_time >= 0.0 and seconds >= 2.15 and not has(&"door_face"):
		_mark(&"door_face")
		describe("有人贴上猫眼。那张脸是你的。", &"peephole_tap")


func inspect_mirror(delta: float) -> void:
	if has(&"mirror_test") and not has(&"mirror_ok"):
		_check_mirror_hold(delta)


func lock_door() -> void:
	locked = not locked
	describe("门已反锁。" if locked else "门锁拨开了。", &"handle")
	changed.emit()


func respond_door() -> void:
	if knock_time >= 0 and not has(&"voice_answered"):
		_mark(&"voice_answered")
		adjust(0.20)
		notify("你刚说完“谁啊”，门外就用你的声音重复了一遍。", &"knock")


func open_door() -> void:
	if locked or knock_time < 0:
		notify("门已反锁。" if locked else "今晚就待在房间里。")
		return
	if has(&"door_opened"):
		fail("你再次打开了已经发出警告的门。")
	else:
		_mark(&"door_opened")
		adjust(0.35)
		start_chase("门把手从你手中滑脱。快去开灯，或者钻到床边。")


func toggle_light() -> void:
	if blackout:
		notify("主灯没电。拨回门边的电闸。", &"button")
		return
	light_on = not light_on
	notify("", &"button")
	if light_on and entity == Entity.CHASE:
		end_chase()
	changed.emit()


func use_breaker(action: StringName) -> bool:
	if not blackout or breaker_step >= Story.BREAKER_ACTIONS.size():
		return false
	if action != Story.BREAKER_ACTIONS[breaker_step]:
		if not has(&"breaker_error"):
			adjust(0.08)
			_mark(&"breaker_error")
		breaker_step = 0
		breaker_settle = 0.0
		breaker_tripped = true
		describe("保护跳闸。先隔离负载，再恢复供电。", &"power_off", "跳闸。先断负载。")
		return false
	if breaker_step == 1 and breaker_settle > 0.0:
		describe("指针还在摆。等指针稳定、继电器响一声。", &"button", "等表针归稳。")
		return false
	breaker_step += 1
	match action:
		&"isolate":
			breaker_tripped = false
			breaker_settle = Story.BREAKER_SETTLE
			describe("插座断开，电压开始回落。", &"handle")
			return false
		&"feed":
			describe("市电已合闸。照明回路可以带载了。", &"handle")
			return false
	blackout = false
	light_on = true
	_mark(&"power_restored")
	describe("灯管重新亮了。", &"power_on")
	if entity == Entity.CHASE:
		end_chase()
	changed.emit()
	return true


func advance_breaker(delta: float) -> void:
	if breaker_settle > 0.0:
		breaker_settle = maxf(0.0, breaker_settle - delta)
		if breaker_settle == 0.0:
			describe("继电器扣住了。电压稳定。", &"relay")


func toggle_curtain() -> void:
	curtain_open = not curtain_open
	if phase == 3 and not curtain_open:
		finale_end = -1.0
		flags[&"latch_warning"] = false
		flags[&"window_ok"] = false
		flags[&"window_guarded"] = false
		latch_hold = 0.0
	describe("窗帘拉开了。" if curtain_open else "窗帘合上了。", &"cloth")
	changed.emit()


func confirm_window() -> void:
	if phase < 3:
		notify("窗扣是冰的。现在还扣得很紧。", &"handle")
		return
	if not curtain_open:
		notify("窗扣卡在里面。要操作它，得先拉开窗帘。", &"handle")
		return
	if phase == 3 and curtain_open:
		if has(&"window_ok"):
			return
		_mark(&"window_ok")
		describe("窗扣松了。对准窗扣，按住 E 直到零点。", &"handle", "按住 E，别松手。")
		changed.emit()


func hold_window(delta: float, braced: bool) -> void:
	if remaining_seconds() not in [1, 2, 3, 4]:
		return
	latch_hold = minf(1.2, latch_hold + delta) if braced else maxf(0.0, latch_hold - delta * 2.2)
	flags[&"window_guarded"] = latch_hold > 0.70


func start_chase(reason: String) -> void:
	if entity == Entity.CHASE:
		return
	_finish_beat(true)
	entity = Entity.CHASE
	chase_seconds = 0.0
	notify(reason, &"steps")
	chase_started.emit()
	changed.emit()


func end_chase() -> void:
	entity = Entity.STALK
	hiding = false
	locked = true
	adjust(-0.32)
	elapsed = minf(elapsed, phase_elapsed_limits.y - 7.0)
	finale_end = -1.0
	next_beat = live_seconds + 2.0
	if has(&"window_breach"):
		flags[&"window_ok"] = timed
		flags[&"window_guarded"] = false
		flags[&"latch_warning"] = false
		latch_hold = 0.0
	notify("它退开了。门锁重新扣住。", &"handle")
	changed.emit()


func true_eligible() -> bool:
	return locked and not tv_on and has(&"tv_ok") and has(&"clock_ok") and has(&"call_ok") \
		and has(&"mirror_ok") and has(&"power_restored") and has(&"tape_secured") \
		and has(&"window_ok") and has(&"window_guarded") and curtain_open and threat < 0.80


func fail(reason: String) -> void:
	failure_reason = reason
	entity = Entity.ATTACK
	_end(&"failure")


func _end(id: StringName) -> void:
	_finish_beat(true)
	ending = id
	call_pending = false
	ending_reached.emit(id)

func can_play_tape() -> bool:
	return has(&"tape_secured") and has(&"power_restored") and not has(&"rescued") \
		and not call_pending and not has(&"window_ok") and entity != Entity.CHASE and not hiding and ending == &""


func rescue() -> void:
	_mark(&"rescued")
	adjust(-0.22)
	_send(&"home")
	notify("阿遥的声音从身后传来。“今年，咱们一起数。”", &"resolve")
	changed.emit()

func expose_lamp(index: int) -> void:
	if not has(&"photo_back") or has(&"beacon") or not curtain_open or has(&"window_ok"):
		return
	if index != [0,2,1][exposure]:
		exposure = 1 if index == 0 else 0
		describe("底片重叠了。跟着红灯，按左、右、中的顺序拍。",&"relay", "底片重叠，重新拍摄。")
		return
	exposure += 1
	if exposure == 3:
		_mark(&"beacon")
		_send(&"harbor")
		adjust(-.14)
		describe("三盏灯一起亮了。楼下传来阿遥的声音。",&"resolve", "楼下传来阿遥的声音。")
	else:
		describe("显影 %d / 3    下一盏等%s边。" % [exposure,"右" if exposure==1 else "中"],&"button")
