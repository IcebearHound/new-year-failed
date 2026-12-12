extends "res://room/workshop.gd"
# Parametric tailoring. Profiles are (height, half breadth, half depth, fore/aft).
# Meshes are shared across the cast. Animation stays local to each instance.
enum { YAO, DOUBLE, LU, QIN, INSPECTOR }
static var surfaces := {}
static var cloth := {}
var role := DOUBLE
var neck: Node3D
var spine: Node3D
var torso: Node3D
var limbs := []
var pitch := 0.
var turn := 0.
var reach := 0.
var seated := false
var phase := 0.
var tilt := 0.
var coat := 0
var animator: AnimationPlayer

static func spawn(parent: Node3D, at: Vector3, shadow := true, height := 1.77, yaw := 0., identity := -1) -> Node3D:
	var body = new()
	parent.add_child(body)
	body.position = at
	body.rotation.y = yaw
	body.scale = Vector3.ONE * height/1.77
	body.role = identity if identity>=0 else (DOUBLE if shadow else YAO)
	body.build()
	return body

static func fabric(id: int) -> ShaderMaterial:
	if cloth.has(id):
		return cloth[id]
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://art/skin.gdshader")
	var slot := id%4
	var face := id>=4 and id<=8
	var sheet: Texture2D = preload("res://art/wardrobe.png")
	if id==8:
		sheet = preload("res://art/mask.png")
		mat.set_shader_parameter("span",1.)
	elif face:
		sheet = preload("res://art/cast.png")
	elif id>=9:
		slot = 0
		mat.set_shader_parameter("dye",Color("d5b49d" if id==9 else "8098ae"))
	mat.set_shader_parameter("kind",(5 if id in [5,8] else 4) if face else slot)
	mat.set_shader_parameter("sheet",sheet)
	mat.set_shader_parameter("cell",Vector2(slot%2,floori(slot/2.))*.5)
	cloth[id] = mat
	return mat

static func field(x: float,y: float) -> float:
	return exp(-x*x-y*y)

func _head(mask: bool, n: int, st: SurfaceTool) -> void:
	# Dense topology for lips, nasal bridge, alar wings, brow, cheek and chin.
	for j in n+1:
		var v := float(j)/n
		var y := (.5-v)*.237
		var cut := smoothstep(.57,1.,v)
		var f := sqrt(maxf(.00004,1.-pow(absf(v*2.-1.),2.68)))
		for i in n+1:
			var a := (float(i)/n-.5)*TAU
			var x := sin(a)*.086*f*(1.-.27*cut)
			var z := .101*cos(a)*f+.054*cut-.013
			var u := .5+x/.248
			if cos(a)>0:
				var eye := .031 if mask else .035
				var level := .031 if mask else .014
				var nostril := -.021 if mask else -.028
				var lip := -.057 if mask else -.064
				var side := absf(x)
				z += .006*field((side-eye)/.025,(y-level-.017)/.01)
				z -= .011*field((side-eye)/.021,(y-level)/.012)
				z += .006*field((side-eye)/.012,(y-level)/.006)
				z += .006*field((side-.044)/.021,(y+.015)/.023)
				z += .015*field(x/.01,(y-.002)/.032)+.022*field(x/.012,(y-nostril)/.012)
				z += .009*field((side-.013)/.006,(y-nostril+.003)/.008)
				z -= .004*field((side-.01)/.004,(y-nostril+.009)/.003)
				z += .006*field(x/.022,(y-lip)/.012)+.008*field(x/.023,(y+.091)/.014)
				z -= (.013 if mask else .003)*field(x/.028,(y-lip)/.003)
				z += .0024*field((side-.009)/.013,(y-lip-.005)/.003)
			else:
				u = lerpf(u,.01,smoothstep(0.,.43,-cos(a)))
			st.set_uv(Vector2(u,v))
			st.add_vertex(Vector3(x,y,z))
			if j<n and i<n:
				_quad(st,j*(n+1)+i,n+1)

static func _quad(st: SurfaceTool,i: int,n: int) -> void:
	for idx in [i,i+1,i+n,i+1,i+n+1,i+n]:
		st.add_index(idx)

