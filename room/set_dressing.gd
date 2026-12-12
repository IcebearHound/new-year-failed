extends "res://room/workshop.gd"
const Models = preload("res://room/models.gd")

var floor_shade: MeshInstance3D
var ceiling_shade: MeshInstance3D
var door: Node3D
var door_leaf: Node3D
var door_rest := 0.0
var bolt: Node3D
var latch: Node3D
var enclosure: Node3D
var switches: Array[Node3D] = []
var emergency: OmniLight3D
var needle: Node3D
var gauge: Label3D
var clock: Label3D
var television_case: MeshInstance3D
var tv: MeshInstance3D
var tv_time: Label3D
var tv_status: Label3D
var evidence_light: Label3D
var mirror: MeshInstance3D
var curtains: Array[Node3D] = []
var second_phone: Node3D
var tape: Node3D
var tape_label: Label3D
var room_note: Label3D
var power_face: Label3D
var signal_light: Label3D
var phone: Node3D
var wardrobe: Node3D
var recorder: Node3D
var recorder_shelf: MeshInstance3D
var window_light: OmniLight3D
var desk_lamp: OmniLight3D
var spot: SpotLight3D
var lamps: Array[ShaderMaterial] = []
var festival: OmniLight3D
var month: Label3D
var calendar: Label3D


func setup(room: Node3D) -> void:
	name = "SceneModels"
	for space in ["Architecture", "Props"]:
		for item in room.get_node(space).find_children("*", "GeometryInstance3D", true, false):
			item.hide()
	_build_architecture()
	_furnish(room)
	_build_controls()
	_festival()
	_keepsakes()

func _build_architecture() -> void:
	box(self,Vector3(0,2.73,0),Vector3(4.7,.08,4),IVORY)
	box(self,Vector3(0,-.05,0),Vector3(4.6,.08,4),DARK)
	for j in 24:
		var seam := -.85 + posmod(j*7,11)*.17
		for end in [-2.25,2.25]:
			box(self,Vector3((seam+end)*.5,-.022,-1.84+.16*j),Vector3(absf(end-seam)-.001,.044,.1597),"floor",.0019)
	_wall(Vector3(0,0,1.95),4.56,PI)
	_wall(Vector3(-2.29,0,0),3.9,PI/2)
	_wall(Vector3(-1.68,0,-1.95),1.19,0)
	_wall(Vector3(1.04,0,-1.95),2.46,0)
	box(self,Vector3(-.64,2.403,-1.95),Vector3(.902,.604,.10),IVORY)
	_wall(Vector3(2.29,0,-1.32),1.24,-PI/2)
	_wall(Vector3(2.29,0,1.48),.92,-PI/2)
	box(self,Vector3(2.29,.45,.16),Vector3(.1,.90,1.72),JADE)
	box(self,Vector3(2.29,2.47,.16),Vector3(.1,.48,1.72),IVORY)
	for y in [2.618,2.662]:
		box(self,Vector3(-.64,y,-1.878),Vector3(.902,.048,.049),DARK,.008)
	door_leaf = entrance(self,Vector3(-.64,0,-1.861),0.)
	door = door_leaf.get_child(0)
	var paper := mount(door,Vector3(0,1.294,.061))
	paper.rotation.z = PI/4
	box(paper,Vector3.ZERO,Vector3(.258,.258,.006),"ae160f")
	frame(paper,Vector3(0,0,.004),.244,.244,.004,.003,GOLD)
	var fu := stamp(door,Vector3(0,1.294,.07),"福",.006,"ffd37b")
	fu.font = brush()
	for s in [-1,1]:
		var strip := mount(self,Vector3(-.64+.542*s,1.66,-1.845))
		box(strip,Vector3.ZERO,Vector3(.091,.96,.006),"a41912")
		frame(strip,Vector3(0,0,.004),.08,.94,.003,.002,GOLD)
		stamp(strip,Vector3(0,0,.007),"岁\n岁\n平\n安\n人\n常\n在" if s<0 else "年\n年\n如\n意\n月\n长\n圆",.00235,"ffca70").font = brush()
	box(self,Vector3(-.64,2.354,-1.89),Vector3(.74,.166,.01),"a31910")
	stamp(self,Vector3(-.64,2.354,-1.873),"万 家 灯 火",.00327,"ffce79").font = brush()
	frame(self,Vector3(.21,1.45,-1.862),.49,.975,.063,.075,DARK)
	frame(self,Vector3(.21,1.45,-1.821),.395,.872,.011,.012,GOLD)
	mirror = quad(self,Vector3(.21,1.45,-1.823),Vector2(.376,.858))
	mirror.layers = 4
	_window()
	box(self,Vector3(.03,.005,-.11),Vector3(1.93,.009,1.63),"rug")
	for s in [-1,1]:
		box(self,Vector3(.03+.925*s,.01,-.11),Vector3(.015,.001,1.59),"bd925b")
		box(self,Vector3(.03,.01,-.11+.77*s),Vector3(1.86,.001,.015),"bd925b")

