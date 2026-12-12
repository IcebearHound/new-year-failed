extends SkeletonModifier3D

var pitch := 0.0
var head := -1


func _process_modification_with_delta(_delta: float) -> void:
	var rig := get_skeleton()
	if rig == null or head < 0:
		return
	var rotation := rig.get_bone_pose_rotation(head)
	rig.set_bone_pose_rotation(head, rotation * Quaternion(Vector3.RIGHT, pitch))