func tailor(p: Node3D,id: String,profile: Array,material: int,ripple := .002,segments := 36) -> MeshInstance3D:
	if not surfaces.has(id):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if id.begins_with("head"):
			_head(id=="head4",112,st)
		else:
			var count := (profile.size()-1)*4
			for j in count+1:
				var k := mini(floori(j*.25),profile.size()-2)
				var pt: Vector4 = profile[k].cubic_interpolate(profile[k+1],profile[maxi(0,k-1)],profile[mini(k+2,profile.size()-1)],j*.25-k)
				var t := float(j)/count
				for i in segments+1:
					var u := float(i)/segments
					var a := (u-.5)*TAU
					var fold := sin(a*7.+t*3.)+.45*sin(a*13.-t*7.)+.86*sin(t*44.+3.*sin(a*2.+8.*t))
					var dr := ripple*fold*sin(t*PI)
					st.set_uv(Vector2(u,t))
					st.add_vertex(Vector3(sin(a)*(maxf(.0001,pt.y)+dr),pt.x,pt.w+cos(a)*(maxf(.0001,pt.z)+dr)))
					if i<segments and j<count:
						_quad(st,j*(segments+1)+i,segments+1)
		st.generate_normals()
		surfaces[id] = st.commit()
	var mesh := MeshInstance3D.new()
	mesh.mesh = surfaces[id]
	mesh.material_override = fabric(material)
	p.add_child(mesh)
	return mesh

func face() -> void:
	neck = mount(torso,Vector3(0,.706,.045))
	tailor(neck,"head"+str(role),[],4+role)
	tailor(neck,"throat",[Vector4(-.047,.048,.047,-.022),Vector4(-.12,.051,.052,-.032),Vector4(-.205,.084,.071,-.024)],2,.0006)
	if role == INSPECTOR:
		# The cap sits high so the punched eyes and the ferry stamp are visible.
		tailor(neck,"cap",[Vector4(.165,.002,.003,0),Vector4(.159,.112,.12,.009),Vector4(.138,.129,.143,.002),Vector4(.109,.104,.123,.0),Vector4(.096,.098,.109,0),Vector4(.078,.099,.111,0)],0,.0012)
		var visor := ball(neck,Vector3(0,.077,.105),Vector3(.198,.017,.156),"171a1c")
		visor.rotation.x = .15
		visor.material_override = fabric(2)
		tube(neck,Vector3(0,.084,0),.101,.007,GOLD).scale.z = 1.13
		ball(neck,Vector3(0,.114,.129),Vector3(.032,.032,.009),GOLD)
		for s in [-1,1]:
			ball(neck,Vector3(.038*s,.030,.079),Vector3.ONE*.0016,"+ffd675")
		return
	for s in [-1,1]:
		ball(neck,Vector3(s*.081,-.012,-.011),Vector3(.024,.057,.033),"796254" if role!=YAO else "b77d68")
		if role==YAO:
			ball(neck,Vector3(.088*s,-.04,.0),Vector3.ONE*.008,GOLD)
	# The crown, nape and tapered wet locks have separate geometry.
	var long_hair := role in [YAO,QIN]
	var cap := tailor(neck,"hair",[Vector4(.133,.002,.002,-.017),Vector4(.119,.061,.083,-.025),Vector4(.079,.087,.105,-.031),Vector4(.025,.092,.082,-.047),Vector4(-.042,.085,.058,-.067),Vector4(-.091,.052,.039,-.059)],3,.0017)
	cap.rotation.x = .28
	cap.position.z = -.006
	cap.scale = Vector3(1.04,1.,1.)
	for i in 30:
		var strand := mount(neck,Vector3(0,.094,-.022),-.96+.067*i)
		var tip := tailor(strand,"fringe",[Vector4(.024,.004,.003,.032),Vector4(.005,.009,.01,.062),Vector4(-.022,.006,.005,.086),Vector4(-.068,.0003,.0003,.099)],3,.00053,9)
		tip.rotation.z = -.05-.55*sin(i*.162+.76)
		tip.scale.y = (.86+.38*sin(i*9.5))*(.52 if long_hair else 1.)
	for i in (37 if long_hair else 25):
		var a := 1.02 + 4.24*i/(36. if long_hair else 24.)
		var wisp := mount(neck,Vector3(0,.024,-.021),a)
		var lock := tailor(wisp,"lock",[Vector4(.077,.006,.006,.051),Vector4(.039,.021,.017,.08),Vector4(.003,.019,.018,.087),Vector4(-.057,.018,.014,.093),Vector4(-.119,.012,.011,.089),Vector4(-.173,.002,.003,.082)],3,.0009,12)
		lock.scale.y = (1.35 if long_hair else .26)+.16*sin(i*17.)
		lock.rotation.z = sin(i*15.7+1.)*.093
		if i<3 or i>33:
			lock.scale.x = .52
		if not long_hair:
			lock.scale.z = .87
	if not long_hair:
		for i in 15:
			var root := mount(neck,Vector3(0,.082,-.018),-.97+.134*i)
			var strand := tailor(root,"bangs",[Vector4(.043,.006,.012,.019),Vector4(.016,.018,.022,.066),Vector4(-.009,.017,.01,.087),Vector4(-.046,.0004,.0004,.096)],3,.001,12)
			strand.rotation.z = -.29+.29*sin(i*3.9)
			strand.scale.y = .8+.27*sin(i*2.2)


