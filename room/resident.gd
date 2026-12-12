extends "res://room/workshop.gd"

# The face is projected onto a sculpted skull. The same UVs line up both exposures.
static var heads := {}
var neck: Node3D
var torso: Node3D
var spine: Node3D
var limbs := []
var haunted := false
var pitch := 0.
var reach := 0.

static func spawn(parent: Node3D, at: Vector3, shadow := true, height := 1.77, yaw := 0.) -> Node3D:
	var body = new()
	parent.add_child(body)
	body.position = at
	body.rotation.y = yaw
	body.scale = Vector3.ONE * height/1.77
	body.build(shadow)
	return body

func skull() -> ArrayMesh:
	if heads.has(haunted):
		return heads[haunted]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 65:
		var v := float(j)/64.
		var y := .133-.265*v
		var cut := clampf((v-.62)*2.56,0.,1.)
		var base := sqrt(maxf(.0001,1.-pow(absf(v*2.-1.),2.7)))
		for i in 81:
			var angle := (i/80.-.5)*TAU
			var x := sin(angle)*.091*base*(1.-.19*cut)
			var front := cos(angle)
			var z := (.105*front*base + .036*cut)
			var u := .51+x/.328
			var h := .367-y/.338
			if front>0.:
				var nose := exp(-pow(x/.014,2.)-pow((y+.022)/.018,2.))*.024
				nose += exp(-pow(x/.011,2.)-pow((y-.002)/.035,2.))*.012
				var socket := exp(-pow((absf(x)-.033)/.021,2.)-pow(y/.014,2.))
				z += nose-.009*socket+.007*exp(-pow((y+.052)/.011,2.))
			else:
				h = .05
			st.set_uv(Vector2(.5*u+(.5 if haunted else 0.),.5*maxf(.01,h)))
			st.add_vertex(Vector3(x,y,z))
			if i<80 and j<64:
				for k in [0,1,81,1,82,81]:
					st.add_index(j*81+i+k)
	st.generate_normals()
	var mesh := st.commit()
	heads[haunted] = mesh
	return mesh

