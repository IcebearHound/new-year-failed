extends "res://room/workshop.gd"
const Resident = preload("res://room/resident.gd")
var signals: Array[MeshInstance3D] = []
var lit := 0
var facade_lights: Array[MeshInstance3D] = []
var tower_marker: MeshInstance3D
var silhouette: Node3D
var balcony_figure: Node3D
var lamp_glows: Array[OmniLight3D] = []
var far_count := 0
var event_clock := 0.0
var last_beat: StringName
var firework: CPUParticles3D
var fracture := Node3D.new()
var last_seconds := 0
var ember: OmniLight3D
var afterglow := 0.0
var snow: CPUParticles3D


func _ready() -> void:
	name = "Courtyard"
	_build_blocks()
	silhouette = Resident.spawn(self,Vector3(13.8,-.7,-2.6),true,1.84,-PI/2)
	silhouette.hide()
	balcony_figure = Resident.spawn(self,Vector3(2.77,-.07,.56),true,1.86,-PI/2)
	balcony_figure.reach = 1.08
	balcony_figure.hide()
	_build_firework()
	_winter()

func _build_blocks() -> void:
	var far := QuadMesh.new()
	far.size = Vector2(104,52)
	var sky := part(self,Vector3(48,2.5,1),far,"ffffff")
	sky.rotation.y = -PI/2
	var skyline := ShaderMaterial.new()
	skyline.shader = preload("res://art/harbor.gdshader")
	skyline.set_shader_parameter("panorama",preload("res://art/river.png"))
	sky.material_override = skyline
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Terraced rooftops flank the river instead of blocking it.
	for side in [-1,1]:
		for i in 11:
			var x := 13.+2.72*i
			var h := -1.4 + 4.3*sin(i*2.6+side)
			var z: float = side*(7.+x*(.24+.12*absf(sin(i*6.1))))
			var root := mount(self,Vector3(x,h,z),-.12*i)
			box(root,Vector3(0,-7,0),Vector3(4,14,4),"283847")
			box(root,Vector3(0,0,0),Vector3(4.2,.17,4.2),"364956")
			box(root,Vector3(.6,.58,0),Vector3(2.15,1.1,2.63),"26333f")
			rod(root,Vector3(0,0,.6),Vector3(0,2.9,.6),.033,"steel")
			for j in 3:
				rod(root,Vector3(-.6,2.76-.2*j,.6),Vector3(.6,2.76-.2*j,.6),.015,"steel")
			for j in 5:
				_emissive_box(Vector3(x-2.06,h-.85-1.54*j,z-.81+j%2),Vector3(.065,.56,.86),Color("d89a61" if i%3 else "5c888e"))
			far_count += 1
	var block := mount(self,Vector3(16,-.75,-6.87),-PI/2)
	box(block,Vector3(0,-2.681,0),Vector3(10.5,12.8,2),JADE)
	for j in 5:
		var y := -7.6+j*2.45
		box(block,Vector3(0,y-.92,1.18),Vector3(10.91,.112,.84),"344550")
		for i in 6:
			var x := (i-2.5)*1.68
			box(block,Vector3(x,y,1.),Vector3(1.37,1.61,.17),"162032")
			var pane := box(block,Vector3(x,y,1.091),Vector3(1.23,1.477,.016),["+c27d3e","+814424","+7f9b97"][(i+j)%3])
			facade_lights.append(pane)
			box(block,Vector3(x,y,1.121),Vector3(.053,1.51,.041),BLACK)
			box(block,Vector3(x,y+.373,1.121),Vector3(1.3,.048,.041),BLACK)
			if i%2 == 1:
				box(block,Vector3(x+.38,y-.793,1.28),Vector3(.54,.355,.304),"6a716d",.03)
				rod(block,Vector3(x+.44,y-.793,1.41),Vector3(x+.44,y-.793,1.45),.139,"343c40")
	for i in 6:
		facade_lights.append(box(block,Vector3(-4+i*1.63,3.93,.82),Vector3(.28,.23,.13),"+fa5333"))
	box(block,Vector3(0,3.79,.2),Vector3(11,.21,2.61),"515461")
	tower_marker = box(block,Vector3(3.36,2.21,1.105),Vector3(1.18,1.44,.014),"+ff2a11")
	tower_marker.hide()
	for i in 3:
		var rail := mount(self,Vector3(8.45,-.094,.95+i*1.02),-PI/2)
		box(rail,Vector3(0,-2.75,0),Vector3(1.021,5.5,1.214),JADE)
		box(rail,Vector3(0,.014,0),Vector3(1.029,.079,1.39),"596361")
		rod(rail,Vector3(0,0,.41),Vector3(0,.664,.41),.022,BLACK)
		tube(rail,Vector3(0,.688,.41),.11,.09,GOLD)
		signals.append(ball(rail,Vector3(0,.848,.41),Vector3(.267,.305,.267),"501e16"))
		tube(rail,Vector3(0,1.017,.41),.12,.05,BLACK,.09)
	for j in 3:
		var last := Vector3(6+j*.36,3.78-j*.27,-8)
		for i in range(1,23):
			var t := i/22.
			var end := Vector3(6+j*.36,3.78-j*.27-1.1*sin(t*PI)+t*.31,-8.+t*18)
			rod(self,last,end,.009 if j!=0 else .019,"10161b")
			last = end
	var fill := OmniLight3D.new()
	fill.position = Vector3(10,4,-3.6)
	fill.light_color = Color("709ec4")
	fill.light_energy = 4.
	fill.omni_range = 13.
	add_child(fill)


