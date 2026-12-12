extends Node3D

const Models = preload("res://room/models.gd")
const SetDressing = preload("res://room/set_dressing.gd")
const Resident = preload("res://room/resident.gd")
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
var hallway_double: Node3D
var ghost_receiver: Node3D
var hall_view: SubViewport
var hall_camera: Camera3D
var tv_shader: ShaderMaterial
var tv_was_on := false
var since_off := 0.0


func setup(target: Node3D) -> void:
	room = target
	set_art = SetDressing.new()
	add_child(set_art)
	set_art.setup(room)
	_build_hallway()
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
	set_art.draw(delta,run,game)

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
