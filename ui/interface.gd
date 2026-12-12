extends CanvasLayer

const INK := Color("#eee9d9")
const SUBTLE := Color("#a7b8b5")
const ACTIVE := Color("#ff5c4b")
const CYAN := Color("#97ead6")
const TITLE = preload("res://art/river_cover.png")
const ENDS := {
	&"river":["过江以后","第五卷 · 桥", "灯灭了两盏，桥那头留着一盏。\n我们坐上零点的末班车，谁都没有回头。\n车票背面印着一行小字。\n「下一站，明天。」"],
	&"failure":["跨年失败","循环", ""],
	&"normal":["暂时生还","留在原地","零点过了。楼下的孩子还在数着九、八、七。\n对面那扇窗里，你又一次拿起了遥控器。"],
	&"true":["新年快乐","独自跨年","窗外的手松开了。你第一次听见零点的烟花。\n阿遥没来。那盘带子的背面，还有一段杂音。"],
	&"together":["两个人的零点","完整录影","烟花照亮了两双按在窗扣上的手。\n阿遥把相机放上窗台，按下十秒自拍。\n今年的合照里，终于有了拿相机的人。"],
}

var game: Node
var root: Control
var hud: Control
var overlay: Control
var content: VBoxContainer
var caption: Label
var objective: Label
var notice: Label
var final_countdown: Label
var peephole_hint: Label
var debug: Label
var atmosphere: ShaderMaterial
var caption_left := 0.0
var notice_left := 0.0
var hint_left := 0.0
var last_goal := ""
var reminder_in := 12.0
var notice_kind: StringName
var signal_badge: Control
var badge_kind: StringName
var tape_available := false
var debug_visible := false
var styles := Theme.new()
var mono := SystemFont.new()
var song := SystemFont.new()
var interference := 0.0
var counter: Label
var status: Label
var tools: Label
var meter: ColorRect
var fill: ColorRect
var locator: Label
var marker := Vector3.ZERO
var mark_left := 0.0
var front_time := 0.0
var cursor: Label
var menu_index := 0