func _emissive_box(at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var quad := BoxMesh.new()
	quad.size = size
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = color
	node.mesh = quad
	node.material_override = ink
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	add_child(node)
	return node


func _build_firework() -> void:
	firework = CPUParticles3D.new()
	firework.position = Vector3(13.1,4.66,1.21)
	firework.amount = 137
	firework.lifetime = 1.1
	firework.explosiveness = 0.96
	firework.one_shot = true
	firework.emitting = false
	firework.spread = 180.0
	firework.gravity = Vector3(0.0, -3.5, 0.0)
	firework.initial_velocity_min = 1.5
	firework.initial_velocity_max = 3.8
	var point := SphereMesh.new()
	point.radius = 0.026
	point.height = 0.052
	point.radial_segments = 4
	point.rings = 2
	var gold := StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.albedo_color = Color(4.0,1.47,0.45)
	point.material = gold
	firework.mesh = point
	add_child(firework)


func update_scene(delta: float, run: RefCounted, reduced: bool) -> void:
	var beat: StringName = run.active_beat
	event_clock += delta
	if beat != last_beat:
		event_clock = 0.0
		last_beat = beat
	var pattern := beat in [&"window_shape", &"across", &"last_voice"]
	var intrusion: bool = run.remaining_seconds() in [1, 2, 3, 4] and run.ending == &""
	var mode := floori(event_clock * 4.0) if pattern else -1
	for i in facade_lights.size():
		var light := facade_lights[i]
		light.visible = (i * 3) % 5 < 2
		if pattern:
			light.visible = (floori(i / 6.0) == posmod(mode, 7)) if not reduced else (i % 6 == 3)
	lit = floori(run.live_seconds/1.82)%3
	for i in 3:
		var active: bool = run.has(&"photo_back") and lit == i
		signals[i].material_override = finish("+fff7b9" if run.has(&"beacon") else ("+ff3712" if active else "ab7459"))
	tower_marker.visible = pattern or intrusion
	silhouette.visible = pattern and (event_clock >= 0.45 or reduced)
	silhouette.position.z = lerpf(-4.93,-2.53, clampf(event_clock * 0.32, 0.0, 1.0))
	balcony_figure.visible = intrusion
	var seconds: int = run.remaining_seconds()
	var rush := clampf((4.0-run.finale_end+run.elapsed)*0.36,0.0,1.0)
	balcony_figure.position.z = lerpf(0.64,0.385,rush)
	balcony_figure.position.x = lerpf(3.68,2.57,rush)
	balcony_figure.position.y = -0.08-0.08*rush
	fracture.visible = intrusion
	if intrusion:
		var visible_cracks := mini(fracture.get_child_count(),int(8+fracture.get_child_count()*rush))
		for i in fracture.get_child_count():
			fracture.get_child(i).visible = i<visible_cracks
		if seconds != last_seconds and seconds in [4,2,1]:
			afterglow = 0.33
	last_seconds = seconds
	afterglow = move_toward(afterglow,0,delta)
	ember.light_color = Color("#ff4421") if intrusion else Color("#ffac56")
	ember.light_energy = (0.29 if intrusion else 0.0) + (0.0 if reduced else afterglow*1.5)
	snow.emitting = run.curtain_open
	for light in lamp_glows:
		light.light_energy = 0.18 if run.blackout else 0.52
	if beat == &"warm_signal" and event_clock < delta * 1.05:
		firework.restart()
		firework.emitting = true


func celebrate() -> void:
	afterglow = 0.8
	firework.position = Vector3(7.38, 2.62, 0.62)
	firework.restart()
	firework.emitting = true

func _winter() -> void:
	ember = OmniLight3D.new()
	ember.position = Vector3(2.275,1.435,0.16)
	ember.light_energy = 0.0
	ember.omni_range = 3.6
	add_child(ember)
	snow = CPUParticles3D.new()
	snow.position = Vector3(5,4.0,0.0)
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(2.5,0.1,3.6)
	snow.amount = 270
	snow.lifetime = 6.0
	snow.preprocess = 4.0
	snow.gravity = Vector3(0,-0.58,0.17)
	snow.initial_velocity_min = 0.15
	snow.initial_velocity_max = 0.41
	snow.direction = Vector3.DOWN
	snow.scale_amount_min = 0.10
	snow.scale_amount_max = 0.28
	snow.mesh = firework.mesh.duplicate(true)
	snow.mesh.material.albedo_color = Color("#adb9c4")
	snow.emitting = false
	add_child(snow)
	add_child(fracture)
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	for arm in 10:
		var origin := Vector3(2.116,1.56,0.362)
		for step in 5:
			var angle := TAU*arm/10.0+rng.randf_range(-0.43,0.43)
			var end := origin+Vector3(0,cos(angle),sin(angle))*rng.randf_range(0.042,0.119)
			if end.z > 0.75 or end.y > 2.02 or end.y < 1.03:
				break
			var line := _emissive_box((origin+end)*0.5,Vector3(0.001,origin.distance_to(end),0.003 if step<2 else 0.0018),Color("#a5b6c6"))
			line.rotation.x = angle
			line.reparent(fracture,false)
			origin = end
	fracture.hide()

