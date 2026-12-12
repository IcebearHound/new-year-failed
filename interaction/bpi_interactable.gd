class_name BPI_Interactable
extends StaticBody3D
## Common contract for world props targeted by the player's interaction ray.


func can_interact(_player: CharacterBody3D) -> bool:
	return false


func get_interaction_text() -> String:
	return ""


func interact(_player: CharacterBody3D) -> void:
	pass


func on_focus_begin(_player: CharacterBody3D) -> void:
	pass


func on_focus_end(_player: CharacterBody3D) -> void:
	pass
