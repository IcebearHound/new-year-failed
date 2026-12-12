extends Node3D

const Models = preload("res://room/models.gd")
const SetDressing = preload("res://room/set_dressing.gd")
const City = preload("res://room/courtyard.gd")
const Phone = preload("res://props/handset.gd")
const Resident = preload("res://room/resident.gd")
const MirrorShader = preload("res://art/mirror.gdshader")
const RegularBroadcast = preload("res://art/broadcast_loop.png")
const BroadcastMouth = preload("res://art/broadcast_mouth.png")
const BroadcastFrames := 48
const BroadcastFps := 10.0
const Tile = preload("res://art/itch/lobby/01_StoneLobbyFloor6x1p6m.glb")
const Mailboxes = preload("res://art/itch/lobby/04_SixDialMailboxes.glb")
const Lift = preload("res://art/itch/lobby/08_ElevatorDoorFrame.glb")
const Umbrellas = preload("res://art/itch/lobby/11_LatticeUmbrellaStand.glb")
const Mat = preload("res://art/itch/lobby/14_RibbedLobbyMat.glb")
const Tube = preload("res://art/itch/lobby/15_BronzeTwinFluorescent.glb")
const LobbyWall = preload("res://art/itch/walls/kit_wall_plaster_dirty.glb")
const TvShader = preload("res://art/broadcast.gdshader")

var room: Node3D
var set_art: SetDressing
var courtyard: City
var handset: Phone
var echo_actor: Node3D
var trail: Array[Dictionary] = []
var framed := false
var ghost: Node3D
var reflection: Node3D
var reflection_ghost: Node3D
var reflection_head: Node3D
var reflection_scale := Vector3.ONE
var hallway_double: Node3D
var ghost_receiver: Node3D
var apparition: Node3D
var hall_view: SubViewport
var mirror_view: SubViewport
var camera_view: SubViewport
var hall_camera: Camera3D
var mirror_camera: Camera3D
var phone_camera: Camera3D
var tv_shader: ShaderMaterial
var tv_was_on := false
var since_off := 0.0
var lamp_on := true
var history: Array[Dictionary] = []
var next_capture := 0.0
var finale_played := false


func setup(target: Node3D) -> void:
	room = target
	set_art = SetDressing.new()
	add_child(set_art)
	set_art.setup(room)
	courtyard = City.new()
	add_child(courtyard)
	_build_hallway()
	_build_reflections()
	handset = Phone.new()
	room.player.camera.add_child(handset)
	handset.setup(set_art)
	apparition = _actor(self, Vector3(-0.64, 0.0, -1.27), 1)
	apparition.hide()
	echo_actor = _actor(self, Vector3.ZERO, 8)
	echo_actor.hide()
	ghost = _actor(self, Vector3(1.81, 0.0, 0.84), 1)
	ghost.hide()
	tv_shader = ShaderMaterial.new()
	tv_shader.shader = TvShader
	tv_shader.set_shader_parameter("broadcast", RegularBroadcast)
	tv_shader.set_shader_parameter("broadcast_mouth", BroadcastMouth)
	tv_shader.set_shader_parameter("hallway", hall_view.get_texture())
	set_art.tv.material_override = tv_shader


