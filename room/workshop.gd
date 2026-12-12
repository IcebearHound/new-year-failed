extends Node3D

# Units in metres. Keep meshes shared across repeated hardware and millwork.
static var forms := {}
static var finishes := {}

const OAK = "wood"
const DARK = "ebony"
const JADE = "patina"
const IVORY = "lime"
const BROCADE = "silk"
const GOLD = "brass"
const BLACK = "191c20"

static func finish(key: String) -> Material:
	if finishes.has(key):
		return finishes[key]
	var library := {
		"wood":[0,"dfa27a",1.1,.28],"ebony":[0,"876766",1.3,.23],"lime":[1,"e3ece8",.62,.69],
		"patina":[2,"aecaca",1.1,.34],"silk":[3,"edb9a3",1.7,.61],"rug":[3,"a69481",2.6,.74],
		"floor":[0,"c0987c",.84,.17],"tile":[1,"818e94",1.5,.13],"hall":[1,"abb8b4",.88,.77],
		"lacquer":[0,"fc6661",1.28,.23],"paper":[1,"fff1d8",3.4,.62]
	}
	if library.has(key):
		var spec: Array = library[key]
		var surface := ShaderMaterial.new()
		surface.shader = preload("res://art/patina.gdshader")
		surface.set_shader_parameter("atlas",preload("res://art/surfaces.png"))
		surface.set_shader_parameter("kind",spec[0])
		surface.set_shader_parameter("dye",Color(spec[1]))
		surface.set_shader_parameter("frequency",spec[2])
		surface.set_shader_parameter("polish",spec[3])
		finishes[key] = surface
		return surface
	var mat := StandardMaterial3D.new()
	if key == GOLD or key == "steel":
		mat.albedo_color = Color("ebae60" if key == GOLD else "b1bebd")
		mat.roughness = .26
		mat.metallic = .66
	elif key.begins_with("+"):
		mat.albedo_color = Color(key.substr(1))
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = 3.1
	else:
		mat.albedo_color = Color(key)
		mat.roughness = .52
	finishes[key] = mat
	return mat

func mount(p: Node3D, at: Vector3, yaw := 0.) -> Node3D:
	var node := Node3D.new()
	p.add_child(node)
	node.position = at
	node.rotation.y = yaw
	return node

func part(p: Node3D, at: Vector3, mesh: Mesh, key: String) -> MeshInstance3D:
	var body := MeshInstance3D.new()
	body.mesh = mesh
	body.position = at
	body.material_override = finish(key)
	if key.begins_with("+"):
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(body)
	return body

func box(p: Node3D, at: Vector3, dims: Vector3, key: String, fillet := 0.) -> MeshInstance3D:
	var id := Vector4(dims.x,dims.y,dims.z,fillet)
	if not forms.has(id):
		if fillet == 0.:
			var shape := BoxMesh.new()
			shape.size = dims
			forms[id] = shape
		else:
			forms[id] = bevel(dims,fillet)
	return part(p,at,forms[id],key)