func build(shadow: bool) -> void:
	haunted = shadow
	spine = mount(self,Vector3(0,.906,0))
	torso = mount(spine,Vector3.ZERO)
	var coat := "1b2828" if haunted else "3e5047"
	var skin := "60584a" if haunted else "c28a72"
	var knit := "471d20" if haunted else "79262c"
	var pants := "22252c"
	var hood := "10181b" if haunted else "293633"
	# Padded jacket, open collar, placket and hip pockets.
	box(torso,Vector3(0,.252,0),Vector3(.435,.65,.277),coat,.131)
	box(torso,Vector3(0,.061,.001),Vector3(.431,.214,.284),coat,.096)
	ball(torso,Vector3(0,.475,-.128),Vector3(.47,.301,.234),hood)
	ball(torso,Vector3(0,.513,.052),Vector3(.258,.192,.202),knit)
	tube(torso,Vector3(0,.572,.005),.081,.146,knit,.071)
	tube(torso,Vector3(0,.63,.018),.057,.14,skin)
	box(torso,Vector3(0,.171,.141),Vector3(.032,.42,.011),hood,.005)
	box(torso,Vector3(0,.171,.148),Vector3(.005,.42,.004),"steel")
	for j in 4:
		ball(torso,Vector3(.012,.028+.1*j,.148),Vector3.ONE*.009,GOLD)
	for s in [-1,1]:
		box(torso,Vector3(s*.09,.469,.133),Vector3(.071,.275,.065),coat,.03).rotation.z = -.56*s
		box(torso,Vector3(s*.146,.126,.12),Vector3(.035,.167,.031),hood,.011).rotation.z = -.44*s
		rod(torso,Vector3(.115*s,.516,.162),Vector3(.103*s,.335,.166),.003,"847966")
		tube(torso,Vector3(.103*s,.339,.166),.005,.023,GOLD)
	neck = mount(torso,Vector3(0,.694,.053))
	var face := part(neck,Vector3.ZERO,skull(),skin)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = preload("res://art/portraits.png")
	mat.roughness = .73
	mat.emission_enabled = true
	mat.emission_texture = mat.albedo_texture
	mat.emission_energy_multiplier = .32 if haunted else .19
	face.material_override = mat
	ball(neck,Vector3(0,.058,-.037),Vector3(.213,.169,.202),"131316")
	for i in 23:
		var lock := mount(neck,Vector3(0,.059,-.009),i*2.4)
		ball(lock,Vector3(0,-.004,.089),Vector3(.036,.091+.024*sin(i*1.4),.025),"181618").rotation.z = sin(i)*.52
	for s in [-1,1]:
		ball(neck,Vector3(.087*s,-.015,-.002),Vector3(.021,.057,.038),skin)
		if haunted:
			ball(neck,Vector3(.034*s,.001,.093),Vector3.ONE*.0038,"+fff9cf")
		var thigh := mount(spine,Vector3(s*.107,0,0))
		var shin := mount(thigh,Vector3(0,-.418,.012))
		var upper := mount(torso,Vector3(s*.201,.45,0))
		var elbow := mount(upper,Vector3(s*.025,-.305,-.02))
		limbs.append([thigh,shin,upper,elbow])
		box(thigh,Vector3(0,-.198,0),Vector3(.197,.524,.225),pants,.096)
		box(shin,Vector3(0,-.177,0),Vector3(.158,.448,.174),pants,.076)
		box(shin,Vector3(0,-.418,.034),Vector3(.139,.123,.279),"201e1b",.052)
		box(shin,Vector3(0,-.468,.034),Vector3(.143,.039,.28),"141517",.018)
		box(upper,Vector3(.013*s,-.119,0),Vector3(.161,.428,.193),coat,.077).rotation.z = s*.079
		var length := .369 if haunted else .275
		box(elbow,Vector3(0,-length*.45,0),Vector3(.139,length+.105,.153),coat,.068)
		tube(elbow,Vector3(0,-length,0),.061,.064,hood,.069)
		ball(elbow,Vector3(0,-length-.072,0),Vector3(.067,.133,.091),skin)
		for j in 5:
			var finger := mount(elbow,Vector3(0,-length-.103,.022*j-.044))
			var tip := .074+.012*sin(j*.9)+(.033 if haunted else 0.)
			rod(finger,Vector3.ZERO,Vector3(-.014*s,-tip,0),.009,skin)
			finger.rotation.x = -.13*j
	var animator := AnimationPlayer.new()
	add_child(animator)
	var bank := AnimationLibrary.new()
	animator.add_animation_library("",bank)
	for gait in ["idle","walk","run"]:
		var anim := Animation.new()
		anim.length = 3.6 if gait=="idle" else (1.08 if gait=="walk" else .67)
		anim.loop_mode = Animation.LOOP_LINEAR
		var stride := 0.0 if gait=="idle" else (.47 if gait=="walk" else .81)
		for i in 2:
			for j in 4:
				var track := anim.add_track(Animation.TYPE_ROTATION_3D)
				anim.track_set_path(track,get_path_to(limbs[i][j]))
				for step in 17:
					var t := step*TAU/16.+i*PI
					var turn: float = [sin(t)*stride,maxf(0.,-cos(t))*stride*1.41,-sin(t)*stride*.83+.03*sin(t),-.17-stride*.58][j]
					anim.rotation_track_insert_key(track,step*anim.length/16.,Quaternion(Vector3.RIGHT,turn))
		var bounce := anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_path(bounce,get_path_to(spine))
		for step in 17:
			var t := step*TAU/16.
			anim.position_track_insert_key(bounce,step*anim.length/16.,Vector3(.022*stride*sin(t),.906+(.005 if stride==0 else stride*.034)*cos(t*(1 if stride==0 else 2)),0))
		bank.add_animation(gait,anim)
	animator.play("idle")

func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var sec := Time.get_ticks_msec()*.001
	neck.rotation = Vector3(pitch+(.12 if haunted else 0.),.046*sin(sec*1.5),-.227+.04*sin(sec*1.6) if haunted else 0.)
	torso.rotation.x = .07 if haunted else .019
	if reach>0:
		limbs[0][2].rotation.x = -reach*1.47