func _wall(at: Vector3,w: float,yaw: float) -> void:
	var panel := mount(self,at,yaw)
	box(panel,Vector3(0,1.35,0),Vector3(w,2.7,.1),IVORY)
	box(panel,Vector3(0,.453,.055),Vector3(w,.906,.018),JADE)
	for y in [.062,.88,.914,2.618,2.662]:
		box(panel,Vector3(0,y,.072),Vector3(w,.12 if y<.1 else .048,.049),DARK if y!=.914 else OAK,.008)
	box(panel,Vector3(0,.902,.099),Vector3(w,.006,.006),GOLD)
	for j in floori(w/.49):
		box(panel,Vector3(-w/2+.49*j+.24,.477,.067),Vector3(.018,.73,.012),DARK,.004)

func _window() -> void:
	var win := mount(self,Vector3(2.2,1.565,.16),-PI/2)
	frame(win,Vector3.ZERO,1.84,1.44,.083,.118,DARK)
	frame(win,Vector3(0,0,.043),1.70,1.294,.026,.047,OAK)
	box(win,Vector3(.02,0,.055),Vector3(.038,1.265,.064),DARK,.007)
	box(win,Vector3(0,.435,.048),Vector3(1.67,.032,.04),OAK,.005)
	box(win,Vector3(0,-.633,.065),Vector3(2.0,.073,.331),OAK,.013)
	var glass := quad(win,Vector3(0,0,.003),Vector2(1.7,1.32))
	var frost := ShaderMaterial.new()
	frost.shader = preload("res://art/frost.gdshader")
	frost.set_shader_parameter("atlas",preload("res://art/surfaces.png"))
	glass.material_override = frost
	rod(win,Vector3(-1.1,.802,.181),Vector3(1.1,.802,.181),.016,GOLD)
	for s in [-1,1]:
		ball(win,Vector3(1.11*s,.802,.181),Vector3(.066,.066,.066),GOLD)
		var root := mount(self,Vector3(1.988,2.36,.16+.44*s))
		curtains.append(root)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 29:
			for i in 101:
				var u := i/100.
				var v := j/28.
				var t := u*TAU*7.0 + .36*sin(5*v+u*6)
				st.set_uv(Vector2(u,v*1.82))
				st.add_vertex(Vector3(.043*sin(t)+.012*sin(2*t)-.04*v*v,-1.58*v+.019*v*v*sin(t),(.89+.04*v)*(u-.5)))
				if i<100 and j<28:
					for k in [0,101,1,1,101,102]:
						st.add_index(j*101+i+k)
		st.generate_normals()
		part(root,Vector3.ZERO,st.commit(),BROCADE)
		for j in 8:
			tube(root,Vector3(0,.007,(j/7.-.5)*.87),.023,.013,GOLD).rotation.x = PI/2
	for i in 17:
		box(win,Vector3(.062*i-.496,-1.082,.061),Vector3(.058,.56,.116),"b6b4a0",.021)
	for y in [-.854,-1.307]:
		rod(win,Vector3(-.68,y,.064),Vector3(.68,y,.064),.023,"steel")
	var pot := mount(win,Vector3(.68,-.594,.131))
	tube(pot,Vector3(0,.071,0),.063,.14,"90462c",.087)
	tube(pot,Vector3(0,.14,0),.091,.022,"bd7750")
	tube(pot,Vector3(0,.151,0),.078,.004,"302623")
	for i in 19:
		var sprig := mount(pot,Vector3(0,.144,0),i*2.4)
		sprig.rotation.x = .18+i*.065
		ball(sprig,Vector3(0,.122,0),Vector3(.041,.241,.019),"557647" if i%2 else "324c39")
	window_light = lamp(Vector3(1.72,1.78,.21),Color("#70ccf5"),1.,4.8)