static func bevel(size: Vector3, radius: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := size*.5
	var core := half-Vector3.ONE*minf(radius,half[half.min_axis_index()]*.98)
	for axis in 3:
		var u := (axis+1)%3
		var v := (axis+2)%3
		for side in [-1,1]:
			var origin := axis*32+(16 if side==1 else 0)
			for j in 4:
				for i in 4:
					var a := Vector3.ZERO
					a[axis] = side*half[axis]
					a[u] = [-half[u],-core[u],core[u],half[u]][i]
					a[v] = [-half[v],-core[v],core[v],half[v]][j]
					var foot := a.clamp(-core,core)
					var normal := (a-foot).normalized()
					st.set_normal(normal)
					st.set_uv(Vector2(.5+a[u]/size[u],.5-a[v]/size[v]))
					st.add_vertex(foot+normal*(half.x-core.x))
					if i<3 and j<3:
						for k in ([0,4,1,1,4,5] if side==1 else [0,1,4,1,5,4]):
							st.add_index(origin+j*4+i+k)
	return st.commit()

func tube(p: Node3D, at: Vector3, radius: float, height: float, key: String, top := -1.) -> MeshInstance3D:
	var id := Vector3(radius,height,top)
	if not forms.has(id):
		var mesh := CylinderMesh.new()
		mesh.radial_segments = 24
		mesh.rings = 1
		mesh.height = height
		mesh.bottom_radius = radius
		mesh.top_radius = radius if top<0 else top
		forms[id] = mesh
	return part(p,at,forms[id],key)

func rod(p: Node3D, a: Vector3, b: Vector3, radius: float, key: String) -> MeshInstance3D:
	var line := tube(p,(a+b)*.5,radius,a.distance_to(b),key)
	line.quaternion = Quaternion(Vector3.UP,a.direction_to(b))
	return line

func ball(p: Node3D, at: Vector3, dims: Vector3, key: String) -> MeshInstance3D:
	if not forms.has("sphere"):
		var mesh := SphereMesh.new()
		mesh.radial_segments = 20
		mesh.rings = 12
		forms.sphere = mesh
	var body := part(p,at,forms.sphere,key)
	body.scale = dims
	return body

func print_photo(p: Node3D, at: Vector3, side: float, tile: int) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE*side
	var face := part(p,at,mesh,"ffffff")
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = preload("res://art/portraits.png")
	mat.uv1_scale = Vector3(.488,.488,1)
	mat.uv1_offset = Vector3(.006+.5*(tile%2),.006+.5*floorf(tile/2.),0)
	mat.roughness = .33
	face.material_override = mat
	return face

func frame(p: Node3D, at: Vector3, w: float, h: float, thick: float, depth: float, key: String) -> void:
	for signum in [-1,1]:
		box(p,at+Vector3(signum*(w-thick)*.5,0,0),Vector3(thick,h,depth),key,.004)
		box(p,at+Vector3(0,signum*(h-thick)*.5,0),Vector3(w-2*thick,thick,depth),key,.004)

func entrance(p: Node3D, at: Vector3, yaw: float) -> Node3D:
	var root := mount(p,at,yaw)
	frame(root,Vector3(0,1.09,0),1.01,2.23,.055,.12,DARK)
	frame(root,Vector3(0,1.09,.063),.937,2.13,.009,.009,GOLD)
	var pivot := mount(root,Vector3(-.45,0,0))
	var leaf := mount(pivot,Vector3(.45,0,.003))
	box(leaf,Vector3(0,1.05,0),Vector3(.898,2.096,.071),OAK,.009)
	for y in [.46,1.53]:
		var h := .72 if y<1 else .9
		frame(leaf,Vector3(0,y,.037),.692,h,.037,.026,DARK)
		frame(leaf,Vector3(0,y,.052),.653,h-.035,.006,.008,GOLD)
		box(leaf,Vector3(0,y,.04),Vector3(.59,h-.1,.023),OAK,.011)
	for y in [.27,1.08,1.87]:
		tube(leaf,Vector3(-.447,y,.04),.012,.132,GOLD)
	for z in [.045,.063]:
		rod(leaf,Vector3(0,1.55,z),Vector3(0,1.55,z+.021),.036 if z<.05 else .022,GOLD if z<.05 else BLACK)
	ball(leaf,Vector3(0,1.55,.083),Vector3(.022,.022,.012),"steel")
	box(leaf,Vector3(-.366,1.034,.05),Vector3(.074,.228,.034),GOLD,.014)
	rod(leaf,Vector3(-.366,1.08,.051),Vector3(-.366,1.08,.109),.028,GOLD)
	rod(leaf,Vector3(-.37,1.08,.109),Vector3(-.218,1.08,.109),.016,GOLD)
	box(leaf,Vector3(-.365,.988,.069),Vector3(.009,.021,.004),BLACK)
	return pivot
