extends "res://room/workshop.gd"

const Models = preload("res://room/models.gd")


var display: SubViewport
var screen: MeshInstance3D
var status: Label
var caller: Label
var detail: Label
var camera_image: TextureRect
var screen_panel: ColorRect
var useful := Vector3(0.272, -0.251, -0.442)
var label_position := Vector3(0.0, 0.032, 0.032)


func setup(stage: Node3D) -> void:
	# Keep the first-person model inside the player capsule even against a wall.
	scale = Vector3.ONE*.29
	position = (useful + Vector3.DOWN * 0.32)*scale.x
	rotation = Vector3(-0.12, -0.28, -0.077)
	# Candybar with a brushed steel lip and backlit numeric keypad.
	var keycap := "2b3538"
	box(self,Vector3(0,.113,0),Vector3(.157,.278,.055),"24282b",.026)
	box(self,Vector3(0,.113,.011),Vector3(.156,.271,.038),"steel",.018)
	box(self,Vector3(0,.114,.019),Vector3(.151,.265,.031),JADE,.015)
	box(self,Vector3(0,.163,.031),Vector3(.139,.139,.014),BLACK,.007)
	for j in 7:
		box(self,Vector3((j-3)*.008,.219,.039),Vector3(.004,.008,.003),keycap,.001)
	tube(self,Vector3(.055,.254,-.006),.009,.06,BLACK,.007)
	tube(self,Vector3(.055,.283,-.006),.0075,.004,GOLD)
	for s in [-1,1]:
		box(self,Vector3(.05*s,.078,.035),Vector3(.042,.025,.011),keycap,.005)
		box(self,Vector3(.05*s,.079,.041),Vector3(.025,.004,.003),"+5ade72" if s<0 else "+ed3626",.001)
	rod(self,Vector3(0,.076,.031),Vector3(0,.076,.043),.021,"steel")
	rod(self,Vector3(0,.076,.043),Vector3(0,.076,.046),.015,keycap)
	for i in 12:
		var at := Vector3((i%3-1)*.044,.049-.019*floorf(i/3.),.036)
		box(self,at,Vector3(.038,.016,.009),keycap,.004)
		var label: Label3D = stage.face_text(self,at+Vector3(0,0,.0057),"123456789*0#"[i],.000346,Color("d6dfd3"))
		label.layers = 4
		label.outline_size = 0
	var brand: Label3D = stage.face_text(self,Vector3(0,.109,.039),"J I A N G   S H E N G",.000234,Color("cfb686"))
	brand.layers = 4
	brand.outline_size = 0
	# Wrist behind the handset. Fingers wrap around the left edge.
	var skin := "bf8466"
	ball(self,Vector3(.027,.035,-.039),Vector3(.177,.201,.072),skin)
	for i in 3:
		var y := .103-i*.039
		rod(self,Vector3(-.039,y+.009,-.04),Vector3(-.087,y,-.007),.016,skin)
		ball(self,Vector3(-.086,y,.004),Vector3(.033,.032,.063),skin)
		ball(self,Vector3(-.085,y,.029),Vector3(.025,.025,.011),"d89f80")
	ball(self,Vector3(.089,.018,.004),Vector3(.067,.172,.065),skin).rotation.z = -.09
	ball(self,Vector3(.082,.066,.041),Vector3(.046,.087,.045),skin).rotation.z = .39
	ball(self,Vector3(.076,.084,.062),Vector3(.023,.031,.008),"ce9279").rotation.z = .39
	rod(self,Vector3(.064,-.039,-.048),Vector3(.132,-.195,.053),.076,"253932")
	tube(self,Vector3(.066,-.054,-.039),.078,.057,"492127").rotation = Vector3(-.49,0,.45)
	Models.mesh_layers(self,4)

	display = SubViewport.new()
	display.size = Vector2i(336, 196)
	display.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(display)
	screen_panel = ColorRect.new()
	screen_panel.color = Color("#1b2e2b")
	screen_panel.size = Vector2(336, 196)
	display.add_child(screen_panel)
	status = print_line("0317", 29, Vector2(14, 9), Color("#abd9a9"))
	caller = print_line("", 33, Vector2(14, 54), Color("#e8f0d9"))
	detail = print_line("", 25, Vector2(14, 113), Color("#c1d3ab"))
	camera_image = TextureRect.new()
	camera_image.position = Vector2(4, 4)
	camera_image.size = Vector2(328, 188)
	camera_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	camera_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	camera_image.hide()
	display.add_child(camera_image)
	screen = stage.quad(self, Vector3(0,.163,.039), Vector2(0.122, 0.082))
	screen.layers = 4
	var pixels := StandardMaterial3D.new()
	pixels.albedo_texture = display.get_texture()
	pixels.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pixels.no_depth_test = false
	screen.material_override = pixels
	hide()


func draw(delta: float, game: Node, feed: Texture2D) -> void:
	var lifted: bool = game.phone_raised and game.panel == &""
	var target := useful if lifted else useful + Vector3.DOWN * 0.36
	if lifted and game.phone_camera_on and not game.run.call_pending:
		target = Vector3(.216,-.198,-.358)
	if lifted and game.player.moving and not game.settings.reduced:
		target.y += sin(game.run.live_seconds*9.4)*.004
	target *= scale.x
	position = position.lerp(target, minf(delta * 12.0, 1.0))
	visible = lifted or position.distance_to(target) > 0.006
	display.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if visible else SubViewport.UPDATE_DISABLED
	if not visible:
		return
	var run: RefCounted = game.run
	camera_image.visible = game.phone_camera_on and not run.call_pending
	camera_image.texture = feed
	status.text = run.clock_text(false) + "   ▂▃▅"
	if run.call_pending:
		caller.text = "来电  0317"
		detail.text = "左键接起  右键挂断"
	elif game.voicemail_playing > 0.0:
		caller.text = "▶  语音留言"
		detail.text = "阿遥   ·   0317"
	else:
		caller.text = "1 条语音" if not run.has(&"heard_voicemail") else "录音  0317"
		detail.text = "左键播放  C 录像"


func print_line(words: String, font_size: int, at: Vector2, hue: Color) -> Label:
	var line := Label.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei"])
	line.add_theme_font_override("font", font)
	line.add_theme_font_size_override("font_size", font_size)
	line.add_theme_color_override("font_color", hue)
	line.text = words
	line.position = at
	display.add_child(line)
	return line
