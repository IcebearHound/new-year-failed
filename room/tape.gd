extends Node3D

# Tape B shares the player's camera and physics. Its clock is separate from the flat.
const Models = preload("res://room/models.gd")
const SetArt = preload("res://room/set_dressing.gd")
const Views = preload("res://room/views.gd")
const BASE := -40.0
const EXIT := -19.6
const DIST := [3.8, 9.1, 14.4]
const CLUES := ["门牌的数字", "门上的福字", "地上的熊", "门口的人影", "春联上的字"]
const ECHOES := ["“电梯开了三次。每一层都是三楼。”", "“门里的你说，我已经进去了。”", "“这次，换我给你开门。快跑！”"]
var game: Node
var stage: Node3D
var active := false
var negative := false
var index := 0
var choices: Array[int] = []
var types := [0, 1, 2, 3, 4]
var doors := {}
var lights: Array[OmniLight3D] = []
var watcher: Node3D
var seen := {}
var left := 0.0
var capacity := 16.0
var caught_up := 0
var duration := 0.0
var escaped := 0.0
var danger := 0.0
var mistakes := 0
var hall_environment := Environment.new()
var previous := Transform3D.IDENTITY
var previous_pitch := 0.0
var lamp := false
var exit_sign: Label3D
var gate: StaticBody3D
var return_sign: Label3D


func setup(target: Node) -> void:
	game = target
	position.z = BASE
	stage = game.views.set_art
	hall_environment.background_mode = Environment.BG_COLOR
	hall_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	hall_environment.ambient_light_color = Color("#617d93")
	hall_environment.ambient_light_energy = 0.10
	hall_environment.glow_enabled = true
	hall_environment.glow_intensity = .66
	hall_environment.ssao_enabled = true
	hall_environment.ssao_radius = .41
	hall_environment.ssao_intensity = 2.9
	hall_environment.ssao_light_affect = .65
	hall_environment.fog_enabled = true
	hall_environment.fog_light_color = Color("#286161")
	hall_environment.fog_light_energy = 0.36
	hall_environment.fog_density = 0.038
	_build()
	hide()