func brush() -> Font:
	var style := SystemFont.new()
	style.font_names = PackedStringArray(["KaiTi","STKaiti","SimSun"])
	return style

func stamp(p: Node3D,at: Vector3,words: String,scale_px: float,tone: String) -> Label3D:
	var result := face_text(p,at,words,scale_px,Color(tone))
	result.outline_size = 0
	result.shaded = true
	return result

func _furnish(_room: Node3D) -> void:
	wardrobe = mount(self,Vector3(-1.73,0,1.59),PI)
	box(wardrobe,Vector3(0,1,0),Vector3(.922,1.96,.487),DARK,.019)
	for h in [.098,1.991]:
		box(wardrobe,Vector3(0,h,0),Vector3(.98,.085,.575),OAK,.015)
	for s in [-1,1]:
		box(wardrobe,Vector3(.224*s,1.04,.251),Vector3(.441,1.788,.04),OAK,.009)
		frame(wardrobe,Vector3(.224*s,1.04,.277),.38,1.71,.022,.021,DARK)
		rod(wardrobe,Vector3(.05*s,.954,.289),Vector3(.05*s,1.129,.289),.01,GOLD)
		ball(wardrobe,Vector3(.05*s,1.04,.292),Vector3(.04,.065,.027),GOLD)
	var solid := StaticBody3D.new()
	solid.name = "WardrobeCollision"
	wardrobe.add_child(solid)
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(.94,2.02,.53)
	hit.position.y = 1.01
	solid.add_child(hit)
	var bed := mount(self,Vector3(.55,0,1.401))
	box(bed,Vector3(0,.238,0),Vector3(2.15,.21,.93),DARK,.029)
	box(bed,Vector3(-1.081,.411,0),Vector3(.067,.81,.94),OAK,.032)
	box(bed,Vector3(0,.39,0),Vector3(2.09,.166,.9),"dad2bc",.067)
	for s in [-1,1]:
		for z in [-.39,.39]:
			tube(bed,Vector3(.99*s,.096,z),.032,.192,DARK,.05)
	box(bed,Vector3(-.804,.491,0),Vector3(.394,.178,.719),"b5baa8",.088).rotation.y = -.074
	var quilt := SurfaceTool.new()
	quilt.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 53:
		for i in 61:
			var x := i/60.
			var z := j/52.
			var drop := maxf(0.,.32-z*1.24)
			var fold := .015*sin(x*34+sin(z*12))+.009*sin(z*21+x*11)+.007*cos(x*64+z*18)
			quilt.set_uv(Vector2(x,z))
			quilt.add_vertex(Vector3(-.532+1.603*x+.033*sin(8*z),.531-drop-.033*exp(-absf(z-.26)*32)+fold,-.493+maxf(0.,1.24*z-.3)+fold))
			if i<60 and j<52:
				for k in [0,1,61,1,62,61]:
					quilt.add_index(j*61+i+k)
	quilt.generate_normals()
	part(bed,Vector3.ZERO,quilt.commit(),BROCADE)
	box(bed,Vector3(-.474,.562,0),Vector3(.192,.082,.933),"9d6648",.041).rotation.y = .045
	plush(self,Vector3(-.32,.539,1.578),.309,PI)
	_memories()
	_desk()
	_television()
	tube(self,Vector3(0,2.656,.06),.18,.067,DARK)
	ceiling_shade = tube(self,Vector3(0,2.571,.06),.226,.119,"+ffcb8a",.15)
	tube(self,Vector3(0,2.507,.06),.233,.018,GOLD)
	spot = SpotLight3D.new()
	spot.position = Vector3(1.32,1.28,-1.392)
	spot.light_color = Color("#83b4ee")
	spot.spot_range = 3.5
	spot.spot_angle = 58.
	add_child(spot)
	spot.rotation.y = PI+.36

func _memories() -> void:
	var back := mount(self,Vector3(.294,1.53,1.864),PI)
	for i in 3:
		var pic := mount(back,Vector3((i-1)*.565,.11*cos(i*3.),0))
		pic.rotation.z = -.042+.03*i
		box(pic,Vector3.ZERO,Vector3(.51,.51,.04),"paper",.01)
		frame(pic,Vector3(0,0,.025),.54,.54,.033,.037,DARK)
		frame(pic,Vector3(0,0,.024),.424,.424,.008,.009,GOLD)
		print_photo(pic,Vector3(0,0,.022),.413,[3,2,0][i])
		for a in [-1,1]:
			rod(pic,Vector3(0,.381,0),Vector3(a*.19,.27,0),.003,DARK)
	stamp(back,Vector3(0,-.31,.059),"嘉陵路  ·  十月十七日",.00108,"683223")

