extends RefCounted


static func fit(parent: Node3D, scene: PackedScene, center: Vector3, size: Vector3, yaw := 0.0, pitch := 0.0) -> Node3D:
	var mount := Node3D.new()
	parent.add_child(mount)
	mount.position = center
	var pivot := Node3D.new()
	mount.add_child(pivot)
	pivot.rotation = Vector3(pitch, yaw, 0.0)
	pivot.add_child(scene.instantiate())
	resize(mount, pivot, size)
	return mount


static func resize(mount: Node3D, pivot: Node3D, size: Vector3) -> void:
	var area := AABB()
	var measured := false
	for child in pivot.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if not mesh.visible or mesh.mesh == null:
			continue
		var local := mount.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		area = area.merge(local) if measured else local
		measured = true
	if not measured:
		return
	pivot.position -= Vector3(area.get_center().x, area.position.y, area.get_center().z)
	var scale_factor := size / Vector3(maxf(area.size.x, 0.005), maxf(area.size.y, 0.005), maxf(area.size.z, 0.005))
	if size.x == 0.0 and size.z == 0.0:
		scale_factor = Vector3.ONE * scale_factor.y
	mount.scale = scale_factor


static func mesh_layers(root: Node3D, layers: int) -> void:
	for item in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := item as MeshInstance3D
		mesh.layers = layers
		if layers != 1:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func tint(root: Node3D, color: Color) -> void:
	for item in root.find_children("*", "MeshInstance3D", true, false):
		var node := item as MeshInstance3D
		for slot in node.mesh.get_surface_count():
			var original := node.get_active_material(slot) as StandardMaterial3D
			if original == null:
				continue
			var mat := original.duplicate() as StandardMaterial3D
			mat.albedo_color *= color
			node.set_surface_override_material(slot, mat)


static func clip(root: Node3D, name: String, loop := true) -> void:
	var animator := root.find_children("*", "AnimationPlayer", true, false).front() as AnimationPlayer
	if animator == null:
		return
	for id in animator.get_animation_list():
		if String(id).to_lower().ends_with(name.to_lower()):
			if animator.current_animation == id:
				return
			if loop:
				animator.get_animation(id).loop_mode = Animation.LOOP_LINEAR
			animator.play(id, 0.13)
			return