func _build_hallway() -> void:
	hall_view = _viewport(Vector2i(896, 512), true)
	var hall := Node3D.new()
	hall_view.add_child(hall)
	Models.fit(hall, Tile, Vector3(0.0, -0.055, -2.7), Vector3(2.04, 0.055, 6.27), PI / 2.0)
	Models.fit(hall, LobbyWall, Vector3(0.0, 2.77, -2.69), Vector3(2.09, 0.055, 6.26))
	for side in [-1, 1]:
		for span in 3:
			var wall := Models.fit(hall, LobbyWall, Vector3(side * 1.06, 0.0, -0.64 - 2.04 * span),
				Vector3(0.10, 2.78, 2.055), -side * PI / 2.0)
			Models.tint(wall, Color("#a2aaa5"))
	Models.fit(hall, LobbyWall, Vector3(0.0, 0.0, -5.81), Vector3(2.20, 2.78, 0.1))
	Models.fit(hall, Lift, Vector3(0.0, 0.0, -5.70), Vector3(1.61, 2.48, 0.16))
	for i in 3:
		Models.fit(hall, Mailboxes, Vector3(-0.996, 1.12, -1.29 - 0.78 * i), Vector3(0.13, 0.67, 0.73), PI / 2.0)
	Models.fit(hall, Umbrellas, Vector3(0.78, 0.0, -3.35), Vector3(0.28, 0.56, 0.28))
	Models.fit(hall, Mat, Vector3(0.0, -0.003, -3.37), Vector3(1.52, 0.025, 0.93))
	Models.fit(hall, Tube, Vector3(0.0, 2.68, -2.25), Vector3(0.25, 0.075, 1.09), PI / 2.0)
	hall_camera = _camera(hall_view, 77.0, 1)
	hall_camera.position = Vector3(0.0, 1.53, 0.35)
	hall_camera.rotation.x = -0.04
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color("#141a1b")
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color("#7c9290")
	sky.environment.ambient_light_energy = 0.40
	hall.add_child(sky)
	for i in 3:
		var light := OmniLight3D.new()
		light.position = Vector3(-0.4 + i * 0.61, 2.39, -1.1 - i * 1.1)
		light.light_color = Color("#c1d99e") if i != 2 else Color("#c17760")
		light.omni_range = 4.1
		light.light_energy = 0.76
		hall.add_child(light)
	hallway_double = _actor(hall, Vector3(0.0, 0.0, -1.34), 1)
	ghost_receiver = _actor(hall, Vector3(0.64, 0.0, -2.9), 1)
	hallway_double.hide()
	ghost_receiver.hide()


func _build_reflections() -> void:
	mirror_view = _viewport(Vector2i(365, 844), false)
	mirror_camera = _camera(mirror_view, 38.0, 1 | 2)
	mirror_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	var metal := ShaderMaterial.new()
	metal.shader = MirrorShader
	metal.set_shader_parameter("mirror_image", mirror_view.get_texture())
	set_art.mirror.material_override = metal
	reflection = Resident.spawn(self,Vector3.ZERO,false)
	reflection.name = "ResidentReflection"
	Models.mesh_layers(reflection, 2)
	reflection_scale = reflection.scale
	reflection_head = reflection
	reflection_ghost = _actor(self, Vector3(0.44, 0.0, 0.57), 2)
	camera_view = _viewport(Vector2i(448, 276), false)
	phone_camera = _camera(camera_view, 69.0, 1 | 8)
	phone_camera.near = 0.027
	reflection_ghost.hide()


func _actor(parent: Node3D, at: Vector3, layers: int) -> Node3D:
	var figure := Resident.spawn(parent,at)
	Models.mesh_layers(figure, layers)
	Models.clip(figure, "idle")
	return figure