func _desk() -> void:
	var desk := mount(self,Vector3(-1.917,0,0),PI/2)
	box(desk,Vector3(0,.745,0),Vector3(1.376,.071,.61),OAK,.015)
	for s in [-1,1]:
		for t in [-1,1]:
			box(desk,Vector3(.612*s,.355,.26*t),Vector3(.064,.71,.062),DARK,.009)
		box(desk,Vector3(.30*s,.622,0),Vector3(.55,.15,.528),DARK,.008)
		box(desk,Vector3(.30*s,.622,.272),Vector3(.53,.139,.027),OAK,.011)
		ball(desk,Vector3(.30*s,.622,.302),Vector3(.046,.046,.051),GOLD)
	box(desk,Vector3(0,1.421,-.29),Vector3(1.262,.854,.038),"78533a")
	frame(desk,Vector3(0,1.421,-.261),1.298,.89,.042,.038,DARK)
	for i in 5:
		var note := mount(desk,Vector3(-.463+.224*i,1.42+.168*cos(4.*i),-.248+.003*i))
		note.rotation.z = sin(i*1.42+2)*.127
		box(note,Vector3.ZERO,Vector3(.245,.305,.005),"paper")
		if i in [0,1,4]:
			print_photo(note,Vector3(0,.017,.004),.218,3 if i==0 else (2 if i==1 else 0))
		else:
			for j in 9:
				box(note,Vector3(-.018,.044-j*.018,.003),Vector3(.164-.02*(j%3),.002,.001),"5c4a41")
		ball(note,Vector3(0,.133,.014),Vector3.ONE*.018,"ab2818")
	room_note = stamp(desk,Vector3(-.028,1.478,-.205),"物业值班\n12 月 31 日",.00112,"441f1a")
	for i in 7:
		_book(desk,Vector3(-.468,.796+.032*i,-.129),i)
	var note := mount(desk,Vector3(-.27,.783,.17),-.22)
	box(note,Vector3.ZERO,Vector3(.14,.003,.181),"paper")
	stamp(note,Vector3(0,.002,0),"检修记录\n负载 → 市电\n最后合照明",.00059,"371c16").rotation.x = -PI/2
	var cup := mount(desk,Vector3(.34,.781,.189))
	tube(cup,Vector3(0,.056,0),.047,.11,"fff4d6",.054)
	tube(cup,Vector3(0,.111,0),.055,.006,"18343c")
	tube(cup,Vector3(0,.114,0),.052,.002,"5b2713")
	stamp(cup,Vector3(0,.055,.053),"囍",.00132,"b62517")
	for i in 11:
		rod(cup,Vector3(.043+.047*sin(i*PI/11),.059+.04*cos(i*PI/11),0),Vector3(.043+.047*sin((i+1)*PI/11),.059+.04*cos((i+1)*PI/11),0),.006,"fff4d6")
	box(desk,Vector3(.409,.857,-.105),Vector3(.315,.151,.163),JADE,.024)
	box(desk,Vector3(.409,.857,-.02),Vector3(.289,.124,.021),GOLD,.009)
	box(desk,Vector3(.409,.857,-.009),Vector3(.276,.112,.017),BLACK,.008)
	for j in 3:
		tube(desk,Vector3(.33+.054*j,.937,-.081),.016,.014,"steel")
	clock = face_text(desk,Vector3(.409,.863,.002),"23:50",.00268,Color("ff9f5a"))
	clock.outline_size = 0
	box(desk,Vector3(.214,.813,.015),Vector3(.098,.067,.124),BLACK,.011)
	box(desk,Vector3(.214,.839,.015),Vector3(.073,.022,.033),GOLD,.004)
	evidence_light = face_text(desk,Vector3(.214,.82,.08),"·",.00086,Color("a2fdcb"))
	phone = mobile(desk,Vector3(-.019,.796,.196),.133)
	var lampstand := mount(self,Vector3(-2.008,0,.96))
	tube(lampstand,Vector3(0,.036,0),.166,.066,DARK,.123)
	tube(lampstand,Vector3(0,.81,0),.016,1.55,GOLD)
	tube(lampstand,Vector3(0,1.63,0),.207,.294,"+e4944c",.104).name = "Shade"
	floor_shade = lampstand.get_node("Shade")
	for i in 32:
		var rib := mount(lampstand,Vector3.ZERO,i*TAU/32.)
		rod(rib,Vector3(.207,1.483,0),Vector3(.105,1.776,0),.0031,OAK)
	desk_lamp = lamp(Vector3(-1.884,1.425,.906),Color("#ffad62"),1.55,3.0)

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

