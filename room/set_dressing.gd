extends "res://room/workshop.gd"
const Models = preload("res://room/models.gd")

var television_case: MeshInstance3D
var tv: MeshInstance3D
var tv_time: Label3D
var tv_status: Label3D
var second_phone: Node3D
var tape: Node3D
var tape_label: Label3D
var signal_light: Label3D
var recorder: Node3D
var recorder_shelf: MeshInstance3D
var spot: SpotLight3D

func setup(room: Node3D) -> void:
	room.tv.hide()
	_television()
	spot = SpotLight3D.new()
	spot.position = Vector3(1.32,1.28,-1.392)
	spot.light_color = Color("#83b4ee")
	spot.spot_range = 3.5
	spot.spot_angle = 58.
	add_child(spot)
	spot.rotation.y = PI+.36

func brush() -> Font:
	var style := SystemFont.new()
	style.font_names = PackedStringArray(["KaiTi","STKaiti","SimSun"])
	return style

func stamp(p: Node3D,at: Vector3,words: String,scale_px: float,tone: String) -> Label3D:
	var result := face_text(p,at,words,scale_px,Color(tone))
	result.outline_size = 0
	result.shaded = true
	return result


func _book(p: Node3D,at: Vector3,i: int) -> void:
	var book := mount(p,at,.12*sin(i*2.55))
	box(book,Vector3.ZERO,Vector3(.211,.026,.144),"dbc59d")
	var color: String = [JADE,"952f19",DARK,"4d5841"][i%4]
	for y in [-.014,.014]:
		box(book,Vector3(0,y,0),Vector3(.22,.004,.155),color)
	box(book,Vector3(0,0,.075),Vector3(.221,.031,.011),color,.004)
	for x in [-.08,-.073,.081]:
		box(book,Vector3(x,0,.081),Vector3(.003,.026,.002),GOLD)

func mobile(p: Node3D,at: Vector3,yaw: float) -> Node3D:
	var body := mount(p,at,yaw)
	box(body,Vector3.ZERO,Vector3(.075,.03,.156),"steel",.014)
	box(body,Vector3(0,.012,0),Vector3(.071,.015,.147),BLACK,.007)
	box(body,Vector3(0,.02,-.027),Vector3(.058,.003,.059),"+478679")
	for i in 12:
		box(body,Vector3((i%3-1)*.02,.022,.015+floori(i/3.)*.014),Vector3(.017,.004,.01),"a0a794",.002)
	return body

func _television() -> void:
	var unit := mount(self,Vector3(1.38,0,-1.629))
	box(unit,Vector3(0,.793,0),Vector3(1.235,.066,.474),OAK,.013)
	box(unit,Vector3(0,.744,0),Vector3(1.176,.031,.417),GOLD,.005)
	box(unit,Vector3(0,.412,-.137),Vector3(1.124,.672,.093),DARK)
	for s in [-1,1]:
		box(unit,Vector3(s*.553,.386,0),Vector3(.066,.754,.418),OAK,.01)
		box(unit,Vector3(s*.259,.293,.178),Vector3(.508,.349,.053),DARK,.01)
		frame(unit,Vector3(s*.259,.293,.207),.467,.306,.017,.016,OAK)
		for i in 14:
			box(unit,Vector3(s*.259+(i-6.5)*.029,.293,.212),Vector3(.009,.259,.016),OAK,.003)
		ball(unit,Vector3(s*.066,.306,.23),Vector3(.04,.04,.038),GOLD)
	for h in [.083,.49]:
		box(unit,Vector3(0,h,0),Vector3(1.125,.048,.411),OAK,.008)
	for s in [-1,1]:
		for i in 4:
			box(unit,Vector3(s*(.346+.046*i),.618,.052),Vector3(.04,.201,.227),[JADE,DARK,"824831","a98b63"][i],.005)
			box(unit,Vector3(s*(.346+.046*i),.649,.168),Vector3(.029,.09,.004),"paper")
	var tvcase := mount(unit,Vector3(0,1.152,0))
	television_case = box(tvcase,Vector3(0,0,-.083),Vector3(.902,.559,.361),BLACK,.069)
	box(tvcase,Vector3(0,0,.045),Vector3(1.059,.557,.119),"524d45",.039)
	frame(tvcase,Vector3(0,0,.094),.889,.498,.025,.039,BLACK)
	box(tvcase,Vector3(0,0,.087),Vector3(.858,.466,.042),"10171c",.018)
	for s in [-1,1]:
		for i in 33:
			box(tvcase,Vector3(.477*s,-.179+.012*i,.106),Vector3(.052,.005,.005),BLACK)
		box(tvcase,Vector3(.322*s,-.298,0),Vector3(.132,.056,.232),BLACK,.009)
	for i in 6:
		box(tvcase,Vector3(.158+.037*i,-.258,.107),Vector3(.027,.014,.014),"steel",.005)
	ball(tvcase,Vector3(.407,-.254,.108),Vector3.ONE*.009,"+ff2914")
	stamp(tvcase,Vector3(0,-.257,.107),"江 声    J S - 2 9",.00048,"e2d8bf")
	tv = quad(tvcase,Vector3(0,0,.114),Vector2(.843,.45))
	tv_time = face_text(tvcase,Vector3(0,-.152,.118),"",.00218,Color("ffe3b9"))
	tv_status = face_text(tvcase,Vector3(-.308,.174,.118),"● 跨年直播",.0011,Color("fb8370"))
	for i in 3:
		_book(unit,Vector3(-.41,.844+.032*i,.16),i)
	second_phone = mobile(unit,Vector3(.402,.842,.175),-.25)
	recorder = mount(unit,Vector3(0,.616,.169))
	recorder_shelf = box(unit,Vector3(0,.531,.179),Vector3(.627,.033,.343),DARK,.006)
	box(recorder,Vector3.ZERO,Vector3(.589,.137,.279),BLACK,.016)
	box(recorder,Vector3(0,0,.135),Vector3(.575,.129,.02),"494949",.008)
	box(recorder,Vector3(0,.01,.146),Vector3(.27,.057,.007),"0a0b08")
	box(recorder,Vector3(-.225,.023,.15),Vector3(.071,.044,.013),"863122",.005)
	for i in 5:
		box(recorder,Vector3(.173+.022*i,-.027,.15),Vector3(.015,.017,.012),"steel",.003)
	face_text(recorder,Vector3(.202,.024,.151),"SP   00:07",.00067,Color("84d8bc"))
	signal_light = face_text(recorder,Vector3(-.225,.022,.161),"⏏",.00095,Color("ffce6a"))
	tape = mount(self,Vector3(1.38,.625,-1.265))
	box(tape,Vector3.ZERO,Vector3(.219,.031,.119),BLACK,.004)
	for s in [-1,1]:
		tube(tape,Vector3(s*.068,.016,0),.024,.002,"d1b985")
		tube(tape,Vector3(s*.068,.017,0),.009,.003,BLACK)
	box(tape,Vector3(0,.016,0),Vector3(.075,.002,.083),"paper")
	tape_label = stamp(tape,Vector3(0,.018,0),"0317",.00087,"59120d")
	tape_label.rotation.x = -PI/2


