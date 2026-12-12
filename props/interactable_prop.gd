extends "res://interaction/bpi_interactable.gd"

var action: StringName
var game: Node


func can_interact(_player: CharacterBody3D) -> bool:
	return is_instance_valid(game) and not game.prop_prompt(action).is_empty()


func get_interaction_text() -> String:
	return game.prop_prompt(action)


func interact(_player: CharacterBody3D) -> void:
	game.use_prop(action)