func _build_controls() -> void:
	var fuse := mount(self,Vector3(-1.56,1.479,-1.816))
	box(fuse,Vector3.ZERO,Vector3(.409,.449,.149),JADE,.021)
	frame(fuse,Vector3(0,0,.071),.387,.412,.018,.042,GOLD)
	box(fuse,Vector3(0,0,.076),Vector3(.355,.366,.017),BLACK)
	enclosure = mount(fuse,Vector3(0,.21,.129))
	box(enclosure,Vector3(0,-.21,0),Vector3(.401,.417,.035),JADE,.012)
	box(enclosure,Vector3(0,-.2,.019),Vector3(.242,.122,.005),"paper")
	stamp(enclosure,Vector3(0,-.202,.024),"⚡  配 电 箱\n三楼   0317",.00147,"722520")
	for i in 6:
		box(enclosure,Vector3(0,-.05-.013*i,.018),Vector3(.238,.006,.009),DARK)
	for x in [-.157,.157]:
		for y in [-.374,-.035]:
			rod(enclosure,Vector3(x,y,.017),Vector3(x,y,.024),.008,"steel")
		rod(fuse,Vector3(x,.217,0),Vector3(x,1.21,0),.012,JADE)
	for i in 3:
		var base := mount(fuse,Vector3(-.112+i*.111,-.021,.096))
		box(base,Vector3.ZERO,Vector3(.094,.132,.023),"cabc99",.007)
		var lever := mount(base,Vector3(0,0,.026))
		box(lever,Vector3.ZERO,Vector3(.062,.084,.047),["9b2c19","264f48","906530"][i],.01)
		box(lever,Vector3(0,.026,.024),Vector3(.06,.01,.013),"steel",.003)
		switches.append(lever)
		face_text(base,Vector3(0,-.094,.024),["负载","市电","照明"][i],.00109,Color("e3d0ba"))
	emergency = lamp(Vector3(-1.56,1.57,-1.44),Color("ffb874"),0.,.71)
	emergency.omni_attenuation = 1.42
	var meter := mount(fuse,Vector3(-.077,.116,.087))
	box(meter,Vector3.ZERO,Vector3(.156,.091,.009),"+896c39",.004)
	for i in 11:
		var mark := mount(meter,Vector3(0,-.034,.007))
		mark.rotation.z = (i-5)*.181
		box(mark,Vector3(0,.062,0),Vector3(.003,.014 if i%5==0 else .008,.002),"ae130b" if i<3 else BLACK)
	needle = mount(meter,Vector3(0,-.034,.009))
	box(needle,Vector3(0,.031,0),Vector3(.004,.063,.002),"ba1a0f")
	ball(needle,Vector3.ZERO,Vector3.ONE*.012,BLACK)
	gauge = face_text(fuse,Vector3(.084,.088,.099),"",.0011,Color("ffab64"))
	power_face = face_text(fuse,Vector3(.084,.141,.099),"0317",.001,Color("b6e3bf"))
	box(self,Vector3(-.078,1.203,-1.868),Vector3(.099,.122,.046),"dfd2ac",.011)
	box(self,Vector3(-.078,1.203,-1.841),Vector3(.052,.087,.031),"bdb19b",.008).rotation.x = -.17
	box(door,Vector3(.364,1.217,.066),Vector3(.156,.081,.03),GOLD,.008)
	bolt = mount(door,Vector3(.34,1.217,.094))
	rod(bolt,Vector3(-.066,0,0),Vector3(.081,0,0),.019,"steel")
	rod(bolt,Vector3(0,0,0),Vector3(0,0,.046),.013,GOLD)
	ball(bolt,Vector3(0,0,.052),Vector3.ONE*.039,GOLD)
	latch = mount(self,Vector3(2.097,1.343,.18),-PI/2)
	box(self,Vector3(2.125,1.343,.18),Vector3(.052,.124,.076),GOLD,.012)
	rod(latch,Vector3.ZERO,Vector3(0,0,.054),.021,"steel")
	rod(latch,Vector3(0,0,.047),Vector3(.115,0,.047),.014,GOLD)
	ball(latch,Vector3(.109,0,.047),Vector3(.06,.041,.041),"98261a")