func _solid(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at
	add_child(body)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	return body


func _box(at: Vector3, size: Vector3, ink: Color, glow := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = ink
	if glow:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.position = at
	add_child(piece)
	return piece


func _build() -> void:
	_passage()
	_solid(Vector3(0,-0.1,-8), Vector3(3.4,0.2,26))
	for side in [-1, 1]:
		_solid(Vector3(side*1.54,1.5,-8), Vector3(0.2,3,26))
		stage.box(self,Vector3(side*1.46,0.49,-8),Vector3(0.06,0.98,26),stage.JADE)
		for y in [0.08, 0.98, 2.61]:
			_box(Vector3(side*1.42,y,-8),Vector3(0.1,0.07,26), Color("#392f2b"))
		for i in 12:
			var wall := Models.fit(self,Views.LobbyWall,Vector3(side*1.53,0,3.0-2.1*i),Vector3(0.12,2.82,2.12),-side*PI/2)
			stage.weather(wall,true)
	for i in 4:

		Models.fit(self, Views.Tile, Vector3(0,2.76,1-6*i),Vector3(3.04,0.06,6.02), PI/2)
		var z := -2.8 - 5.2*i
		Models.fit(self,Views.Tube,Vector3(0,2.65,z),Vector3(0.36,0.11,1.2),PI/2)
		for x in [-0.08,0.08]:
			stage.box(self,Vector3(x,2.633,z),Vector3(0.041,0.029,1.08), "+88ffdd")
		var light: OmniLight3D = stage.lamp(Vector3(0,2.35,z), Color("#8affe1"),1.26,5.8)
		light.reparent(self,false)
		light.shadow_enabled = true
		lights.append(light)
		_lantern(Vector3(1.1 if i%2 else -1.1,2.22,z-1.8))
	for z in [3.76,EXIT-0.28]:
		_solid(Vector3(0,1.5,z),Vector3(3.2,3,0.2))
		Models.fit(self,Views.LobbyWall,Vector3(0,0,z),Vector3(3.1,2.9,0.11),PI if z>0 else 0.0)
	Models.fit(self,Views.Lift,Vector3(0,0,EXIT),Vector3(2.05,2.43,0.19))
	Models.fit(self,Views.Mat,Vector3(0,0,EXIT+0.6),Vector3(1.7,0.02,0.93))
	Models.fit(self,Views.Umbrellas,Vector3(1.15,0,-1.3),Vector3(0.31,0.63,0.4))
	Models.fit(self,Views.Mailboxes,Vector3(-1.35,1.08,-0.9),Vector3(0.15,0.85,1.62),PI/2)
	exit_sign = stage.face_text(self,Vector3(0,1.56,EXIT+0.15),"",0.008,Color("#ff7568"))
	return_sign = stage.face_text(self,Vector3(0,1.45,3.63),"别回头",0.01,Color("#ff6659"),PI)
	game._hit(&"lift",Vector3(0,1.18,BASE+EXIT+0.18),Vector3(2.36,2.36,0.28))
	for pair in 3:
		for side in [-1,1]:
			_door(pair,side)
	# Each locked section has an actual collision barrier, sign and physical chain.
	gate = _solid(Vector3.ZERO,Vector3(3.0,2.9,0.06))
	for y in [0.66,1.32]:
		var stripe := _box(Vector3(0,y,0),Vector3(3,0.08,0.045),Color("#c94033"))
		stripe.reparent(gate,false)
		stripe.rotation.z = 0.16 if y<1 else -0.16
	for y in [.66,1.32]:
		var tape_face: Node3D = stage.mount(gate,Vector3(0,y,.027))
		tape_face.rotation.z = .16 if y<1 else -.16
		for x in [-.923,-.46,0,.46,.923]:
			stage.face_text(tape_face,Vector3(x,0,.002),"封  存    /    0317",.00173,Color("fff0b1")).outline_size = 0
	watcher = Views.Resident.spawn(self,Vector3.ZERO,true,2.21,PI)
	watcher.reach = 0.83
	Models.clip(watcher,"walk")


func _lantern(at: Vector3) -> void:
	var body := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.19
	ball.height = 0.32
	body.mesh = ball
	body.material_override = preload("res://art/lantern.tres")
	body.position = at
	add_child(body)
	for h in [-0.16,0.16]:
		_box(at+Vector3.UP*h,Vector3(0.17,0.05,0.17),Color("#ac7339"))
	_box(at+Vector3.UP*0.34,Vector3(0.015,0.4,0.015), Color("#1f1310"))
	for i in 5:
		_box(at+Vector3((i-2)*0.013,-0.28,0),Vector3(0.008,0.23,0.009),Color("#cc2d16"))
	var bulb: OmniLight3D = stage.lamp(at+Vector3.DOWN*0.23, Color("#ff260c"),1.36,3.1)
	bulb.reparent(self,false)


func _door(pair: int, side: int) -> void:
	var z: float = -DIST[pair]
	var yaw := -side*PI/2
	var id := StringName("unit_%d_%d" % [pair,side])
	var number := "03%02d" % (11+2*pair+int(side>0))
	stage.entrance(self,Vector3(side*1.375,0,z),yaw).get_parent().scale = Vector3(1.16,1.03,1)
	var badge: Node3D = stage.mount(self,Vector3(side*1.265,1.92,z),yaw)
	stage.box(badge,Vector3.ZERO,Vector3(.413,.168,.022),stage.JADE,.009)
	stage.frame(badge,Vector3(0,0,.013),.406,.159,.008,.006,stage.GOLD)
	var plaque: Label3D = stage.face_text(self,Vector3(side*1.247,1.92,z),number,0.0044,Color("#ffe6b6"),yaw)
	plaque.outline_size = 0
	var diamond := _box(Vector3(side*1.25,1.44,z),Vector3(0.02,0.32,0.32),Color("#bb2012"))
	diamond.rotation.x = PI/4
	var fu: Label3D = stage.face_text(self,Vector3(side*1.225,1.44,z),"福",0.008,Color("#ffcd73"),yaw)
	fu.outline_size = 0
	var couplets := []
	for a in [-1,1]:
		_box(Vector3(side*1.32,1.32,z+0.69*a), Vector3(0.055,1.31,0.16),Color("#b7180e"))
		var strip: Label3D = stage.face_text(self,Vector3(side*1.28,1.32,z+0.69*a),"",0.0042,Color("#ffd381"),yaw)
		couplets.append(strip)
	var doll: Node3D = stage.plush(self,Vector3(side*1.04,0,z+0.56),.56,yaw)
	var double := Views.Resident.spawn(self,Vector3(side*1.09,0,z-0.61),true,2.03,yaw)
	double.reach = 0.54
	double.hide()
	doors[id] = {"pair":pair,"side":side,"number":number,"plaque":plaque,"fu":fu,"doll":doll,"shadow":double,"strips":couplets}
	game._hit(id,Vector3(side*1.18,1.2,z+BASE),Vector3(0.21,2.4,1.74))


func enter() -> void:
	previous = game.player.transform
	previous_pitch = game.player.camera.rotation.x
	lamp = game.player.headlamp.visible
	game.player.headlamp.hide()
	game.phone_raised = false
	game.phone_camera_on = false
	game.sound.reset()
	active = true
	index = 0
	duration = 0
	escaped = 0
	mistakes = 0
	danger = 0
	game.player.camera.environment = hall_environment
	negative = false
	seen.clear()
	choices.clear()
	types.shuffle()
	for i in 3:
		choices.append([-1,1].pick_random())
	capacity = 11.0 if game.run.timed and not game.archive.standalone else 16.0
	left = capacity
	caught_up = 0
	watcher.position = Vector3(0,0,3.32)
	_refresh()
	show()
	game.player.position = Vector3(0,0.02,BASE)
	game.player.rotation.y = 0
	game.player.camera.rotation.x = -0.06
	game.player.velocity = Vector3.ZERO
	game.ui.clear_notifications()
	game.run.describe("录像背面。按 C 来回切换，比较左右两户，抹去发生变化的那一户。", &"spool", "C  切换正负片     E  抹去变化的一户")
	game.ui.disturb(0.7)


func leave(won: bool) -> void:
	active = false
	hide()
	game.player.camera.environment = null
	game.player.transform = previous
	game.player.camera.rotation.x = previous_pitch
	game.player.velocity = Vector3.ZERO
	game.player.headlamp.visible = lamp
	game.sound.reset()
	game.ui.disturb(0.7)
	if won and (duration < game.archive.best_time or game.archive.best_time == 0):
		game.archive.best_time = duration
		game.archive.save()
	if game.archive.standalone:
		game.ui.clear_notifications()
		game.set_panel(&"result")
	elif won:
		game.run.rescue()
		game.archive.capture(game.run)
	else:
		game.run.notify("录像中断。按 B 可以重新播放。", &"spool")


func _refresh() -> void:
	gate.visible = index < 3
	gate.position.z = -float(DIST[index])-1.85 if index < 3 else -23.0
	exit_sign.text = "回 家   ▲" if index == 3 else "▼   03"
	for item in doors.values():
		var n: int = item.pair
		var changed: bool = n == index and negative and choices[n] == item.side
		var effect: int = types[n] if changed else -1
		item.plaque.text = ("已抹除" if choices[n] == item.side else "平安") if n < index else ("0317" if effect == 0 else item.number)
		item.plaque.modulate = Color("#93ffd0") if n < index else Color("#ffe6b6")
		item.fu.rotation.z = PI if effect == 1 else 0.0
		item.doll.visible = effect != 2
		item.shadow.visible = effect == 3
		item.strips[0].text = "一\n年\n四\n季\n行\n好\n运"
		item.strips[1].text = "不\n要\n让\n它\n看\n见\n你" if effect == 4 else "八\n方\n财\n宝\n进\n家\n门"


func flip() -> void:
	if index == 3:
		return
	negative = not negative
	_refresh()
	game.sound.play(&"relay",-14.0,1.4 if negative else 0.81)
	game.ui.disturb(0.14)


func prompt(id: StringName) -> String:
	if id == &"lift":
		return "冲进电梯" if index == 3 else ""
	if not doors.has(id) or doors[id].pair != index:
		return ""
	if not seen.has(index):
		return "切换到负片"
	return "抹去这户的录像"


func choose(id: StringName) -> void:
	if prompt(id).is_empty():
		return
	if id == &"lift":
		leave(true)
		return
	if not seen.has(index):
		flip()
		return
	if choices[index] != doors[id].side:
		left -= 5.0
		mistakes += 1
		game.ui.disturb(0.6)
		game.run.describe("这户没有变。再错一次，它就会追上来。", &"surge","还剩一次机会。")
		if mistakes >= 2 or left <= 0:
			game.tape_lost("抹掉了无辜住户的录像。贴近门口按 C，比较正负片里同一户的变化。")
		return
	game.run.notify(ECHOES[index],&"resolve")
	index += 1
	negative = false
	left = minf(capacity-mistakes*5.0,left+3.0)
	if index == 3:
		Models.clip(watcher,"walk")
		game.sound.play(&"spool")
		game.ui.disturb(0.4)
		game._look_at(Vector3(0,1.45,BASE+EXIT))
	_refresh()


func update(delta: float) -> void:
	duration += delta
	var local: Vector3 = to_local(game.player.global_position)
	if index < 3:
		if negative:
			left -= delta
			if absf(local.z+DIST[index]) < 2.5:
				seen[index] = true
		danger = 1.0-clampf(left/capacity,0.0,1.0)
		var destination := minf(3.38,local.z+0.60+left*0.43)
		if negative or mistakes > caught_up:
			watcher.position.z = move_toward(watcher.position.z,destination,delta*5.8)
			if absf(watcher.position.z-destination)<0.04:
				caught_up = mistakes
		Models.clip(watcher,"walk" if negative or mistakes>caught_up else "idle")
		if left <= 0:
			game.tape_lost("负片曝光过久。只在门前短暂切换，回到正片就能让它停下。")
			return
	else:
		escaped += delta
		watcher.position.z = -9.3 - maxf(0,escaped-1.4)*2.35
		danger = clampf(1.0-(watcher.position.z-local.z)/7.0,0.0,1.0)
		if watcher.position.z-local.z <= 0.49:
			game.tape_lost("它和你挤进了同一帧。抹掉第三户后，按住 Shift 冲向电梯，按 E 离开。")
			return
	watcher.position.x = local.x*0.53
	if negative or index == 3 or mistakes>caught_up:
		game.sound.shadow_step(delta,watcher.global_position)
	for i in lights.size():
		var strength := 1.0 if game.settings.reduced else 0.94+0.06*sin(14.0*duration+i*4.0)
		lights[i].light_energy = (1.12 if i == index or index == 3 else 0.32)*strength
		lights[i].light_color = Color("#ff3422") if index == 3 or i < index else Color("#6bffe3")


func objective() -> String:
	if index == 3:
		return "往前跑！  Shift 冲刺    /    电梯前按 E"
	var line := "第 %d 组   /   C 切换正负片    E 抹去变化的一户" % (index+1)
	if game.settings.hints:
		line += "    ·    留意" + CLUES[types[index]]
	return line


func _passage() -> void:
	# Pipes, drain covers, conduit clamps and the shared building's noticeboard.
	for side in [-1,1]:
		for i in 3:
			var x: float = side*(1.304-.078*i)
			stage.rod(self,Vector3(x,2.537,3.6),Vector3(x,2.537,-19.77),.041 if i==0 else .023,"673729" if i==1 else "steel")
		for j in 12:
			var z := 3.25-j*1.984
			stage.box(self,Vector3(side*1.26,2.481,z),Vector3(.349,.023,.047),stage.DARK)
			stage.rod(self,Vector3(side*1.124,2.48,z),Vector3(side*1.124,2.76,z),.009,"steel")
			stage.box(self,Vector3(side*1.037,.004,z),Vector3(.018,.005,1.977),stage.GOLD)
		for j in 4:
			var z := -.97-5.36*j
			var wall: Node3D = stage.mount(self,Vector3(side*1.392,1.418,z),-side*PI/2)
			if j>0:
				stage.box(wall,Vector3.ZERO,Vector3(.81,.834,.079),stage.DARK,.018)
				stage.box(wall,Vector3(0,0,.04),Vector3(.753,.768,.008),"795f46")
				for a in 3:
					var page: Node3D = stage.mount(wall,Vector3(-.207+a*.198,.091*sin(a*4.8),.052+.007*a))
					page.rotation.z = sin(j*.42+a*2.3)*.16
					stage.box(page,Vector3.ZERO,Vector3(.265,.38,.008),"paper")
					stage.stamp(page,Vector3(0,.128,.005),["寻 人","停 电","通 知"][a],.00165,"7f2b1d")
					if a == 0:
						stage.print_photo(page,Vector3(0,-.029,.006),.181,0 if side==-1 else 1)
					else:
						for k in 10:
							stage.box(page,Vector3(0,.056-.018*k,.006),Vector3(.192 if k%3 else .152,.003,.001),"4b4a41")
					stage.ball(page,Vector3(0,.166,.015),Vector3.ONE*.017,"982719")
			var pipe_x: float = 1.32*side
			stage.rod(self,Vector3(pipe_x,0,z-.874),Vector3(pipe_x,2.538,z-.874),.043,stage.JADE)
			for y in [.17,1.21,2.264]:
				stage.tube(self,Vector3(pipe_x,y,z-.874),.056,.065,"steel")
			for k in 12:
				var a := k/12.
				var b := (k+1)/12.
				var sag := .23+.04*j
				stage.rod(self,Vector3(side*1.36,2.49-sag*sin(PI*a),z-a*4.75),Vector3(side*1.36,2.49-sag*sin(PI*b),z-b*4.75),.012,stage.BLACK)
	for row in 32:
		for col in 4:
			stage.box(self,Vector3(-1.083+col*.722,-.034,3.238-row*.727),Vector3(.72,.071,.725),"tile",.004)
	for j in 4:
		var signboard: Node3D = stage.mount(self,Vector3(0,2.374,-.2-j*5.33))
		stage.box(signboard,Vector3.ZERO,Vector3(.655,.196,.055),stage.JADE,.012)
		stage.frame(signboard,Vector3(0,0,.036),.606,.158,.007,.009,"+67dfac")
		stage.face_text(signboard,Vector3(0,0,.044),"↑   安 全 出 口",.003,Color("95ffd9")).outline_size = 0
		for x in [-.24,.24]:
			stage.rod(signboard,Vector3(x,.1,0),Vector3(x,.4,0),.005,"steel")
	var light: OmniLight3D = stage.lamp(Vector3(0,1.91,2.445),Color("d93a24"),.81,3.2)
	light.reparent(self,false)
	for i in 3:
		var z := -5.593-i*5.3
		for j in 4:
			stage.box(self,Vector3(-.69+j*.42,.008,z+.47*sin(j*3.44)),Vector3(.236,.005,.308),"paper").rotation.y = j*3.43+i*1.71