func draw(_delta: float, run: RefCounted, _game: Node) -> void:
	spot.light_energy = 1.34 if tv.visible else 0.0
	var show_recorder: bool = run.has(&"double")
	recorder.visible = show_recorder
	recorder_shelf.visible = show_recorder
	signal_light.visible = show_recorder and not run.blackout
	second_phone.visible = run.duplicate_available()
	tape.visible = run.has(&"tape_ejected") and not run.has(&"tape_secured")
	tape_label.visible = tape.visible

func quad(parent: Node3D, at: Vector3, size: Vector2, yaw := 0.0) -> MeshInstance3D:
	var face := MeshInstance3D.new()
	var surface := QuadMesh.new()
	surface.size = size
	face.mesh = surface
	face.position = at
	face.rotation.y = yaw
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(face)
	return face


func face_text(parent: Node3D, at: Vector3, words: String, pixels: float, ink: Color, yaw := 0.0) -> Label3D:
	var stamp := Label3D.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC"])
	stamp.font = font
	stamp.font_size = 28
	stamp.pixel_size = pixels
	stamp.modulate = ink
	stamp.outline_size = 6
	stamp.outline_modulate = Color("#161519")
	stamp.text = words
	stamp.position = at
	stamp.rotation.y = yaw
	parent.add_child(stamp)
	return stamp


func lamp(at: Vector3, hue: Color, power: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = hue
	light.light_energy = power
	light.omni_range = reach
	add_child(light)
	return light

func weather(wall: Node3D, _hall := false) -> void:
	for child in wall.find_children("*","MeshInstance3D",true,false):
		child.material_override = finish("hall")


func plush(p: Node3D,at: Vector3,h: float,yaw: float) -> Node3D:
	var root := mount(p,at,yaw)
	root.scale = Vector3.ONE*h
	var fur := "ac7040"
	ball(root,Vector3(0,.326,0),Vector3(.508,.563,.465),fur)
	ball(root,Vector3(0,.677,0),Vector3(.681,.556,.536),fur)
	for s in [-1,1]:
		ball(root,Vector3(.248*s,.867,-.019),Vector3(.251,.256,.143),fur)
		ball(root,Vector3(.248*s,.867,.019),Vector3(.19,.183,.116),"623e29")
		ball(root,Vector3(.104*s,.697,.246),Vector3.ONE*.058,BLACK)
		ball(root,Vector3(.109*s,.709,.272),Vector3.ONE*.013,"f3ebd7")
		ball(root,Vector3(.219*s,.175,.124),Vector3(.237,.289,.439),fur).rotation.y = s*.323
		ball(root,Vector3(.265*s,.171,.307),Vector3(.163,.185,.108),"dcb685")
		ball(root,Vector3(.266*s,.33,.033),Vector3(.179,.381,.235),fur).rotation.z = s*.431
	ball(root,Vector3(0,.593,.244),Vector3(.283,.19,.17),"dcb685")
	ball(root,Vector3(0,.633,.316),Vector3(.114,.082,.064),BLACK)
	rod(root,Vector3(0,.623,.331),Vector3(0,.569,.331),.005,BLACK)
	tube(root,Vector3(0,.476,0),.217,.088,"972019")
	box(root,Vector3(.126,.341,.191),Vector3(.107,.301,.031),"972019",.015).rotation.z = .24
	return root