func draw(delta: float, run: RefCounted, game: Node) -> void:
	var power := 0.09 if run.blackout else 1.0
	if run.entity == run.Entity.CHASE:
		power = 1.5
	for i in lamps.size():
		var pulse := 1.0 if game.settings.reduced else 0.85+0.14*sin(2.1*run.live_seconds+i)
		var on: bool = i%3 == 0 or run.phase < 2 or run.has(&"rescued")
		lamps[i].set_shader_parameter("strength",power*pulse if on else 0.15)
	festival.light_energy = power*(0.44 if run.phase < 2 else 0.69)
	month.text = "一 月" if run.phase >= 2 else "十 二 月"
	calendar.text = "01" if run.phase >= 2 else "31"
	var door_pos := door_rest - 0.80 if run.entity == run.Entity.CHASE and run.has(&"door_opened") else door_rest
	if door_leaf != null:
		door_leaf.rotation.y = lerpf(door_leaf.rotation.y, door_pos, minf(delta * 7.0, 1.0))
	bolt.position.x = lerpf(bolt.position.x, .399 if run.locked else .342, minf(delta * 13.0, 1.0))
	latch.rotation.z = lerpf(latch.rotation.z, 0.64 if run.has(&"window_ok") else 0.0, minf(delta * 8.5, 1.0))
	enclosure.rotation.x = lerp_angle(enclosure.rotation.x,-1.83 if game.breaker_open else 0.0,minf(1,delta*10))
	ceiling_shade.material_override = finish("+ffcb8a" if run.light_on and not run.blackout else "9c997d")
	floor_shade.material_override = finish("+e4944c" if game.views.lamp_on and not run.blackout else "ad7c4c")
	for i in switches.size():
		switches[i].visible = game.breaker_open
		switches[i].rotation.x = (0.42 if run.breaker_step > i else -0.12)
	emergency.light_energy = .185 if game.breaker_open else (.074 if run.blackout else 0.)
	var deflection: float = -.9 if run.breaker_step == 0 and run.blackout else 0.
	if run.breaker_settle > 0:
		deflection = (-.38+.62*sin(run.breaker_settle*16.))*run.breaker_settle/1.6
	needle.rotation.z = lerpf(needle.rotation.z,deflection,minf(1.,delta*15.))
	gauge.visible = game.breaker_open
	power_face.visible = game.breaker_open
	gauge.text = "跳闸" if run.breaker_tripped else ("〜 %.1f" % run.breaker_settle if run.breaker_settle > 0 else (
		"稳定" if run.breaker_step > 0 else "过载"))
	clock.text = run.clock_text(false)
	evidence_light.text = "●" if run.has(&"clock_ok") else ("◉" if not run.phone_evidence.is_empty() else "·")
	room_note.text = "0317\n登记  23:59:53" if run.phase >= 2 else "物业值班\n12 月 31 日"
	var show_recorder: bool = run.has(&"double")
	recorder.visible = show_recorder
	recorder_shelf.visible = show_recorder
	signal_light.visible = show_recorder and not run.blackout
	second_phone.visible = run.duplicate_available()
	tape.visible = run.has(&"tape_ejected") and not run.has(&"tape_secured")
	tape_label.visible = tape.visible
	phone.visible = not game.phone_raised
	for i in curtains.size():
		var side := -1.0 if i == 0 else 1.0
		var shift := 0.865 if run.curtain_open else 0.44
		var scale_z: float = curtains[i].get_meta("width", curtains[i].scale.z)
		curtains[i].set_meta("width", scale_z)
		curtains[i].scale.z = lerpf(curtains[i].scale.z, scale_z * (0.25 if run.curtain_open else 1.0), minf(delta * 8.0, 1.0))
		curtains[i].position.z = lerpf(curtains[i].position.z, 0.16 + side * shift, minf(delta * 8.0, 1.0))
		var hit: Node3D = game.props[&"curtain" if i==0 else &"right_curtain"]
		hit.position.z = curtains[i].position.z
		hit.get_child(0).shape.size.z = .875*curtains[i].scale.z
	window_light.light_energy = 0.69 if run.curtain_open else 0.058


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

