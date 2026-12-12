extends RefCounted

signal cue(id: StringName, text: String, compact: String)
signal changed
const Story = preload("res://game/story.gd")

var step := 0
var difficulty := 1
var flags := {}
var notes: Array = []
var sailing := 0
var frequencies := []
var bags := []
var order := []
var stamps := 0
var answers := []
var mistakes := 0
var live_seconds := 0.
var elapsed := 0.
var threat := 0.
var ending := &""
var timed := false

# Original television and recorder state. Phase is the programme, independent of location.
var phase := 0
var tv_on := false
var tv_pattern := &"normal"
var tv_recording := false
var tv_time := 0.
var previous_tv_reading := -1
var tv_evidence: Array[String] = []
var active_beat := &""
var fired := {}
var locked := false
var blackout := false
var final_flash := false
var gaze := &""
var gaze_time := 0.
var knock_time := -1.
var tv_played := 0.

func begin(level: int) -> void:
	difficulty = level
	timed = level==2
	sailing = randi_range(1,3)
	for n in 4:
		frequencies.append(12+23*n+randi_range(-5,5))
	for i in 3:
		bags.append(i*2+randi_range(0,1))
		order.append(i)
	order.shuffle()
	note(&"letter")

func code() -> String:
	return Story.ROUTES[sailing].replace(":","")

func radio_count() -> int:
	return int(has(&"channel0"))+int(has(&"channel1"))+int(has(&"channel2"))

func relics() -> int:
	var n := 0
	for id in Story.RELICS:
		n += int(has(id))
	return n

func note(id: StringName) -> void:
	if not has(id):
		notes.append(id)
		_mark(id)

func next(n: int) -> void:
	step=n
	elapsed=0
	threat=0.
	changed.emit()

func rescue() -> void:
	_mark(&"rescued")
	note(&"home")
	phase = 3
	tv_pattern = &"message"
	final_flash = true
	locked = true
	active_beat = &"final_tv"
	next(4)
	describe("阿遥把票根塞进我手里。电梯门开在渡口。","horn")

func notify(words: String, sound: StringName = &"") -> void:
	describe(words,sound)

func describe(words: String, sound: StringName, compact := "") -> void:
	cue.emit(sound,words,compact)

func adjust(amount: float) -> void:
	threat = clampf(threat+amount,0.,1.)

func clock_text(seconds := true) -> String:
	var text: String = Story.TIMES[step]
	return text+(":%02d" % mini(59,floori(elapsed))) if seconds else text

func advance(delta: float, target: StringName) -> void:
	live_seconds+=delta
	elapsed+=delta
	tv_time+=delta
	if tv_on and phase==0:
		tv_played+=delta
		if tv_played>=11.1:
			phase=1
			tv_pattern=&"loop"
			fired[&"tv_stare"]=true
			active_beat=&"tv_stare"
			tv_time=0
			gaze_time=0
			describe("报时在重复。看着屏幕，把这段倒数录下来。",&"static")
	if tv_time>2.5 and not final_flash:
		active_beat=&""
	_set_gaze(target,delta)
	if tv_recording and tv_on and tv_pattern==&"loop":
		_capture_tv_evidence()
		if clock_sample_count()==2:
			next(1)
	if final_flash and elapsed>=3.6:
		final_flash=false
		active_beat=&""

func reveal_double() -> void:
	phase=2
	tv_on=true
	tv_pattern=&"reverse"
	active_beat=&"tv_double"
	tv_time=0.
	_mark(&"double")
	next(3)

func can_play_tape() -> bool:
	return step==3 and has(&"tape_secured")

func duplicate_available() -> bool:
	return phase>=1 and not has(&"duplicate") and step<4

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
			_mark(&"tracking")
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
		describe("倒数从零跳回了十。站内电话响了。", &"resolve", "已录到回跳")
		changed.emit()
	previous_tv_reading = current


func clock_sample_count() -> int:
	return tv_evidence.size()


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
	_mark(&"side_b")
	adjust(-0.12)
	notify("按 B 播放背面。回到三楼，找到阿遥。", &"spool")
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




