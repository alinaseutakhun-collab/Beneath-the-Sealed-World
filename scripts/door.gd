extends Area2D

@export var target: Node2D
@export_file("*.tscn") var scene_path := ""

func _ready() -> void:
	print("Дверь готова: ", name, " | target = ", target)
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	print("В дверь вошёл: ", body.name)
	if not body is CharacterBody2D:
		return
	var tr := get_tree().current_scene.get_node_or_null("Transition")
	if tr == null:
		push_error("В сцене нет узла Transition")
		return
	if scene_path != "":
		tr.change_scene(scene_path)
	elif target:
		tr.teleport(body, target.global_position)
	else:
		push_error("У двери не задан Target")