func _piece(at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	shape.material = mat
	obj.mesh = shape
	obj.position = at
	add_child(obj)
	return obj


func _festival() -> void:
	var wire := Color("#281611")
	var trim := Color("#a37534")
	for i in 13:
		var t := i/12.0
		var at := Vector3(1.936,2.62-0.10*sin(PI*t),-1.81+3.55*t)
		if i < 12:
			_piece(at+Vector3(0,-0.013*cos(PI*t),0.148),Vector3(0.009,0.009,0.302),wire).rotation.x = 0.088*cos(PI*t)
		var light := MeshInstance3D.new()
		var shell := SphereMesh.new()
		shell.radius = 0.058
		shell.height = 0.097
		shell.radial_segments = 18
		shell.rings = 9
		light.mesh = shell
		var silk := preload("res://art/lantern.tres").duplicate() as ShaderMaterial
		lamps.append(silk)
		light.material_override = silk
		light.position = at-Vector3.UP*0.066
		light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(light)
		_piece(at-Vector3.UP*0.015,Vector3(0.05,0.028,0.05),trim)
		_piece(at-Vector3.UP*0.113,Vector3(0.049,0.015,0.049),trim)
		_piece(at-Vector3.UP*0.155,Vector3(0.012,0.081,0.012),Color("#ac1f0e"))
	festival = lamp(Vector3(1.91,2.03,-0.82),Color("#ff4819"),0.48,2.42)
	_piece(Vector3(0.78,1.76,-1.879),Vector3(0.33,0.45,0.02),Color("#962012"))
	_piece(Vector3(0.78,1.722,-1.865),Vector3(0.305,0.34,0.015),Color("#d7bf94"))
	month = face_text(self,Vector3(0.78,1.94,-1.85),"十 二 月",0.0015,Color("#ffecaf"))
	month.outline_size = 0
	calendar = face_text(self,Vector3(0.78,1.74,-1.846),"31",0.0056,Color("#971707"))
	calendar.outline_size = 0
	face_text(self,Vector3(0.78,1.60,-1.84),"宜  团 圆",0.0012,Color("#852815")).outline_size = 0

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


func _keepsakes() -> void:
	var string := mount(self,Vector3(1.882,2.18,-1.824))
	rod(string,Vector3.ZERO,Vector3(0,-.26,0),.004,"aa2116")
	for i in 3:
		ball(string,Vector3(0,-.132-.026*i,0),Vector3.ONE*.027,GOLD if i==1 else "b61812")
	for i in 5:
		var square := mount(string,Vector3(0,-.324,.003*i))
		square.rotation.z = PI/4
		frame(square,Vector3.ZERO,.178-.026*i,.178-.026*i,.009,.012,"bf2216" if i%2==0 else GOLD)
	for s in [-1,1]:
		rod(string,Vector3(.079*s,-.364,0),Vector3(.068*s,-.502,0),.003,"a61a13")
		tube(string,Vector3(.068*s,-.527,0),.013,.071,"af210e",.005)
	tube(string,Vector3(0,-.487,0),.02,.044,GOLD)
	tube(string,Vector3(0,-.586,0),.022,.156,"bb1b13",.011)
	# Twin telescoping aerials and their swivel base on the set.
	var aerial := mount(self,Vector3(1.372,1.434,-1.742))
	tube(aerial,Vector3(0,.011,0),.064,.022,BLACK,.048)
	for s in [-1,1]:
		var point := Vector3(s*.306,.312 if s==1 else .389,0)
		rod(aerial,Vector3.ZERO,point*.51,.006,BLACK)
		rod(aerial,point*.49,point,.003,"steel")
		ball(aerial,point,Vector3.ONE*.014,BLACK)
	var body := mount(self,Vector3(-1.72,2.176,1.59),.045)
	box(body,Vector3.ZERO,Vector3(.715,.264,.424),"9d7846",.018)
	box(body,Vector3(0,.115,0),Vector3(.73,.042,.44),"c5925d",.01)
	for x in [-.216,.216]:
		box(body,Vector3(x,0,0),Vector3(.025,.271,.449),"49322b",.004)
	box(body,Vector3(0,0,-.215),Vector3(.204,.098,.004),"paper")
	stamp(body,Vector3(0,0,-.22),"旧 照 片",.00146,"522624").rotation.y = PI
