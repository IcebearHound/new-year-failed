extends "res://interaction/bpi_interactable.gd"

@export var powered_screen: Material
@onready var screen: MeshInstance3D = $Screen

var is_on: bool = false
var game: Node


func can_interact(_player: CharacterBody3D) -> bool:
	return game == null or not game.prop_prompt(&"tv").is_empty()


func get_interaction_text() -> String:
	if game != null:
		return game.prop_prompt(&"tv")
	return "关闭电视" if is_on else "打开电视"


func interact(_player: CharacterBody3D) -> void:
	if game != null:
		game.use_prop(&"tv")
		return
	is_on = not is_on
	screen.material_override = powered_screen if is_on else null