func _ready() -> void:
	layer = 5
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC"])
	mono.font_names = PackedStringArray(["Consolas","Courier New"])
	song.font_names = PackedStringArray(["SimSun","STSong","Microsoft YaHei"])
	song.font_weight = 800
	styles.default_font = font
	styles.default_font_size = 20
	styles.set_color("font_color","Label",INK)
	styles.set_color("font_color","Button",INK)
	styles.set_color("font_hover_color","Button",CYAN)
	styles.set_color("font_focus_color","Button",CYAN)
	styles.set_stylebox("normal","Button",_box(Color("#1b282b"),Color("#364445"),0,9))
	styles.set_stylebox("hover","Button",_box(Color("#253739"),CYAN,0,9))
	styles.set_stylebox("pressed","Button",_box(Color("#442222"),ACTIVE,0,9))
	styles.set_stylebox("focus","Button",_box(Color.TRANSPARENT,CYAN,0,1))
	root = Control.new()
	root.theme = styles
	add_child(root)
	_full(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	atmosphere = ShaderMaterial.new()
	atmosphere.shader = preload("res://art/atmosphere.gdshader")
	_bar(root,0,0,1280,720,Color.WHITE).material = atmosphere
	hud = Control.new()
	root.add_child(hud)
	_full(hud)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption = _hud(130,597,1020,68,22)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective = _hud(40,49,1180,38,19)
	signal_badge = Control.new()
	signal_badge.position = Vector2(1166,36)
	signal_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	signal_badge.draw.connect(_draw_badge)
	hud.add_child(signal_badge)
	notice = _hud(856,19,382,33,18)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	notice.add_theme_color_override("font_color",CYAN)
	status = _hud(40,19,795,35,17)
	status.add_theme_color_override("font_color",CYAN)
	tools = _hud(30,662,1220,39,17)
	tools.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tools.add_theme_color_override("font_color",INK)
	final_countdown = _hud(265,470,750,48,25)
	final_countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meter = _bar(hud,490,530,300,5,Color("#353b39"))
	fill = _bar(meter,0,0,300,5,CYAN)
	locator = _hud(0,0,160,48,23)
	locator.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	locator.add_theme_color_override("font_color",Color("#ffb87b"))
	debug = _hud(25,117,1230,520,16)
	debug.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	debug.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func apply_player_font(player: Node) -> void:
	player.prompt.add_theme_font_override("font",styles.default_font)
	_outline(player.prompt)
	player.prompt.add_theme_font_size_override("font_size",20)


func render(panel: StringName) -> void:
	root.get_child(0).visible = panel != &"main"
	peephole_hint = null
	counter = null
	if is_instance_valid(overlay):
		root.remove_child(overlay)
		overlay.queue_free()
	overlay = null
	front_time = 0.0
	if panel == &"":
		return
	overlay = Control.new()
	root.add_child(overlay)
	_full(overlay)
	if panel in [&"memory",&"reverse"]:
		_show_photo(panel == &"reverse")
		return
	if panel == &"main":
		_show_main()
		return
	if panel == &"peephole":
		_show_peephole()
		hud.move_to_front()
		return
	if panel in [&"ending",&"lost",&"result"]:
		_show_ending()
		return
	_bar(overlay,0,0,1280,720,Color(0.007,0.018,0.024,0.83))
	var card := PanelContainer.new()
	overlay.add_child(card)
	var wide := panel in [&"journal",&"gallery"]
	card.position = Vector2(195,66) if wide else Vector2(321,73)
	card.size = Vector2(890,588) if wide else Vector2(638,574)
	card.add_theme_stylebox_override("panel",_box(Color("#0d171bee"),Color("#304143"),0,30))
	_bar(overlay,card.position.x,card.position.y,73,3,ACTIVE)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation",10)
	card.add_child(content)
	match panel:
		&"pause": _show_pause()
		&"settings": _show_settings()
		&"journal": _journal()
		&"gallery": _gallery()


func _process(delta: float) -> void:
	if game == null or game.run == null:
		return
	var r: RefCounted = game.run
	var tape: Node = game.tape
	var live: bool = game.panel == &""
	var hall: bool = game.panel == &"peephole"
	front_time += delta
	if live or hall:
		caption_left = maxf(0.0, caption_left-delta)
		notice_left = maxf(0.0,notice_left-delta)
		mark_left = maxf(0.0,mark_left-delta)
		hint_left = maxf(0.0,hint_left-delta)
	interference = maxf(0.0,interference-delta)
	if is_instance_valid(counter):
		var time := floori(front_time*25) % 250
		counter.text = "23:59:%02d:%02d" % [50+floori(time/25.0),time%25]
		if not game.settings.reduced and front_time > 10.0:
			front_time = 0
			disturb(0.21)
	var danger: float = tape.danger if tape.active else (1.0 if r.entity == r.Entity.CHASE else r.threat*0.5)
	atmosphere.set_shader_parameter("reduced",game.settings.reduced)
	atmosphere.set_shader_parameter("intensity",0.29+danger*0.32)
	atmosphere.set_shader_parameter("danger",danger)
	atmosphere.set_shader_parameter("menu",game.panel == &"main")
	atmosphere.set_shader_parameter("negative",tape.active and tape.negative)
	atmosphere.set_shader_parameter("tracking",interference*1.5)
	caption.visible = (live or hall) and game.settings.subtitles and caption_left>0
	notice.visible = live and notice_left>0
	objective.visible = live
	tools.visible = live
	status.visible = live
	if live:
		status.text = "●  REC    %s    /    %s" % [r.clock_text(),r.Story.PHASE_NAMES[r.phase]]
		if r.timed and r.remaining_seconds()==0:
			status.text += "    ·    限时  %02d s" % maxi(0,ceili(r.phase_elapsed_limits.y-r.elapsed))
		tools.text = ""
		if tape.active:
			status.text = "■  B 面    /    %s     %d / 3    ·    %05.1f s" % ["负片" if tape.negative else "正片",tape.index,tape.duration]
			tools.text = "负片曝光余量  %.1f 秒    /    误判 %d 次 · 第二次将被抹除" % [tape.left,tape.mistakes] if tape.index < 3 else "它正在追你"
			status.add_theme_color_override("font_color",ACTIVE if tape.negative or tape.index == 3 else CYAN)
		else:
			status.add_theme_color_override("font_color",CYAN)
			if r.blackout and not r.call_pending:
				tools.text = "F  补光    /    断开负载后，等待表针归稳" if game.breaker_open else "配电箱在门的左侧    /    F  补光"
			elif game.phone_raised:
				tools.text = "左键 / R 拍摄    右键 / Q 退出取景    Tab 放下" if game.phone_camera_on else "左键 / R 留言    C 取景    J 短信    Tab 放下"
				if game.phone_camera_on and game.views.framed:
					tools.text = "●   人影已入镜     /     左键或 R 拍摄"
				if game.lanterns_visible() and not (game.views.framed and r.has(&"call_answered")):
					tools.text = "江灯   %d / 3     当前亮起  %s     ·     R 拍摄     Q 退出" % [r.exposure,["左","中","右"][game.views.courtyard.lit]]
				elif r.has(&"photo_back") and game.phone_camera_on and not r.has(&"beacon") and not game.views.framed:
					tools.text = "拉开窗帘，走到窗前按 G 对准江灯    /    Q 退出"
				if r.call_pending:
					tools.text = "本机 0317     左键 / R 接起     右键 / Q 拒绝"
			elif r.can_play_tape():
				tools.text = "B  播放录像背面  ·  寻找阿遥      /      J  记录"
			elif r.phase == 0 and r.elapsed < 16:
				var look := "移动鼠标转向    F2 释放鼠标" if game.player.capture_requested else "右键拖动转向    F2 锁定鼠标"
				tools.text = "WASD 移动    " + look + "    E 或左键交互    Tab 手机    J 短信"
			elif r.phase == 3 and not r.has(&"tape_secured") and not r.has(&"window_ok"):
				tools.text = "录像带还留在电视下方。"
			elif r.phase == 1 and not r.has(&"photo_back"):
				tools.text = "可选    /    G  寻找床头合照"
			elif r.has(&"photo_back") and not r.has(&"beacon") and not r.has(&"window_ok"):
				tools.text = "江灯    /    G 定位    Tab 举起手机    C 取景    R 拍摄"
	var remaining: int = r.remaining_seconds()
	final_countdown.visible = live and remaining>0
	meter.visible = live and (remaining>0 or (tape.active and tape.index<3))
	if final_countdown.visible:
		final_countdown.text = "零点   %02d    /    %s" % [remaining,"窗扣已稳，保持" if r.has(&"window_guarded") else "按住 E"]
		fill.size.x = 300*r.latch_hold/1.2
		fill.color = CYAN if r.has(&"window_guarded") else ACTIVE
	elif tape.active:
		meter.position.y = 654
		fill.size.x = 300*clampf(tape.left/tape.capacity,0,1)
		fill.color = CYAN if tape.left>5 else ACTIVE
	if not tape.active:
		meter.position.y = 530
	locator.visible = live and mark_left>0 and not tape.active and not game.player.camera.is_position_behind(marker)
	if locator.visible:
		locator.position = game.player.camera.unproject_position(marker)-Vector2(80,52)
		var observing: bool = game.target_prop == &"tv" and r.tv_on and r.needs_tv_recording()
		locator.text = "靠近  ▾" if not observing and game.player.camera.global_position.distance_to(marker)>2.2 else "▾"
	if is_instance_valid(peephole_hint):
		peephole_hint.text = "再等一下    ·    E 离开" if r.knock_time>=0 and game.hall_seconds<2.15 else "E    离开猫眼"
	signal_badge.visible = false
	if game.settings.minimal:
		if live and game.settings.hints and not tape.active and not r.hiding and remaining == 0 and r.entity != r.Entity.CHASE:
			_update_reminder(delta)
		_minimal(live,r,tape,remaining)
	debug.visible = debug_visible and live
	if debug.visible:
		debug.text = "%s / %.2f / %s\n%s\n%s" % [r.gaze,r.threat,r.entity,r.fired.keys(),r.flags]


func _update_reminder(delta: float) -> void:
	if last_goal != objective.text:
		last_goal = objective.text
		reminder_in = 12.0
		return
	reminder_in -= delta
	if reminder_in <= 0.0 and hint_left <= 0.0 and caption_left <= 0.0 and notice_left <= 0.0:
		# Passive reminders never turn the camera or move the pointer.
		hint_left = 3.0
		reminder_in = 30.0


func _minimal(live: bool, r: RefCounted, tape: Node, remaining: int) -> void:
	var help := hint_left>0.
	status.visible = false
	tools.visible = false
	notice.visible = false
	objective.visible = live and help and remaining == 0
	if is_instance_valid(peephole_hint):
		peephole_hint.text = "E"
	if not live:
		return
	if remaining>0:
		final_countdown.text = "%02d" % remaining if r.has(&"window_guarded") else "%02d    按住 E" % remaining
	elif tape.active:
		meter.visible = tape.index<3 and (tape.negative or tape.left<5. or help)
		if tape.index==3:
			tools.text = "Shift   冲刺"
			tools.visible = true
		elif tape.negative or help:
			status.text = "B    %d / 3     %.1f s" % [tape.index,tape.left]
			status.visible = true
	elif r.timed:
		status.visible = true
		status.text = "%02d s" % maxi(0,ceili(r.phase_elapsed_limits.y-r.elapsed))
	if tape.active:
		return
	var can_play: bool = r.can_play_tape()
	if can_play and not tape_available:
		show_notice("",&"tape")
	tape_available = can_play
	var badge := notice_kind if notice_left>0 else &""
	if r.call_pending and not game.phone_raised:
		badge = &"phone"
	elif game.phone_raised:
		badge = &""
	if badge in [&"phone",&"mail",&"tape"] and not help and remaining<=0:
		if badge_kind != badge:
			badge_kind = badge
			signal_badge.queue_redraw()
		signal_badge.visible = true
	elif badge==&"chase":
		tools.text = "Shift   冲刺     ·     躲到床边"
		tools.visible = true
	if r.hiding:
		tools.text = "E  起身"
		tools.visible = true
	elif game.phone_raised and game.phone_camera_on and not r.call_pending:
		if game.views.framed and r.has(&"call_answered"):
			tools.text = "●   R"
			tools.visible = true
		elif game.lanterns_visible():
			tools.text = "R    " + "● ".repeat(r.exposure) + "○ ".repeat(3-r.exposure)
			tools.visible = true
		elif game.views.framed:
			tools.text = "●   R"
			tools.visible = true
	elif help and can_play:
		tools.text = "B  录像背面"
		tools.visible = true


func _draw_badge() -> void:
	var ink := Color("f5eedc")
	var badge := signal_badge
	badge.draw_circle(Vector2.ZERO,23,Color("071214bb"),true,-1,true)
	var key := "J"
	match badge_kind:
		&"phone":
			key = "Tab"
			badge.draw_rect(Rect2(-7,-12,14,24),ink,false,1.7,true)
			badge.draw_line(Vector2(-3,8),Vector2(3,8),ink,1.7,true)
		&"mail":
			badge.draw_rect(Rect2(-12,-8,24,16),ink,false,1.7,true)
			badge.draw_polyline(PackedVector2Array([Vector2(-12,-8),Vector2(0,2),Vector2(12,-8)]),ink,1.7,true)
		&"tape":
			key = "B"
			badge.draw_rect(Rect2(-13,-8,26,16),ink,false,1.7,true)
			for x in [-6,6]:
				badge.draw_circle(Vector2(x,0),3,ink,false,1.5,true)
	badge.draw_circle(Vector2(14,-13),4,ACTIVE,true,-1,true)
	badge.draw_string(mono,Vector2(30,6),key,HORIZONTAL_ALIGNMENT_LEFT,-1,18,ink)


func reveal_hint() -> void:
	hint_left = 3.5
	reminder_in = 30.0


func locate(at: Vector3) -> void:
	marker = at
	mark_left = 3.2


func disturb(amount: float) -> void:
	interference = maxf(interference,amount)


func show_caption(words: String) -> void:
	if not words.is_empty():
		caption.text = words
		caption_left = clampf(2.8+words.length()*0.075,3.5,7.0)
		if game.settings.minimal and words.length()<18:
			caption_left = 2.15


func show_notice(words: String, kind: StringName = &"") -> void:
	notice_kind = kind
	notice.text = words
	notice_left = 2.35 if game.settings.minimal else 5.0


func clear_notifications() -> void:
	caption_left = 0.0
	notice_left = 0.0
	hint_left = 0.0
	last_goal = ""
	reminder_in = 12.0
	tape_available = false
	mark_left = 0.0


func _show_main() -> void:
	var cover := TextureRect.new()
	cover.texture = TITLE
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	overlay.add_child(cover)
	_full(cover)
	_bar(overlay,0,0,1280,720,Color.WHITE).material = atmosphere
	for x in [36,1244]:
		for y in [32,688]:
			_bar(overlay,x if x<100 else x-26,y,26,2,Color("#d1dbd892"))
			_bar(overlay,x,y if y<100 else y-23,2,23,Color("#d1dbd892"))
	_fixed(overlay,"●",66,45,22,26,15,ACTIVE)
	_fixed(overlay,"REC    CH 03    /    SP",91,45,324,26,17,INK,mono)
	counter = _fixed(overlay,"23:59:53:00",1040,45,169,26,20,INK,mono)
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bar(overlay,102,153,46,2,ACTIVE)
	_fixed(overlay,"嘉 陵 路    /    第  0 3 1 7  号 带",162,139,424,28,16,SUBTLE)
	var title := "跨年失败"
	for i in 4:
		var x := 94+114*i
		_fixed(overlay,title[i],x+3,161,132,129,110,Color("#911e21"),song)
		_fixed(overlay,title[i],x,159,132,129,110,INK,song)
	_bar(overlay,105,313,383,1,Color("#687173"))
	_fixed(overlay,"N E W   Y E A R   F A I L E D",105,270,425,47,17,SUBTLE,mono)
	_fixed(overlay,"V 4.0",495,291,87,44,19,ACTIVE,mono)
	content = VBoxContainer.new()
	content.position = Vector2(137,356)
	content.size = Vector2(305,225)
	content.add_theme_constant_override("separation",4)
	overlay.add_child(content)
	cursor = _fixed(overlay,"▶",103,355,36,46,18,ACTIVE)
	if not game.archive.checkpoint.is_empty():
		_menu_button("继续录像    " + game.archive.checkpoint.get("stamp",game.run.Story.CLOCK_MARKS_TEXT[game.archive.checkpoint.phase]),game.continue_run)
	_menu_button("进入房间",game.start_game.bind(false))
	_menu_button("录像档案",game.set_panel.bind(&"gallery"))
	_menu_button("设置",game.open_settings)
	_menu_button("退出",game.quit_game)
	_select(0,false)
	_fixed(overlay,"12.31   /   23:50",103,624,236,35,16,INK,mono)
	_fixed(overlay,"建议佩戴耳机   ·   含闪烁与突发音效",291,624,461,35,15,SUBTLE)
	if not game.archive.checkpoint.is_empty():
		_fixed(overlay,"新开一局会替换当前进度",365,413,303,31,15,SUBTLE)
	_fixed(overlay,"TAPE   A   ━━━━   B",981,624,232,35,17,INK,mono).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _select(i: int, play := true) -> void:
	if not is_instance_valid(cursor):
		return
	menu_index = i
	cursor.position.y = 355+i*48
	for j in content.get_child_count():
		var button := content.get_child(j) as Button
		button.add_theme_color_override("font_color",INK if i == j else SUBTLE)
	if play:
		game.sound.play(&"button",-15.0,0.87)


func _menu_button(words: String, callback: Callable) -> void:
	var button := _add_button(content,words,callback)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size",23)
	for state in ["normal","hover","pressed","focus"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	button.mouse_entered.connect(_select.bind(button.get_index(),true))
	button.focus_entered.connect(_select.bind(button.get_index(),true))


func _unhandled_key_input(event: InputEvent) -> void:
	if game.panel != &"main" or not event.pressed:
		return
	if event.is_action_pressed("ui_accept"):
		(content.get_child(menu_index) as Button).pressed.emit()
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		_select(posmod(menu_index+(-1 if event.is_action_pressed("ui_up") else 1),content.get_child_count()))
	else:
		return
	get_viewport().set_input_as_handled()


func _show_pause() -> void:
	_add_text(content,"Ⅱ    暂停录像",36)
	_add_text(content,game.run.clock_text()+"   /   "+("录像背面" if game.tape.active else game.run.Story.PHASE_NAMES[game.run.phase]),18,CYAN)
	_add_button(content,"继续游戏",game.set_panel.bind(&""))
	if game.tape.active and not game.archive.standalone:
		_add_button(content,"退出录像背面",game.stop_tape)
	elif not game.archive.standalone:
		_add_button(content,"重读最近存档",game.continue_run)
	_add_button(content,"设置",game.open_settings)
	_add_button(content,"返回主菜单",game.back_to_menu)
	_add_button(content,"退出游戏",game.quit_game)
	_filler(content)
	if game.settings.minimal:
		_add_text(content,"H  目标     G  合照     J  短信     Tab  手机     F2  鼠标",17,SUBTLE)
		return
	_add_text(content,"WASD 移动  ·  鼠标转向  ·  F2 锁定或释放鼠标\nE 交互  ·  Shift 冲刺  ·  Ctrl 蹲下  ·  F 补光  ·  F11 全屏\nTab 手机  ·  J 短信  ·  H 主线  ·  G 合照  ·  C 取景",17,SUBTLE)


func _show_settings() -> void:
	_add_text(content,"设置    /    SET",32)
	_add_slider("鼠标灵敏度",&"sensitivity",0.001,0.006,0.0001)
	_add_slider("主音量",&"master",0.0,1.0,0.01)
	_add_slider("音乐",&"music",0.0,1.0,0.01)
	_add_slider("音效",&"effects",0.0,1.0,0.01)
	content.add_theme_constant_override("separation",6)
	_add_check("精简界面    /    按 H 查看目标",&"minimal")
	_add_check("声音字幕",&"subtitles")
	_add_check("减弱闪烁与信号干扰",&"reduced")
	_add_check("调查提示与异常线索",&"hints")
	_add_check("性能模式    /    降低 3D 分辨率与阴影开销",&"economy")
	_add_check("全屏    F11",&"fullscreen")
	_filler(content)
	_add_button(content,"返回",game.close_settings)


func _journal() -> void:
	var r: RefCounted = game.run
	var total := ceili(r.messages.size()/3.0)
	_add_text(content,"0317    /    短信记录                                      %02d  /  %02d" % [game.page+1,total],24)
	for i in 3:
		var n: int = r.messages.size()-1-game.page*3-i
		if n < 0:
			break
		var msg: Dictionary = r.messages[n]
		_add_text(content,msg.clock+"     "+msg.from,17,ACTIVE if msg.from=="未知号码" else CYAN)
		_add_text(content,msg.text,20)
	_filler(content)
	var evidence := "尚无记录" if r.tv_evidence.is_empty() else "   →   ".join(r.tv_evidence)
	_add_text(content,"电视   "+evidence+"       手机   "+("未采样" if r.phone_evidence.is_empty() else r.phone_evidence),17,SUBTLE)
	var proofs := PackedStringArray()
	for pair in [[&"clock_ok","校时"],[&"duplicate","第二部手机"],[&"mirror_ok","倒影"],[&"call_ok","断线"],[&"power_restored","供电"],[&"tape_secured","取带"],[&"rescued","背面"],[&"beacon","江灯"]]:
		proofs.append(("✓ " if r.has(pair[0]) else "· ")+pair[1])
	_add_text(content,"    /    ".join(proofs),16,CYAN)
	var row := HBoxContainer.new()
	content.add_child(row)
	_add_button(row,"较新",_page.bind(-1)).disabled = game.page == 0
	_add_button(row,"较早",_page.bind(1)).disabled = game.page+1 >= total
	_add_button(row,"J    返回房间",game.set_panel.bind(&""))


func _page(i: int) -> void:
	game.page += i
	game.refresh_panel()


func _gallery() -> void:
	var deck = game.archive
	_add_text(content,"录像档案    /    %d ⁄ 5" % deck.endings.size(),32)
	for id in ENDS:
		var known: bool = deck.endings.has(id)
		var clue: String = {&"river":"翻开旧照片，循灯回家，两个人一起过江。",&"normal":"关电视，锁门。", &"failure":"有没有人替你开门？", &"true":"拒绝自己，带走录像，守住窗户。", &"together":"别把阿遥留在背面。"}[id]
		_add_text(content,("■   "+ENDS[id][0]+"    × "+str(deck.endings[id]) if known else "□   未回收")+"      /      "+clue,19,INK if known else SUBTLE)
	_filler(content)
	_add_text(content,"限时模式会自动推进调查，开始新局会更新阶段存档。",17,SUBTLE)
	_add_button(content,"开始限时模式",game.start_timed)
	var best: float = deck.best_time
	_add_button(content,"录像背面    /    最快 %.1f 秒" % best if best>0 else "完成一次背面回放后解锁独立挑战",game.practice).disabled = best<=0
	_add_button(content,"返回",game.set_panel.bind(&"main"))


func _show_peephole() -> void:
	var texture := TextureRect.new()
	overlay.add_child(texture)
	_full(texture)
	texture.texture = game.views.hall_texture()
	texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var mask := _bar(overlay,0,0,1280,720,Color.WHITE)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://art/peephole.gdshader")
	mask.material = mat
	peephole_hint = _fixed(overlay,"",435,650,410,40,18,SUBTLE)
	peephole_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _show_ending() -> void:
	var panel: StringName = game.panel
	var id: StringName = game.run.ending
	var lost := panel == &"lost"
	var result := panel == &"result"
	var failure := id == &"failure"
	if failure or lost or id in [&"together",&"river"]:
		root.get_child(0).hide()
		var cover := TextureRect.new()
		cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cover.texture = preload("res://art/midnight.png") if id == &"together" else preload("res://art/afterimage.png")
		if id == &"river":
			cover.texture = preload("res://art/river.png")
			cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		overlay.add_child(cover)
		_full(cover)
		_bar(overlay,0,0,1280,720,Color.WHITE).material = atmosphere
	var fade := TextureRect.new()
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.colors = PackedColorArray([Color("#060b0ff1"),Color("#070c10d1"),Color("#080a0c03")])
	gradient.gradient.offsets = PackedFloat32Array([0,0.36,0.68])
	fade.texture = gradient
	overlay.add_child(fade)
	_full(fade)
	var title: String = "曝光过度" if lost else ("背面已回收" if result else ENDS[id][0])
	var badge: String = "B  /  0317" if lost or result else "END    /    "+ENDS[id][1]
	var words: String = game.tape_reason if lost else ("用时 %.1f 秒    /    误判 %d 次" % [game.tape.duration,game.tape.mistakes] if result else (game.run.failure_reason if failure else ENDS[id][2]))
	_fixed(overlay,badge,82,101,500,44,20,ACTIVE if lost or failure else CYAN)
	_fixed(overlay,title,75,150,560,99,66,INK,song)
	var copy := _fixed(overlay,words,82,259,530,139,21,SUBTLE)
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	content = VBoxContainer.new()
	overlay.add_child(content)
	content.position = Vector2(82,428)
	content.size = Vector2(351,175)
	content.add_theme_constant_override("separation",10)
	if lost or result:
		_add_button(content,"重新回放",game.retry_tape)
		if not game.archive.standalone:
			_add_button(content,"返回房间",game.stop_tape)
	else:
		_add_button(content,"重读最近存档",game.continue_run)
		_add_button(content,"回到 23:50",game.start_game.bind(failure))
	_add_button(content,"主菜单",game.back_to_menu)
	if not game.settings.reduced:
		overlay.modulate.a = 0.0
		overlay.create_tween().tween_property(overlay,"modulate:a",1.0,0.65 if lost or failure else 2.5)


func _fixed(parent: Node,words: String,x: float,y: float,w: float,h: float,fs: int,color: Color,font: Font = null) -> Label:
	var label := _add_text(parent,"",fs,color)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.position = Vector2(x,y)
	label.size = Vector2(w,h)
	label.text = words
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font:
		label.add_theme_font_override("font",font)
	return label


func _hud(x: float,y: float,w: float,h: float,fs: int) -> Label:
	var label := _fixed(hud,"",x,y,w,h,fs,INK)
	_outline(label)
	return label


func _outline(label: Label) -> void:
	label.add_theme_color_override("font_outline_color",Color("#060e10"))
	label.add_theme_constant_override("outline_size",3)
	label.add_theme_color_override("font_shadow_color",Color("000000cf"))
	label.add_theme_constant_override("shadow_offset_y",2)
	label.add_theme_constant_override("shadow_outline_size",3)


func _bar(parent: Node,x: float,y: float,w: float,h: float,color: Color) -> ColorRect:
	var bar := ColorRect.new()
	parent.add_child(bar)
	bar.position = Vector2(x,y)
	bar.size = Vector2(w,h)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.color = color
	return bar



func _add_slider(title: String, id: StringName, minimum: float, maximum: float, step: float) -> void:
	var row := HBoxContainer.new()
	content.add_child(row)
	var name := _add_text(row, title, 18)
	name.custom_minimum_size.x = 126
	var slider := HSlider.new()
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value = game.settings[id]
	slider.value_changed.connect(func(value: float) -> void: game.set_setting(id, value))
	row.add_child(slider)


func _add_check(title: String, id: StringName) -> void:
	var check := CheckButton.new()
	check.text = title
	check.button_pressed = game.settings[id]
	check.toggled.connect(func(value: bool) -> void: game.set_setting(id, value))
	content.add_child(check)


func _add_text(parent: Node, words: String, font_size: int, color: Color = INK) -> Label:
	var label := Label.new()
	label.text = words
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _add_button(parent: Node, words: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = words
	button.custom_minimum_size.y = 44
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _filler(parent: Node) -> void:
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(spacer)


func _box(bg: Color, border: Color, radius: int, inset: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_content_margin(side, inset)
	return box


func _full(control: Control) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)



func _show_photo(reverse: bool) -> void:
	_bar(overlay,0,0,1280,720,Color("02090de0"))
	var sheet := Control.new()
	overlay.add_child(sheet)
	sheet.position = Vector2(163,88)
	sheet.pivot_offset = Vector2(250,270)
	sheet.rotation = .044 if reverse else -.065
	_bar(sheet,9,12,498,540,Color("03050492"))
	_bar(sheet,0,0,498,540,Color("e9dbbd"))
	if reverse:
		_fixed(sheet,"10 / 17     嘉陵路",40,46,416,46,23,Color("78362c"),song)
		_bar(sheet,40,104,414,1,Color("bdae94"))
		var pen := SystemFont.new()
		pen.font_names = PackedStringArray(["KaiTi","SimSun"])
		_fixed(sheet,"如果有一天你又忘记了，\n就去窗前等我。\n让红灯替你按三次快门。",40,135,425,158,28,Color("413932"),pen)
		for i in 3:
			var x := 65+i*141
			_bar(sheet,x,331,76,76,Color("863329"))
			_fixed(sheet,["左","右","中"][i],x+17,341,55,50,39,Color("f9db9f"),pen)
		_fixed(sheet,"——  阿遥",301,439,170,50,27,Color("463931"),pen)
	else:
		var pic := TextureRect.new()
		var atlas := AtlasTexture.new()
		atlas.atlas = preload("res://art/portraits.png")
		var half := atlas.atlas.get_size()*.5
		atlas.region = Rect2(Vector2(2,half.y+2),half-Vector2(4,4))
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.texture = atlas
		pic.position = Vector2(20,20)
		pic.size = Vector2(458,458)
		sheet.add_child(pic)
		_fixed(sheet,"嘉陵路    /    10.17",28,482,430,46,22,Color("423932"),song)
	_fixed(overlay,"03  /  17      ·      CONTACT PRINT",757,177,420,30,18,CYAN,mono)
	_fixed(overlay,"相纸背面" if reverse else "十月的合照",750,219,458,79,48,INK,song)
	if game.settings.minimal:
		_fixed(overlay,"G  窗前     Tab  手机     C  取景     R  拍摄" if reverse else "那天只有我们。谁按下了快门？",757,320,459,65,20,SUBTLE)
	else:
		_fixed(overlay,"拉开窗帘，按 G 转向江面。\nTab 举起手机，按 C 取景。\n等红灯到位，按 R 拍下它。" if reverse else "桥上的风把围巾吹散了。\n我记得那天只有我们两个。\n那是谁在拿相机？",757,320,459,109,22,SUBTLE)
	var buttons := VBoxContainer.new()
	buttons.position = Vector2(757,470)
	buttons.size = Vector2(307,56)
	overlay.add_child(buttons)
	_add_button(buttons,"E    放回相框" if reverse else "E    翻到背面",game.turn_photo)
	_fixed(overlay,"Esc    返回",757,546,190,44,18,SUBTLE)
	if not game.settings.reduced:
		sheet.scale.x = .08
		sheet.create_tween().tween_property(sheet,"scale:x",1.,.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
