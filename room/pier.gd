extends "res://room/set_dressing.gd"
const Cast = preload("res://room/resident.gd")
const Story = preload("res://game/story.gd")
const Glass = preload("res://art/drizzle.gdshader")
const C := 40.
const WOOD = "varnished"
const METAL = "verdigris"
const STUCCO = "chalk"
const STONE = "concrete"
const PALE = "f7deb0"
const OX = "942f21"
const RED = "+ff2514"
const GREEN = "+65ecd8"
const WHITE = "+ffe7bc"
var game: Node
var terminal: Node3D
var vessel: Node3D
var river: Node3D
var barrier: StaticBody3D
var barrier_two: StaticBody3D
var hatch: StaticBody3D
var schedule := []
var strip_lights := []
var luggage := []
var tags := []
var sleepers := []
var switches_at := []
var horn_lights := []
var cabin_lights := []
var flash_lamp: OmniLight3D
var signal: MeshInstance3D
var gantry: Label3D
var river_level: MeshInstance3D
var reflection: Node3D
var sister: Node3D
var ticket_man: Node3D
var shadow: Node3D
var horn: Node3D
var ferryman: Node3D
var telephone: Node3D
var bulb: MeshInstance3D
var ferry: Node3D
var badge: Label3D
var house: Node3D
var rain: GPUParticles3D
var previous := -1
var dial_pointer: Node3D
var gate_post: Node3D
var rope: Node3D

func surface(id: String, slot: int, tint: String, freq: float) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://art/pier.gdshader")
	m.set_shader_parameter("atlas",preload("res://art/enamel.png"))
	m.set_shader_parameter("kind",slot)
	m.set_shader_parameter("scale_uv",freq)
	m.set_shader_parameter("tint",Color(tint))
	finishes[id] = m

func build(g: Node) -> void:
	game=g
	surface(WOOD,3,"ffcaaa",.83)
	surface(METAL,1,"aed6d4",.65)
	surface(STUCCO,0,"c6cdc7",.45)
	surface(STONE,2,"9eb4b0",.48)
	surface("paint",0,"427d79",.63)
	surface("rust",1,"ff7541",.72)
	surface("cabin",0,"d7bc95",.43)
	terminal=mount(self,Vector3.ZERO)
	river=mount(self,Vector3.ZERO)
	vessel=mount(self,Vector3(C,0,0))
	house=mount(vessel,Vector3.ZERO)
	_bank()
	_waiting_room()
	_office()
	_bridge()
	_cabin()
	_wheel()
	sister=Cast.spawn(terminal,Vector3(-2.93,0,-4.28),true,1.71,PI,Cast.YAO)
	reflection=Cast.spawn(terminal,Vector3(-10.1,0,-2.1),true,1.87,0,Cast.DOUBLE)
	ticket_man=Cast.spawn(vessel,Vector3(0,0,-6),true,2.05,0,Cast.INSPECTOR)
	shadow=Cast.spawn(terminal,Vector3(8.9,0,-13),true,2.15,0,Cast.INSPECTOR)
	ferryman=Cast.spawn(house,Vector3(-1.95,0,-14.7),true,1.71,PI,Cast.YAO)
	flash_lamp=light(terminal,Vector3(8.93,2.1,-14),"76dfd5",2.,9.)
	flash_lamp.shadow_enabled=true
	hit(terminal,&"eject",Vector3(1.155,.637,-1.296),Vector3(.14,.118,.114),&"tv")
	hit(terminal,&"recording",Vector3(1.40,.633,-1.242),Vector3(.254,.095,.15))
	hit(terminal,&"duplicate",Vector3(1.78,.852,-1.40),Vector3(.26,.14,.165))
	solid(terminal,Vector3(1.38,.40,-1.63),Vector3(1.234,.81,.432))