func update_view(delta: float, game: Node) -> void:
	var run: RefCounted = game.run
	var beat: StringName = run.active_beat
	var is_peephole: bool = game.panel == &"peephole"
	var running: bool = (run.tv_on or run.final_flash) and not run.blackout
	var reduced: bool = game.settings.reduced
	var interference: bool = run.phase >= 2 or run.fired.has(&"tv_stare")
	if tv_was_on and not running and run.has(&"tv_off_reflection"):
		since_off = 2.3
	since_off = maxf(0.0, since_off - delta)
	tv_was_on = running
	set_art.tv.visible = running or since_off > 0.0
	set_art.tv_time.visible = running
	set_art.tv_status.visible = running
	set_art.tv_time.text = run.tv_text()
	set_art.tv_status.text = "▶ 0317   ·   预录" if run.phase >= 2 else ("● CAM 02   ·   楼道" if interference else "● 跨年直播")
	var mode := 0.0
	if not running:
		mode = 3.0
	elif run.tv_pattern == &"message":
		mode = 2.0
	elif run.has(&"double"):
		mode = 1.0
	tv_shader.set_shader_parameter("signal_mode", mode)
	tv_shader.set_shader_parameter("disturbance", (0.23 if reduced else 0.88) if beat in [&"tv_stare", &"tv_double", &"final_tv"] else 0.14)
	tv_shader.set_shader_parameter("show_hallway", interference)
	if running and not interference:
		tv_shader.set_shader_parameter("broadcast_frame", floori(run.tv_time * BroadcastFps) % BroadcastFrames)
	tv_shader.set_shader_parameter("mouth_pose", game.sound.tv_mouth_pose() if running and not interference else Vector2.ZERO)
	var render_hall: bool = (running and interference) or is_peephole
	hall_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if render_hall else SubViewport.UPDATE_DISABLED
	var eye_time: float = game.hall_seconds
	hallway_double.visible = (is_peephole and run.knock_time >= 0.0 and eye_time >= 2.15 and eye_time < 5.4) or (
		running and not is_peephole and run.has(&"double"))
	hallway_double.position = Vector3(0.0, 0.0, lerpf(-2.0, -0.52, clampf((eye_time - 2.15) * 1.51, 0.0, 1.0))) if is_peephole else Vector3(-0.28, 0.0, -2.1)
	Models.clip(hallway_double, "walk" if is_peephole and eye_time < 2.82 else "idle")
	ghost_receiver.visible = running and not is_peephole and run.has(&"double")
	ghost.visible = (beat == &"corner" or beat == &"blackout") and (not run.light_on or run.blackout)
	ghost.rotation.y = -0.11 + sin(run.live_seconds * 2.1) * 0.24
	set_art.draw(delta, run, game)
	courtyard.update_scene(delta, run, reduced)
	if run.ending in [&"true", &"together", &"river"] and not finale_played:
		finale_played = true
		courtyard.celebrate()
	if run.ending == &"":
		finale_played = false
	var light: OmniLight3D = room.get_node("CeilingLight")
	light.light_color = Color("#ffc38d").lerp(Color("#7792af"), run.phase * 0.30)
	var brightness := [.65,.43,.34,.20]
	var dip := 0.64 if beat == &"final_tv" and not reduced else 1.0
	light.light_energy = float(brightness[run.phase]) * dip if run.light_on and not run.blackout else 0.0
	set_art.spot.light_energy = 1.34 if running else 0.0
	set_art.desk_lamp.light_energy = .88 if lamp_on and not run.blackout else 0.0
	var room_ambient: WorldEnvironment = room.get_node("WorldEnvironment")
	room_ambient.environment.ambient_light_energy = 0.024 if run.blackout else 0.074
	handset.draw(delta, game, camera_view.get_texture())
	_update_mirror(game)
	next_capture += delta
	if next_capture >= 0.06:
		next_capture = 0.0
		_capture_devices(game)