func hand(elbow: Node3D, s: int) -> Node3D:
	var wrist := mount(elbow,Vector3(0,-.277,0))
	var glove := 2
	tailor(wrist,"palm",[Vector4(.033,.022,.035,0),Vector4(-.002,.022,.033,0),Vector4(-.041,.025,.048,.006),Vector4(-.077,.017,.046,.008),Vector4(-.092,.011,.036,.009)],glove,.0007,20)
	for k in 5:
		var thumb := k==4
		var digit := mount(wrist,Vector3(0,-.031 if thumb else -.079,.046 if thumb else -.021+.02*k))
		digit.rotation.z = -s*(.63 if thumb else .12)
		digit.rotation.x = -.73 if thumb else -.109*(k-1)
		var tip := tailor(digit,"digit",[Vector4(.006,.007,.009,0),Vector4(-.019,.009,.01,.0),Vector4(-.036,.008,.009,-.003),Vector4(-.054,.007,.008,-.009),Vector4(-.076,.006,.007,-.019),Vector4(-.081,.001,.002,-.022)],glove,.00032,12)
		tip.scale.y = [.81,1.,1.09,1.,.89][k]*(1.39 if role==INSPECTOR else 1.)
		tip.rotation.y = s*1.57
	return wrist

func build() -> void:
	phase = fmod(float(get_instance_id()%332)*.291,TAU)
	coat = [1,0,9,10,0][role]
	spine = mount(self,Vector3(0,.927,0))
	torso = mount(spine,Vector3.ZERO)
	var coat_tail := -.298 if role in [INSPECTOR,YAO] else -.133
	var width := .197 if role in [YAO,QIN] else .221
	tailor(torso,"jacket"+str(role),[
		Vector4(.604,.068,.081,.003),Vector4(.575,.121,.099,0),Vector4(.534,width*.91,.116,-.008),
		Vector4(.489,width,.13,-.008),Vector4(.411,width*.97,.146,.0),Vector4(.328,width*.95,.139,.004),
		Vector4(.233,width*.86,.14,.003),Vector4(.181,width*.89,.145,0),Vector4(.14,width*.89,.135,0),
		Vector4(.063,width*.96,.142,-.005),Vector4(-.05,width*1.05,.168,.0),
		Vector4(coat_tail,width*1.16,.194,.005),Vector4(coat_tail-.01,width*1.08,.164,.005),
		Vector4(coat_tail,.01,.01,.003)],coat,.0047,64)
	face()
	tailor(torso,"collar",[Vector4(.627,.081,.089,.012),Vector4(.609,.096,.113,.012),Vector4(.586,.102,.114,.018),Vector4(.545,.126,.136,.012),Vector4(.503,.107,.108,.011)],coat,.0025)
	var trim := "513831" if role==YAO else "19232a"
	for s in [-1,1]:
		var lapel := mount(torso,Vector3(.069*s,.438,.129))
		lapel.rotation.z = -.43*s
		tailor(lapel,"lapel",[Vector4(.134,.035,.016,0),Vector4(.069,.047,.024,.003),Vector4(.054,.029,.018,.001),Vector4(.036,.042,.023,.0),Vector4(-.157,.003,.005,.016)],coat,.001)
		var pocket := mount(torso,Vector3(.124*s,.045,.12),s*.39)
		pocket.rotation.z = -.19*s
		box(pocket,Vector3.ZERO,Vector3(.112,.043,.016),trim,.008)
		ball(pocket,Vector3(0,0,.009),Vector3(.012,.012,.006),GOLD)
		# Shoes and joint pivots follow the same rest pose in idle, walk and run.
		var thigh := mount(spine,Vector3(s*.095,-.02,0))
		var shin := mount(thigh,Vector3(0,-.431,.009))
		var boot := mount(shin,Vector3(0,-.394,0))
		tailor(thigh,"trousers",[Vector4(.08,.082,.091,0),Vector4(-.045,.103,.112,0),Vector4(-.198,.092,.104,0),Vector4(-.346,.079,.085,0),Vector4(-.443,.077,.087,.014),Vector4(-.49,.056,.061,.01)],10,.0041)
		tailor(shin,"calf",[Vector4(.049,.07,.064,0),Vector4(.0,.078,.078,0),Vector4(-.102,.08,.092,-.016),Vector4(-.25,.065,.069,-.006),Vector4(-.358,.067,.071,0),Vector4(-.372,.058,.055,0)],10,.004)
		tailor(boot,"boot",[Vector4(.131,.065,.068,-.006),Vector4(.118,.065,.071,-.006),Vector4(.018,.058,.069,.0),Vector4(-.019,.065,.116,.052),Vector4(-.033,.068,.137,.067),Vector4(-.063,.069,.138,.068),Vector4(-.08,.07,.14,.068),Vector4(-.081,.006,.01,.069)],2,.0013)
		for k in 4:
			rod(boot,Vector3(-.033,.009+k*.013,.075),Vector3(.033,.014+k*.013,.075),.002,"282322")
		var upper := mount(torso,Vector3(width*s*.915,.46,0))
		var elbow := mount(upper,Vector3(0,-.308,-.002))
		tailor(upper,"sleeve",[Vector4(.088,.007,.008,0),Vector4(.069,.05,.058,0),Vector4(.015,.079,.105,0),Vector4(-.065,.083,.099,0),Vector4(-.245,.069,.079,0),Vector4(-.318,.073,.081,-.006),Vector4(-.371,.032,.039,0)],coat,.0037)
		tailor(elbow,"cuff",[Vector4(.05,.063,.068,0),Vector4(-.027,.073,.084,-.005),Vector4(-.125,.076,.078,0),Vector4(-.216,.064,.065,0),Vector4(-.263,.061,.066,.0),Vector4(-.277,.053,.056,0),Vector4(-.28,.01,.01,0)],coat,.0036)
		tube(elbow,Vector3(0,-.244,0),.068,.016,trim)
		if role==INSPECTOR:
			for k in 2:
				tube(elbow,Vector3(0,-.221+.013*k,0),.069,.005,GOLD)
		var wrist := hand(elbow,s)
		limbs.append([thigh,shin,upper,elbow,boot,wrist])
	for i in (8 if coat_tail<-.2 else 6):
		var y := .377-.084*i
		var z := .149+maxf(.068-y,0.)*.17
		ball(torso,Vector3(.009,y,z),Vector3(.019,.019,.01),GOLD if role!=QIN else trim)
		rod(torso,Vector3(-.013,y+.041,z-.002),Vector3(-.013,y-.043,z+.005),.002,trim)
	if role in [INSPECTOR,YAO]:
		var badge := mount(torso,Vector3(.124,.358,.124),.48)
		box(badge,Vector3.ZERO,Vector3(.075,.034,.011),GOLD,.004)
		box(badge,Vector3(0,0,.006),Vector3(.068,.027,.002),"40241c")
		for j in 3:
			box(badge,Vector3(0,.006*j-.006,.008),Vector3(.051 if j else .032,.002,.001),"efd599")
		var strap := mount(torso,Vector3(-.014,.274,.161))
		strap.rotation.z = -.52
		box(strap,Vector3.ZERO,Vector3(.039,.592,.015),trim,.007)
		frame(strap,Vector3(0,.029,.012),.049,.068,.005,.007,GOLD)
		var satchel := mount(torso,Vector3(.203,-.002,.12),.76)
		box(satchel,Vector3.ZERO,Vector3(.196,.171,.082),trim,.016)
		box(satchel,Vector3(0,.027,.041),Vector3(.193,.107,.012),"372525",.006)
		box(satchel,Vector3(0,-.018,.052),Vector3(.031,.041,.013),GOLD,.005)
	if role == LU:
		for s in [-1,1]:
			var lens := mount(neck,Vector3(.036*s,.014,.092),s*.19)
			for k in 24:
				var u := TAU*k/24.
				var v := u+TAU/24.
				rod(lens,Vector3(.028*cos(u),.021*sin(u),0),Vector3(.028*cos(v),.021*sin(v),0),.0015,GOLD)
			rod(lens,Vector3(.028*s,0,0),Vector3(.038*s,.002,-.099),.0015,GOLD)
		rod(neck,Vector3(-.011,.014,.096),Vector3(.011,.014,.096),.0016,GOLD)
	if role == QIN or role == DOUBLE:
		var scarf := mount(torso,Vector3(0,.548,0))
		scarf.rotation.z=.15
		tailor(scarf,"scarf",[Vector4(.056,.096,.124,.019),Vector4(.028,.142,.142,.024),Vector4(-.019,.147,.156,.027),Vector4(-.064,.111,.121,.031)],1 if role==QIN else 2,.004)
		var end := tailor(scarf,"fray",[Vector4(.0,.058,.023,.0),Vector4(-.17,.047,.018,.008),Vector4(-.36,.061,.019,.021)],1 if role==QIN else 2,.005)
		end.position=Vector3(-.054,-.028,.158)
	animator = AnimationPlayer.new()
	add_child(animator)
	var library := AnimationLibrary.new()
	animator.add_animation_library("",library)
	for gait in ["idle","walk","run"]:
		var motion := Animation.new()
		motion.length = 3.6 if gait=="idle" else (1.06 if gait=="walk" else .69)
		motion.loop_mode = Animation.LOOP_LINEAR
		library.add_animation(gait,motion)
	animator.play("idle")

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var walk := animator.current_animation=="walk"
	var sprint := animator.current_animation=="run"
	var stride := .0 if seated else (.84 if sprint else (.46 if walk else 0.))
	phase += delta*(9.1 if sprint else (5.94 if walk else 1.51))
	var t := phase
	var lean := .22 if sprint else (.08 if walk else .028)
	var odd := role in [INSPECTOR,DOUBLE]
	var breathe := .006*sin(t)
	spine.position = Vector3(.037*stride*cos(t),(.52 if seated else .924)+breathe-.051*stride*cos(2*t),0)
	torso.rotation = Vector3(lean+.018*cos(t),-.21*stride*sin(t),-.086*stride*cos(t))
	neck.rotation = Vector3(pitch-lean+.036*sin(t*.76),turn+.06*sin(t*.93),tilt+(-.15+.07*sin(t*.79) if odd else .025*cos(t)))
	for j in 2:
		var side := -1. if j==0 else 1.
		var lift := maxf(0.,-side*cos(t))*stride
		var swing := side*sin(t)*stride
		var limb: Array = limbs[j]
		limb[0].rotation.x = -1.42 if seated else swing-.27*lift
		limb[1].rotation.x = 1.5 if seated else lift*1.38
		limb[4].rotation.x = -.08 if seated else -swing-.83*lift
		limb[2].rotation = Vector3(-.52 if seated else -swing*.81-.049+.036*sin(t),0,side*.132)
		limb[3].rotation.x = -.83 if seated else -.19-stride*.6+.08*sin(t)
		limb[5].rotation.y = -side*(.15+.12*cos(t))
		if j==0 and reach>0.:
			limb[2].rotation.x = lerpf(limb[2].rotation.x,-1.6,reach)
			limb[3].rotation.x = -.19
			limb[5].rotation.x = .52*sin(t*.7)