func solid(parent: Node3D,at: Vector3,dims: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size=dims
	col.shape=shape
	body.add_child(col)
	parent.add_child(body)
	body.position=at
	return body

func hit(p: Node3D,id: StringName,at: Vector3,dims: Vector3,gaze := &"") -> void:
	var basis3 := p.global_basis
	game._hit(id,p.to_global(at),(basis3.x.abs()*dims.x+basis3.y.abs()*dims.y+basis3.z.abs()*dims.z),gaze)

func slab(p: Node3D,at: Vector3,dims: Vector3,ink: String) -> void:
	box(p,at,dims,ink)
	solid(p,at,dims)

func lettering(p: Node3D,at: Vector3,words: String,px: float,ink := PALE,yaw := 0.) -> Label3D:
	var label:=face_text(p,at,words,px,Color(ink),yaw)
	label.outline_size=0
	return label

func light(p: Node3D,at: Vector3,ink: String,energy: float,distance: float) -> OmniLight3D:
	var source := OmniLight3D.new()
	p.add_child(source)
	source.position=at
	source.light_color=Color(ink)
	source.light_energy=energy
	source.omni_range=distance
	return source

func _fluor(p: Node3D,at: Vector3,hue: String,energy: float,reach_: float,drop:=.35) -> OmniLight3D:
	var root:=mount(p,at)
	for x in [-.56,.56]:
		rod(root,Vector3(x,0,0),Vector3(x,drop,0),.007,BLACK)
	box(root,Vector3.ZERO,Vector3(1.39,.076,.22),METAL,.014)
	for side in [-1,1]:
		rod(root,Vector3(-.635,-.068,side*.053),Vector3(.635,-.068,side*.053),.024,"+"+hue)
	var source := light(p,at-Vector3.UP*.25,hue,energy,reach_)
	source.shadow_enabled=true
	source.shadow_blur=1.5
	source.set_meta("watts",energy)
	return source

func _lantern(p: Node3D,at: Vector3,s:=1.) -> void:
	var obj:=mount(p,at)
	obj.scale=Vector3.ONE*s
	var silk:=ball(obj,Vector3.ZERO,Vector3(.44,.41,.44),"c12415")
	silk.material_override=preload("res://art/lantern.tres")
	for h in [-.202,.202]:
		tube(obj,Vector3(0,h,0),.116,.061,GOLD)
	rod(obj,Vector3.UP*.22,Vector3.UP*.89,.008,BLACK)
	for i in 11:
		rod(obj,Vector3(0,-.22,0),Vector3(.041*sin(i*3.7),-.457-.03*cos(i),.036*cos(i*3.7)),.01,OX)
	light(p,at+Vector3.DOWN*.31,"ff3316",.84*s,2.6*s)

func pane(p: Node3D,at: Vector3,w: float,h: float,count: int,glass:=true) -> void:
	var base:=mount(p,at)
	if glass:
		var film:=quad(base,Vector3.ZERO,Vector2(w,h))
		var mat:=ShaderMaterial.new()
		mat.shader=Glass
		mat.set_shader_parameter("metres",Vector2(w,h))
		film.material_override=mat
	frame(base,Vector3.ZERO,w,h,.073,.116,METAL)
	for i in range(1,count):
		box(base,Vector3((float(i)/count-.5)*w,0,0),Vector3(.045,h,.068),METAL)
	for off in [-.24,.228]:
		box(base,Vector3(0,h*off,0),Vector3(w,.038,.072),METAL)
	solid(base,Vector3.ZERO,Vector3(w,h,.095))

func _board(p: Node3D,at: Vector3,width: float,words: String,px: float,yaw := 0.,ink:=METAL) -> Node3D:
	var item:=mount(p,at,yaw)
	box(item,Vector3.ZERO,Vector3(width,.423,.097),ink,.013)
	frame(item,Vector3(0,0,.052),width-.036,.37,.012,.01,GOLD)
	lettering(item,Vector3(0,0,.059),words,px)
	for side in [-1,1]:
		for y in [-.159,.159]:
			ball(item,Vector3(side*(width*.5-.059),y,.057),Vector3.ONE*.019,"steel")
	return item

func _wall(p: Node3D,at: Vector3,width: float,yaw: float,high := 3.75) -> Node3D:
	var b:=mount(p,at,yaw)
	slab(b,Vector3(0,high*.5,0),Vector3(width,high,.163),STUCCO)
	box(b,Vector3(0,.556,.085),Vector3(width,1.114,.027),"paint")
	for h in [.073,1.132,high-.133]:
		box(b,Vector3(0,h,.105),Vector3(width,.072,.052),DARK)
	return b

func _bench(p: Node3D,at: Vector3,width: float,yaw:=.0) -> void:
	var b:=mount(p,at,yaw)
	solid(b,Vector3(0,.47,-.024),Vector3(width,.95,.66))
	for j in 6:
		box(b,Vector3(0,.443,-.207+.09*j),Vector3(width,.052,.081),WOOD,.012)
		box(b,Vector3(0,.551+.093*j,-.239-.016*j),Vector3(width,.083,.049),WOOD,.011).rotation.x=-.173
	for side in [-1,1]:
		var x: float=(width*.5-.163)*side
		box(b,Vector3(x,.378,0),Vector3(.056,.07,.581),METAL,.013)
		for z in [-.222,.201]:
			rod(b,Vector3(x,0,z*1.15),Vector3(x,.411,z),.031,METAL)
			box(b,Vector3(x,.016,z*1.15),Vector3(.126,.032,.135),BLACK,.009)
		rod(b,Vector3(x,.36,-.247),Vector3(x,1.045,-.369),.034,METAL)
		for k in 6:
			ball(b,Vector3(x,.551+.093*k,-.214-.016*k),Vector3.ONE*.019,GOLD)
		rod(b,Vector3(x,.45,.153),Vector3(x,.666,.153),.021,METAL)
		box(b,Vector3(x,.666,-.074),Vector3(.056,.048,.498),WOOD,.019)

func _bank() -> void:
	for i in 4:
		var center:=mount(river,Vector3(15,0,-2),i*PI/2)
		var sky:=quad(center,Vector3(0,6.2,-55),Vector2(112.,42.))
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://art/harbor.gdshader")
		mat.set_shader_parameter("panorama",preload("res://art/bank.png"))
		sky.material_override=mat
	var sea:=ShaderMaterial.new()
	sea.shader=preload("res://art/delta.gdshader")
	sea.set_shader_parameter("city",preload("res://art/bank.png"))
	box(river,Vector3(15,-.91,0),Vector3(130,.06,120),BLACK).material_override=sea
	river_level=box(house,Vector3(0,-.2,-12),Vector3(8.29,.04,7.8),BLACK)
	river_level.material_override=sea
	rain=GPUParticles3D.new()
	var drops:=ParticleProcessMaterial.new()
	drops.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	drops.emission_box_extents=Vector3(15,.1,7)
	drops.gravity=Vector3(-1.2,-10,0)
	drops.direction=Vector3(-.12,-1,0)
	drops.spread=4
	drops.initial_velocity_min=8.
	drops.initial_velocity_max=12.
	rain.amount=2300
	rain.position=Vector3(0,6,-12)
	rain.process_material=drops
	rain.visibility_aabb=AABB(Vector3(-18,-15,-10),Vector3(36,18,20))
	var drop:=BoxMesh.new()
	drop.size=Vector3(.003,.137,.003)
	drop.material=finish("+577c8e")
	rain.draw_pass_1=drop
	terminal.add_child(rain)
	ferry=mount(terminal,Vector3(1,-.55,-17))
	box(ferry,Vector3(0,.252,0),Vector3(23.,1.2,4.4),METAL,.39)
	box(ferry,Vector3(0,.239,0),Vector3(23.1,.12,4.47),"rust",.052)
	for j in 2:
		var level:=mount(ferry,Vector3(-1,j*2.27,0))
		var ww:=18.-5.*j
		box(level,Vector3(0,1.74,0),Vector3(ww,2.22,2.82),"cabin",.18)
		box(level,Vector3(0,2.84,0),Vector3(ww+.5,.18,3.64),METAL,.061)
		for i in int(ww)-1:
			var w:=mount(level,Vector3(i-ww*.5+1.,1.97,1.42))
			box(w,Vector3.ZERO,Vector3(.735,1.,.06),"+9e542a" if i%4==2 else "182021",.03)
			frame(w,Vector3.ZERO,.812,1.09,.053,.11,METAL)
			box(w,Vector3(0,.19,.05),Vector3(.78,.038,.04),BLACK)
		for k in int(ww)+1:
			rod(level,Vector3(k-ww*.5,.74,1.77),Vector3(k-ww*.5,1.51,1.77),.026,METAL)
		for h in [1.22,1.51]:
			rod(level,Vector3(-ww*.5,h,1.77),Vector3(ww*.5,h,1.77),.024,METAL)
	lettering(ferry,Vector3(-2,.55,2.24),"嘉 陵 七 号      /      0 3 1 7",.011)
	for x in [-8.,-4.,0.,4.,8.]:
		_ring(ferry,Vector3(x,1.34,1.88))
		light(ferry,Vector3(x,2.1,2.19),"ffb461",1.12,3.2)
	tube(ferry,Vector3(0,6,0),.086,2.65,BLACK)
	ball(ferry,Vector3(0,7.349,0),Vector3.ONE*.19,RED)
	light(ferry,Vector3(-2.,6.13,1.91),"97d5eb",3.7,6.)

func _ring(p: Node3D,at: Vector3) -> void:
	var mesh:=TorusMesh.new()
	mesh.inner_radius=.207
	mesh.outer_radius=.331
	part(p,at,mesh,"bc3d23").rotation.x=PI/2
	for i in 4:
		var roll:=mount(p,at)
		roll.rotation.z=.785+i*PI/2
		ball(roll,Vector3(.264,0,0),Vector3(.14,.094,.136),"paper")


func _waiting_room() -> void:
	var p:=terminal
	slab(p,Vector3(0,-.123,0),Vector3(13.32,.246,10.2),STONE)
	box(p,Vector3(0,3.81,0),Vector3(13.6,.125,10.2),STUCCO)
	_wall(p,Vector3(0,0,5),13.4,PI)
	for side in [-1,1]:
		_wall(p,Vector3(side*6.6,0,1.68),6.71,-side*PI/2)
		_wall(p,Vector3(side*6.6,0,-4.27),1.55,-side*PI/2)
		# Sliding steel fire doors. Physical shapes move with the leaves.
		var door:=solid(p,Vector3(side*6.6,1.55,-2.58),Vector3(.18,3.1,1.86))
		var leaf:=mount(door,Vector3.ZERO,-side*PI/2)
		box(leaf,Vector3.ZERO,Vector3(1.88,3.12,.16),METAL,.03)
		for k in 14:
			box(leaf,Vector3(0,-1.46+k*.223,.081),Vector3(1.84,.033,.045),BLACK)
		_board(leaf,Vector3(0,.02,.119),1.25,"内 部 通 道" if side<0 else "停 航",.0053,0,OX)
		box(p,Vector3(side*6.6,3.51,-2.58),Vector3(.34,.64,2.18),METAL)
		var sign:=_board(p,Vector3(side*6.343,2.81,-2.58),2.043,"←   档  案  室" if side<0 else "登  船  口    →",.0064,-side*PI/2)
		light(sign,Vector3(0,.13,.33),"91e9cf",.28,1.6)
		if side<0:
			barrier=door
		else:
			barrier_two=door
		for j in 3:
			var x: float=side*(2.45+1.37*j)
			box(p,Vector3(x,3.55,0),Vector3(.15,.28,9.94),METAL)
			rod(p,Vector3(x,3.33,-4.98),Vector3(x,3.33,4.99),.048,"rust")
		for j in 2:
			_bench(p,Vector3(side*2.679,0,1.14+1.65*j),2.66)
		_lantern(p,Vector3(side*4.83,2.71,-3.87),1.28)
		_lantern(p,Vector3(side*5.54,2.43,-3.87),.81)
		strip_lights.append(_fluor(p,Vector3(side*3.85,3.105,1.41),"9acfc4" if side>0 else "ffe6ad",1.33,5.6,.65))
		light(p,Vector3(side*3.12,1.89,-4.21),"6aaed9",1.95,4.91)
	for i in 3:
		var x: float=(i-1)*4.4
		slab(p,Vector3(x,.295,-5),Vector3(4.41,.59,.26),"paint")
		pane(p,Vector3(x,2.137,-5),4.35,3.12,4)
		box(p,Vector3(x,.621,-5),Vector3(4.4,.076,.422),WOOD,.014)
		for s in [-1,1]:
			box(p,Vector3(x+s*2.19,1.9,-4.98),Vector3(.135,3.8,.35),METAL)
	strip_lights.append(_fluor(p,Vector3(.23,3.21,-.89),"c2eeff",1.45,6.,.55))
	# Low wall and the station clock above the original set.
	slab(p,Vector3(1.38,1.85,-2.074),Vector3(1.58,3.71,.277),STUCCO)
	box(p,Vector3(1.38,.41,-1.925),Vector3(1.56,.82,.041),"paint")
	for s in [-1,1]:
		box(p,Vector3(1.38+s*.77,1.82,-1.916),Vector3(.042,3.68,.089),METAL)
	var c:=mount(p,Vector3(1.38,2.31,-1.85))
	rod(c,Vector3(0,0,-.05),Vector3(0,0,.025),.361,DARK)
	rod(c,Vector3(0,0,.025),Vector3(0,0,.045),.329,"paper")
	for i in 60:
		var tick:=mount(c,Vector3(0,0,.048))
		tick.rotation.z=i*TAU/60.
		box(tick,Vector3(0,.29,0),Vector3(.008,.054 if i%5==0 else .021,.004),BLACK)
	for i in 12:
		lettering(c,Vector3(sin(i*PI/6.)*.222,cos(i*PI/6.)*.222,.052),str(12 if i==0 else i),.002,"262722")
	dial_pointer=mount(c,Vector3(0,0,.058))
	box(dial_pointer,Vector3(0,.12,0),Vector3(.012,.305,.009),OX)
	box(c,Vector3(-.01,.067,.074),Vector3(.021,.168,.011),BLACK).rotation.z=.12
	ball(c,Vector3(0,0,.083),Vector3.ONE*.048,GOLD)
	_board(p,Vector3(1.38,1.69,-1.87),1.22,"候  船  须  知",.004,0,OX).scale.y=.72
	var banner:=_board(p,Vector3(-2.17,2.79,-3.81),4.6,"嘉    陵    客    运    站",.009,0,OX)
	for x in [-1.91,1.91]:
		rod(banner,Vector3(x,.19,0),Vector3(x,1.,0),.015,BLACK)
	light(p,Vector3(-1.72,2.47,-3.21),"ff8146",.45,2.44)
	# Timetable
	var board:=mount(p,Vector3(-2.9,1.56,4.754),PI)
	box(board,Vector3.ZERO,Vector3(2.62,1.91,.09),WOOD,.017)
	box(board,Vector3(0,0,.049),Vector3(2.53,1.82,.02),"172a26")
	lettering(board,Vector3(0,.692,.073),"航 班 公 告     /     12 · 31",.0078)
	for i in 5:
		var y:=.364-i*.242
		box(board,Vector3(0,y+.116,.061),Vector3(2.39,.008,.006),GOLD)
		lettering(board,Vector3(-.746,y,.07),"南 岸    %02d" % (i+1),.0054)
		lettering(board,Vector3(.075,y,.07),Story.ROUTES[i],.0058)
		schedule.append(lettering(board,Vector3(.823,y,.07),"停 航",.0054,"ff6541"))
	hit(board,&"board",Vector3(0,0,.097),Vector3(2.61,1.91,.184))
	light(board,Vector3(0,1.,.8),"ffcf87",1.64,3.43)
	# Call box and rain hood
	var b:=mount(p,Vector3(6.25,.0,2.62),-PI/2)
	solid(b,Vector3(0,.917,0),Vector3(1.06,1.82,.67))
	box(b,Vector3(0,.948,0),Vector3(1.236,.098,.842),WOOD,.014)
	for s in [-1,1]:
		box(b,Vector3(.528*s,1.364,0),Vector3(.064,1.1,.725),OX,.01)
		box(b,Vector3(.449*s,.467,0),Vector3(.075,.946,.48),METAL)
	_board(b,Vector3(0,2.056,0),1.23,"站 内 电 话",.0059,0,OX)
	light(b,Vector3(0,1.81,.316),"ffc888",.74,2.022)
	bulb=ball(b,Vector3(0,2.323,.0),Vector3(.14,.17,.14),RED)
	telephone=mount(b,Vector3(0,1.35,.145))
	box(telephone,Vector3.ZERO,Vector3(.414,.706,.307),OX,.047)
	box(telephone,Vector3(.048,.046,.157),Vector3(.214,.327,.035),"steel",.016)
	box(telephone,Vector3(.048,.165,.182),Vector3(.166,.042,.016),BLACK)
	for i in 12:
		var key:=mount(telephone,Vector3(.048+(i%3-1)*.056,.093-floorf(i/3.)*.053,.183))
		box(key,Vector3.ZERO,Vector3(.047,.041,.022),BLACK,.004)
		lettering(key,Vector3(0,0,.013),str(i+1) if i<9 else ["*","0","#"][i-9],.00082)
	box(telephone,Vector3(-.147,.052,.201),Vector3(.074,.398,.054),BLACK,.025)
	for s in [-1,1]:
		ball(telephone,Vector3(-.147,.052+s*.187,.182),Vector3(.12,.119,.106),BLACK)
	for i in 40:
		var t:=i/40.
		rod(telephone,Vector3(-.147+.261*t,-.135-.344*sin(PI*t),.205),Vector3(-.147+.261*(t+.025),-.135-.344*sin(PI*(t+.025)),.205),.011,BLACK)
	hit(b,&"phone",Vector3(0,1.381,.39),Vector3(.96,.98,.29))
	# Ticket kiosk and the photograph
	var k:=mount(p,Vector3(-6.221,0,1.956),PI/2)
	slab(k,Vector3(.0,.494,.063),Vector3(4.13,.988,1.24),WOOD)
	box(k,Vector3(0,1.01,.123),Vector3(4.31,.066,1.229),DARK,.023)
	_board(k,Vector3(0,2.66,.492),3.84,"售   票   处       /       退   票",.008)
	for j in 21:
		if j in [4,5,6,14,15,16]:
			continue
		rod(k,Vector3(-1.9+.19*j,1.018,.439),Vector3(-1.9+.19*j,2.491,.439),.016,GOLD)
	light(k,Vector3(0,1.87,1.),"ff8641",1.14,3.31)
	for j in 4:
		_stack(k,Vector3(-1.34+j*.24,1.048,.27),5+j)
	var phot:=mount(k,Vector3(.72,1.248,.611))
	phot.rotation.x=-.22
	_picture(phot,0,.405)
	hit(k,&"photo",Vector3(.72,1.28,.716),Vector3(.74,.67,.28))
	_scatter(p,Vector3(-3.51,.016,-1.47))
	_scatter(p,Vector3(4.7,.016,3.91))
	_ring(p,Vector3(4.24,1.55,4.621))
	_board(p,Vector3(2.2,1.63,4.76),2.69,"凭  票  上  船      一  人  一  票",.0046,PI,OX)
	for i in 2:
		_lantern(p,Vector3(1.15+2.31*i,2.502,4.44),.85)

func _picture(p: Node3D,index: int,h: float) -> void:
	box(p,Vector3.ZERO,Vector3(h,h,.024),"paper")
	frame(p,Vector3(0,0,.013),h,h,.024,.023,WOOD)
	var img:=quad(p,Vector3(0,0,.015),Vector2.ONE*h*.822)
	var m:=StandardMaterial3D.new()
	m.albedo_texture=preload("res://art/prints.png")
	m.uv1_scale=Vector3(.492,.492,1)
	m.uv1_offset=Vector3(.004+.5*(index%2),.004+.5*floorf(index/2.),0)
	m.roughness=.32
	img.material_override=m

func _stack(p: Node3D,at: Vector3,n: int) -> void:
	for j in n:
		_book(p,at+Vector3.UP*(.017+.032*j),j)

func _scatter(p: Node3D,at: Vector3) -> void:
	for i in 9:
		var item:=mount(p,at+Vector3(.725*sin(i*4.),i*.002,.541*cos(i*2.62)),i*3.84)
		box(item,Vector3.ZERO,Vector3(.246,.003,.33),"paper")
		for j in 7:
			box(item,Vector3(0,.002,-.112+.026*j),Vector3(.125 if j%2 else .184,.001,.009 if j==0 else .003),OX if j==0 else BLACK)

func _office() -> void:
	var p:=mount(terminal,Vector3(-9.82,0,-2.))
	slab(p,Vector3(0,-.094,0),Vector3(6.57,.188,6.),WOOD)
	box(p,Vector3(0,3.062,0),Vector3(6.55,.126,6.),STUCCO)
	_wall(p,Vector3(0,0,-3),6.6,0.,3.)
	_wall(p,Vector3(-3.25,0,0),6.,PI/2,3.)
	_wall(p,Vector3(0,0,3.),6.6,PI,3.)
	strip_lights.append(_fluor(p,Vector3(-.39,2.72,.34),"ffb473",1.74,5.,.28))
	var desk:=mount(p,Vector3(0,0,-2.344))
	slab(desk,Vector3(0,.455,0),Vector3(3.44,.91,.978),DARK)
	box(desk,Vector3(0,.935,0),Vector3(3.62,.076,1.1),WOOD,.022)
	for i in 3:
		_stack(desk,Vector3(-1.381+i*.234,.98,.12),i*2+2)
	var radio:=mount(desk,Vector3(0,1.269,.068))
	box(radio,Vector3.ZERO,Vector3(1.198,.576,.442),WOOD,.027)
	box(radio,Vector3(0,.008,.227),Vector3(1.121,.481,.044),BLACK,.023)
	frame(radio,Vector3(0,.01,.257),1.121,.488,.017,.022,GOLD)
	box(radio,Vector3(.218,.065,.256),Vector3(.577,.167,.032),"+dc843c",.01)
	for i in 36:
		box(radio,Vector3(-.046+i*.015,.104,.278),Vector3(.003,.08 if i%5==0 else .04,.002),BLACK)
		if i<22:
			box(radio,Vector3(-.502+i*.018,0,.26),Vector3(.009,.37,.022),GOLD)
	lettering(radio,Vector3(.213,.019,.279),"AM    530     700     900    1200    1600",.00095,"4a2617")
	for x in [-.002,.414]:
		rod(radio,Vector3(x,-.129,.246),Vector3(x,-.129,.341),.065,GOLD)
		rod(radio,Vector3(x,-.129,.343),Vector3(x,-.129,.354),.052,BLACK)
	hit(radio,&"radio",Vector3(0,0,.172),Vector3(1.34,.796,.51))
	_board(desk,Vector3(0,2.253,-.446),2.67,"录 音 保 管 室     ·     三 号 机",.0054)
	var memo:=mount(desk,Vector3(.993,1.007,.193),-.3)
	memo.rotation.x=-PI/2
	box(memo,Vector3.ZERO,Vector3(.322,.41,.038),"paper")
	stamp(memo,Vector3(0,.089,.022),"维 修 簿",.0021,"76261a")
	hit(desk,&"memo",Vector3(1.,1.064,.221),Vector3(.61,.27,.57))
	light(radio,Vector3(.56,.22,.47),"ff8139",.69,1.96)
	for row in 2:
		var shelf:=mount(p,Vector3(-1.22+2.75*row,0,2.597),PI)
		solid(shelf,Vector3(0,1.151,0),Vector3(2.43,2.32,.602))
		for side in [-1,0,1]:
			box(shelf,Vector3(1.19*side,1.17,0),Vector3(.054,2.34,.601),METAL)
		for r in 6:
			box(shelf,Vector3(0,.102+r*.431,0),Vector3(2.44,.073,.613),METAL)
			if r==5: break
			for j in 16:
				if (j+3*r+2*row)%7==0: continue
				var file:=mount(shelf,Vector3(-1.066+j*.141,.321+r*.431,.076+sin(j*4+r)*.043))
				box(file,Vector3.ZERO,Vector3(.128,.36,.384),["745640","847860","574841","433a2f"][int(j+r)%4],.007)
				box(file,Vector3(0,.054,.196),Vector3(.075,.16,.009),"paper")
				box(file,Vector3(0,.097,.203),Vector3(.054,.017,.006),OX)
	var cork:=mount(p,Vector3(-3.099,1.592,.026),PI/2)
	box(cork,Vector3.ZERO,Vector3(2.31,1.491,.102),WOOD)
	frame(cork,Vector3(0,0,.048),2.32,1.49,.061,.056,GOLD)
	for j in 3:
		var pic:=mount(cork,Vector3(-.67+j*.653,.137*sin(j*5.),.106))
		pic.rotation.z=.146*cos(j*4.6)
		_picture(pic,j,.57)
	lettering(cork,Vector3(0,.552,.059),"工 资 签 领 表    /    拖 欠 十 三 年",.004)
	hit(cork,&"pay",Vector3(0,0,.129),Vector3(2.16,1.36,.22))
	light(cork,Vector3(0,.45,.81),"e7965f",.617,2.41)
	_scatter(p,Vector3(-.727,.02,.44))


func _bridge() -> void:
	var p:=mount(terminal,Vector3(8.92,0,0))
	solid(p,Vector3(0,-.12,-7.85),Vector3(4.65,.24,13.45))
	for i in 47:
		box(p,Vector3(0,-.083,-1.264-.286*i),Vector3(4.65,.166,.275),WOOD,.013)
	for s in [-1,1]:
		var z0 := -3.53 if s<0 else -1.19
		var len_z := 14.52+z0
		solid(p,Vector3(2.26*s,.92,z0-len_z*.5),Vector3(.117,1.83,len_z))
		for j in 9:
			var z: float=z0-len_z*j/8.
			rod(p,Vector3(s*2.242,0,z),Vector3(s*2.242,1.21,z),.055,METAL)
			tube(p,Vector3(s*2.242,.12,z),.103,.24,"rust")
		for y in [.35,.75,1.186]:
			rod(p,Vector3(s*2.247,y,z0),Vector3(s*2.247,y,-14.57),.042,METAL)
		for j in 3:
			var z: float=-4.-j*4.46
			rod(p,Vector3(s*2.2,0,z),Vector3(s*2.2,2.896,z),.057,METAL)
			_lantern(p,Vector3(s*2.2,2.178,z),.713)
			_ring(p,Vector3(s*2.148,.788,z))
	solid(p,Vector3(0,1,-1.133),Vector3(4.79,2,.12))
	for y in [.45,1.19]:
		rod(p,Vector3(-2.33,y,-1.19),Vector3(2.32,y,-1.19),.044,METAL)
	slab(p,Vector3(0,1.37,-14.47),Vector3(4.68,2.74,.26),METAL)
	var door:=mount(p,Vector3(0,0,-14.24))
	box(door,Vector3(0,1.182,0),Vector3(1.63,2.363,.145),"cabin",.068)
	frame(door,Vector3(0,1.18,.06),1.692,2.4,.061,.091,DARK)
	_board(door,Vector3(0,1.57,.116),1.45,"七 号    /    客 舱",.0055)
	rod(door,Vector3(.571,.798,.16),Vector3(.571,1.22,.16),.033,GOLD)
	hit(door,&"cabin",Vector3(0,1.197,.173),Vector3(1.94,2.394,.277))
	signal=ball(door,Vector3(0,2.721,0),Vector3(.45,.522,.45),GREEN)
	gantry=lettering(door,Vector3(0,2.239,.129),"通 行",.007)
	gate_post=mount(p,Vector3(1.48,0,-4.054))
	slab(gate_post,Vector3(0,.639,0),Vector3(.466,1.278,.47),METAL)
	_board(gate_post,Vector3(0,1.331,.07),1.334,"红 灯 停    绿 灯 行",.0049,0,OX)
	# Unclaimed red umbrella
	var parasol:=mount(p,Vector3(1.488,.515,-2.197))
	parasol.rotation.z=-1.023
	tube(parasol,Vector3.ZERO,.557,.272,"lacquer",.021)
	for i in 12:
		var r:=mount(parasol,Vector3.ZERO,i*PI/6.)
		rod(r,Vector3(0,.15,0),Vector3(0,-.141,.56),.006,"7f2419")
	rod(parasol,Vector3(0,.208,0),Vector3(0,-.832,0),.014,GOLD)
	ball(parasol,Vector3(0,-.838,0),Vector3(.054,.13,.054),WOOD)
	hit(p,&"umbrella",Vector3(1.37,.57,-2.23),Vector3(1.1,1.15,1.32))

func _cabin() -> void:
	var p:=vessel
	slab(p,Vector3(0,-.117,0),Vector3(9.6,.234,16.2),WOOD)
	box(p,Vector3(0,3.11,.0),Vector3(9.68,.217,16.27),"cabin")
	_wall(p,Vector3(0,0,8.05),9.68,PI,3.)
	for s in [-1,1]:
		var side:=mount(p,Vector3(s*4.82,0,0),-s*PI/2)
		slab(side,Vector3(0,.549,0),Vector3(16.,1.098,.18),"paint")
		pane(side,Vector3(0,1.936,.0),16.,1.746,14)
		box(side,Vector3(0,2.867,0),Vector3(16.,.316,.19),METAL)
		for j in 4:
			var z: float=-6.+4*j
			box(side,Vector3(z,1.52,.125),Vector3(.195,3.04,.218),METAL)
			light(side,Vector3(z,2.,.347),"6fced4",.45,3.6)
			if s<0:
				box(p,Vector3(0,2.913,z),Vector3(9.6,.197,.167),METAL)
				cabin_lights.append(_fluor(p,Vector3(0,2.712,z),"a1ddce",1.45,5.65,.28))
			_lantern(side,Vector3(z,2.236,.468),.718)
		_wall(p,Vector3(s*2.929,0,-8),3.746,0.,3.)
		_ring(p,Vector3(2.823*s,1.62,-7.73))
		for x in [1.,3.41]:
			box(p,Vector3(x*s,.008,0),Vector3(.045,.007,15.92),GOLD)
	hatch=solid(p,Vector3(0,1.5,-8),Vector3(2.14,3.,.23))
	box(hatch,Vector3.ZERO,Vector3(2.14,3.,.22),METAL)
	frame(hatch,Vector3(0,0,.148),1.972,2.94,.061,.086,GOLD)
	_board(hatch,Vector3(0,.152,.157),1.7,"驾  驶  室",.0066)
	hit(p,&"hatch",Vector3(0,1.3,-7.685),Vector3(2.06,2.6,.312))
	for row in 3:
		for col in 2:
			var id:=row*2+col
			var x: float=(col*2-1)*2.23
			var z:=4.35-row*4.374
			_bench(p,Vector3(x,0,z-.45),2.25)
			_bench(p,Vector3(x,0,z+.45),2.25,PI)
			var case_root:=mount(p,Vector3(x,.676,z+.454),.05*cos(id))
			var pack:=mount(case_root,Vector3.ZERO)
			box(pack,Vector3.ZERO,Vector3(.716,.413,.243),DARK if col else WOOD,.052)
			for s in [-1,1]:
				box(pack,Vector3(.226*s,0,0),Vector3(.04,.419,.255),BLACK,.012)
				box(pack,Vector3(.226*s,.096,.13),Vector3(.079,.092,.018),GOLD,.007)
			frame(pack,Vector3(0,.226,0),.239,.141,.027,.058,DARK)
			box(pack,Vector3(0,.053,.13),Vector3(.304,.144,.009),"paper")
			lettering(pack,Vector3(0,.06,.139),"0%d" % (id+1),.0039,"491c17")
			luggage.append(pack)
			tags.append(lettering(case_root,Vector3(0,.505,0),"",.0047,"f3d89d"))
			hit(case_root,StringName("case%d"%id),Vector3(0,.115,.242),Vector3(1.147,1.08,.61))
			var sitter:=Cast.spawn(p,Vector3(x-.714*signf(x),0,z-.453),true,1.66+.055*(id%3),0,[2,1,3,1,0,3][id])
			sitter.seated=true
			sleepers.append(sitter)
	_board(p,Vector3(0,2.439,7.8),3.9,"欢 迎 乘 坐    嘉 陵 七 号",.0075,PI,OX)
	light(p,Vector3(0,1.8,7.52),"ff4523",1.3,3.6)
	_scatter(p,Vector3(1,.012,-2.17))

func _wheel() -> void:
	var p:=house
	slab(p,Vector3(0,-.136,-12.07),Vector3(9.6,.272,8.25),STONE)
	box(p,Vector3(0,3.103,-12.06),Vector3(9.67,.206,8.27),METAL)
	for s in [-1,1]:
		_wall(p,Vector3(s*4.8,0,-12.05),8.11,-s*PI/2,3.)
		_lantern(p,Vector3(3.67*s,2.23,-15.45))
		_ring(p,Vector3(s*3.,1.514,-8.33))
		light(p,Vector3(s*3.411,1.856,-15.3),"69e4f0",1.52,5.09)
	slab(p,Vector3(0,.466,-16.056),Vector3(9.6,.932,.184),METAL)
	pane(p,Vector3(0,1.953,-16.),9.6,2.13,9)
	_fluor(p,Vector3(0,2.664,-10.63),"f8c982",1.47,5.1)
	var cmd:=mount(p,Vector3(0,0,-14.33))
	slab(cmd,Vector3(0,.51,0),Vector3(3.15,1.02,.93),METAL)
	box(cmd,Vector3(0,1.046,0),Vector3(3.26,.088,1.043),WOOD,.031)
	horn=mount(cmd,Vector3(0,1.53,.186))
	rod(horn,Vector3(0,-.427,0),Vector3(0,-.122,0),.022,GOLD)
	tube(horn,Vector3(0,-.414,0),.145,.046,BLACK)
	box(horn,Vector3.ZERO,Vector3(.178,.262,.159),"steel",.061)
	for i in 9:
		box(horn,Vector3(0,-.077+.019*i,.079),Vector3(.134,.009,.004),BLACK,.002)
	hit(cmd,&"mic",Vector3(0,1.369,.251),Vector3(.992,.828,.745))
	badge=lettering(cmd,Vector3(0,1.189,.511),"未 接 通",.0035,"ff926b")
	for s in [-1,1]:
		var base:=mount(cmd,Vector3(s*.976,1.256,0))
		box(base,Vector3.ZERO,Vector3(.827,.36,.752),BLACK,.021)
		for k in 3:
			rod(base,Vector3((k-1)*.247,.017,.38),Vector3((k-1)*.247,.017,.394),.102,GOLD)
			rod(base,Vector3((k-1)*.247,.017,.398),Vector3((k-1)*.247,.017,.41),.088,"+8e6238")
			box(base,Vector3((k-1)*.247,.041,.415),Vector3(.004,.063,.004),BLACK).rotation.z=sin(k+3.*s)
	light(cmd,Vector3(0,1.53,.617),"ff6037",.828,2.663)
	for i in 3:
		var d:=mount(p,[Vector3(-4.28,0,-12.91),Vector3(.0,0,-8.576),Vector3(4.28,0,-12.91)][i],[PI/2,PI,-PI/2][i])
		slab(d,Vector3(0,.736,0),Vector3(1.27,1.474,.716),METAL)
		_board(d,Vector3(0,1.56,.214),1.236,Story.PORTS[i]+"    0%d"%(i+1),.0064)
		var lever:=mount(d,Vector3(0,1.141,.393))
		rod(lever,Vector3(-.332,0,.075),Vector3(.332,0,.075),.056,OX)
		for s in [-1,1]:
			rod(lever,Vector3(.275*s,0,.075),Vector3(.275*s,-.287,.0),.032,GOLD)
		switches_at.append(lever)
		horn_lights.append(ball(d,Vector3(0,1.886,0),Vector3(.179,.2,.179),RED))
		hit(d,StringName("lever%d"%i),Vector3(0,1.283,.393),Vector3(1.379,1.568,.528))
		light(d,Vector3(0,2.,.563),"ffa459",.75,2.973)
	var board:=mount(p,Vector3(3.576,1.657,-9.996),-.965)
	solid(board,Vector3.ZERO,Vector3(1.43,2.25,.148))
	box(board,Vector3.ZERO,Vector3(1.4,1.37,.123),WOOD)
	var file:=mount(board,Vector3(0,0,.08))
	box(file,Vector3.ZERO,Vector3(.54,.76,.031),"paper")
	stamp(file,Vector3(0,.187,.019),"事 故 报 告",.003,"722216")
	for i in 7:
		box(file,Vector3(0,.043-.044*i,.018),Vector3(.349,.007,.003),BLACK)
	lettering(board,Vector3(0,.527,.081),"封 存 原 件",.0045)
	for s in [-1,1]:
		rod(board,Vector3(s*.604,0,0),Vector3(s*.604,-1.657,0),.034,METAL)
	hit(board,&"proof",Vector3(0,0,0),Vector3(1.51,1.42,.384))
	light(board,Vector3(0,.346,.658),"f2c179",.688,1.79)