func _capture_devices(game: Node) -> void:
	if game.panel != &"":
		return
	var r = game.run
	var actor = game.player
	var now: float = r.live_seconds
	if trail.is_empty() or now > trail[-1].time:
		trail.append({"time":now,"pos":actor.global_position,"yaw":actor.rotation.y,"walk":actor.moving})
	while trail.size() > 1 and trail[1].time <= now-7.0:
		trail.pop_front()
	var sample: Dictionary = trail.front()
	var delta: Vector3 = sample.pos-actor.global_position
	var on_camera: bool = game.phone_raised and game.phone_camera_on and not r.call_pending
	echo_actor.visible = on_camera and r.has(&"double") and not r.has(&"echo_saved") and delta.length()>0.55
	framed = false
	if echo_actor.visible:
		echo_actor.position = sample.pos
		echo_actor.rotation.y = PI+float(sample.yaw)
		Models.clip(echo_actor,"walk" if sample.walk else "idle")
		var ray: Vector3 = sample.pos+Vector3.UP*1.47-actor.camera.global_position
		framed = ray.normalized().dot(-actor.camera.global_basis.z)>0.935
	if on_camera:
		phone_camera.global_transform = game.player.camera.global_transform
		camera_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func _update_mirror(game: Node) -> void:
	var player = game.player
	var run = game.run
	var stamp := Time.get_ticks_msec() / 1000.0
	history.append({"at": stamp, "position": player.global_position, "yaw": player.rotation.y,
		"pitch": player.camera.rotation.x, "crouching": player.crouching,
		"gait": "Run" if player.moving and player.sprinting else ("Walk" if player.moving else "Idle")})
	while history.size() > 1 and history[1].at < stamp - 0.51:
		history.pop_front()
	if not game.player_near_mirror() or game.panel in [&"main", &"settings", &"gallery"]:
		return
	var interrupted: bool = run.phase > 0 and (run.active_beat == &"mirror_delay" or (
		run.has(&"mirror_test") and not run.has(&"mirror_ok")))
	var sample: Dictionary = history[0] if interrupted else history[-1]
	reflection.global_position = sample.position
	reflection.rotation.y = PI + float(sample.yaw)
	reflection.scale = reflection_scale * Vector3(1.0, 0.72 if sample.crouching else 1.0, 1.0)
	reflection_head.pitch = -float(sample.pitch)
	Models.clip(reflection, sample.gait)
	var show_ghost: bool = (run.phase > 0 and (run.active_beat == &"mirror_point" or (
		run.has(&"mirror_overstayed") and not run.has(&"mirror_ok")))) or run.ending == &"normal"
	var eye: Vector3 = player.camera.global_position
	_project_mirror(eye)
	if show_ghost and not reflection_ghost.visible:
		var pane := set_art.mirror
		var side := -1.0 if eye.x >= pane.global_position.x else 1.0
		var edge := pane.to_global(Vector3(side * 0.115, 0.0, 0.0))
		var apparition_offset := 0.54 / maxf(eye.z - pane.global_position.z, 0.18)
		var at := edge.lerp(mirror_camera.global_position, -1.0 - apparition_offset)
		reflection_ghost.global_position = Vector3(clampf(at.x, -1.63, 1.63), 0.0, at.z)
		reflection_ghost.rotation.y = PI + atan2(at.x - eye.x, at.z - eye.z)
	reflection_ghost.visible = show_ghost
	reflection.reach = 1.0 if run.active_beat == &"mirror_point" else 0.0


func _project_mirror(eye: Vector3) -> void:
	var pane := set_art.mirror
	var normal := pane.global_basis.z.normalized()
	var distance := (eye - pane.global_position).dot(normal)
	if distance < 0.045:
		return
	# The reflected eye looks through the glass. The near plane clips the wall behind it.
	var reflected_eye := eye - normal * 2.0 * distance
	mirror_camera.look_at_from_position(reflected_eye, reflected_eye + normal, pane.global_basis.y.normalized())
	var center := mirror_camera.to_local(pane.global_position)
	var near := distance + 0.008
	var ratio := near / distance
	var height := (pane.mesh as QuadMesh).size.y * pane.global_basis.y.length()
	mirror_camera.set_frustum(height * ratio, Vector2(center.x, center.y) * ratio, near, 85.0)
	mirror_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func hall_texture() -> Texture2D:
	return hall_view.get_texture()


func _viewport(size: Vector2i, own: bool) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.own_world_3d = own
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	return viewport


func _camera(viewport: SubViewport, field: float, mask: int) -> Camera3D:
	var camera := Camera3D.new()
	camera.fov = field
	camera.cull_mask = mask
	camera.near = 0.025
	camera.far = 85.0
	viewport.add_child(camera)
	camera.current = true
	return camera
