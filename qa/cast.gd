extends SceneTree
const Resident = preload("res://room/resident.gd")
func _initialize():
	call_deferred("shoot")
func shoot():
	var stage := Node3D.new()
	root.add_child(stage)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.fov = 39.
	var light := OmniLight3D.new()
	light.position=Vector3(-1.6,2.6,1.6)
	light.light_color=Color("ccedff")
	light.light_energy=4
	light.omni_range=7.
	light.shadow_enabled=true
	stage.add_child(light)
	var rim := OmniLight3D.new()
	rim.position=Vector3(1.8,2.,-.6)
	rim.light_color=Color("ff7455")
	rim.light_energy=3.
	rim.omni_range=6.
	stage.add_child(rim)
	var env := Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("101b21")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("cbeaed")
	env.ambient_light_energy=.32
	camera.environment=env
	for i in 5:
		var p = Resident.spawn(stage,Vector3((i-2)*.69,0,0),true,1.77,(2-i)*.21,[2,0,4,1,3][i])
		p.set_process(false)
		p._process(.01)
	camera.position=Vector3(0,.99,2.93)
	await shot("cast")
	for i in [0,-1,1]:
		camera.position=Vector3(i*.69,1.593,.513)
		await shot("face"+str(i))
	quit()
func shot(id):
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../qa5/"+id+".png"))

