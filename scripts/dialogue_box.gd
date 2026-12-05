extends CanvasLayer

signal finished
signal action(action_name)

const DIALOGUES_PATH := "res://dialogues/dialogues.json"
const PORTRAITS_DIR := "res://assets/portraits/"
const CHARS_PER_SECOND := 40.0

var data: Dictionary = {}
var current_id: String = ""
var current_node: Dictionary = {}
var active := false
var typing := false
var pending_actions: Array = []
var tween: Tween

@onready var portrait: TextureRect = $Portrait
@onready var panel: PanelContainer = $Panel
@onready var name_label: Label = $Panel/VBox/NameLabel
@onready var text_label: Label = $Panel/VBox/TextLabel
@onready var choices_box: VBoxContainer = $Panel/VBox/Choices


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var file := FileAccess.open(DIALOGUES_PATH, FileAccess.READ)
	if file == null:
		push_error("Не найден dialogues.json: " + DIALOGUES_PATH)
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		data = parsed
	else:
		push_error("Ошибка в dialogues.json")


func start(id: String) -> void:
	if active:
		return
	if not data.has(id):
		push_warning("Нет диалога с id: " + id)
		return
	active = true
	pending_actions.clear()
	visible = true
	get_tree().paused = true
	_show_node(id)


func _show_node(id: String) -> void:
	if id == "" or not data.has(id):
		_end()
		return
	current_id = id
	current_node = data[id]
	_clear_choices()
	_apply_set(current_node.get("set", {}))
	_set_portrait(str(current_node.get("portrait", "")))

	var speaker := str(current_node.get("name", ""))
	name_label.text = speaker
	name_label.visible = speaker != ""
	text_label.text = str(current_node.get("text", ""))
	text_label.visible_ratio = 0.0

	if current_node.has("action"):
		pending_actions.append(str(current_node["action"]))

	typing = true
	var length := text_label.text.length()
	var duration := maxf(length / CHARS_PER_SECOND, 0.05)
	if tween:
		tween.kill()
	tween = create_tween()
	tween.tween_property(text_label, "visible_ratio", 1.0, duration)
	tween.finished.connect(_on_typing_done)


func _on_typing_done() -> void:
	typing = false
	text_label.visible_ratio = 1.0
	if current_node.has("choices"):
		_show_choices(current_node["choices"])


func _show_choices(choices: Array) -> void:
	_clear_choices()
	var first_button: Button = null
	for choice in choices:
		var req := str(choice.get("require", ""))
		if req != "" and not GameState.has_flag(req):
			continue
		var button := Button.new()
		button.text = str(choice.get("text", "..."))
		button.pressed.connect(_on_choice.bind(choice))
		choices_box.add_child(button)
		if first_button == null:
			first_button = button
	if first_button:
		first_button.grab_focus()
	else:
		_show_node(str(current_node.get("next", "")))


func _on_choice(choice: Dictionary) -> void:
	_apply_set(choice.get("set", {}))
	if choice.has("action"):
		pending_actions.append(str(choice["action"]))
	_show_node(str(choice.get("next", "")))


func _input(event: InputEvent) -> void:
	if not active:
		return
	var pressed: bool = event.is_action_pressed("ui_accept") or event.is_action_pressed("interact")
	if not pressed:
		return
	if event is InputEventKey and event.echo:
		return
	if typing:
		get_viewport().set_input_as_handled()
		if tween:
			tween.kill()
		_on_typing_done()
		return
	if current_node.has("choices"):
		# Enter и пробел должны дойти до кнопки, а E нажимает выбранную сами
		if not event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			var focused := get_viewport().gui_get_focus_owner()
			if focused is Button and focused.get_parent() == choices_box:
				focused.pressed.emit()
		return
	get_viewport().set_input_as_handled()
	_show_node(str(current_node.get("next", "")))


func _apply_set(values) -> void:
	if values is Dictionary:
		for key in values:
			GameState.set_flag(key, values[key])


func _set_portrait(portrait_name: String) -> void:
	if portrait_name == "":
		portrait.texture = null
		portrait.visible = false
		return
	var path := PORTRAITS_DIR + portrait_name + ".png"
	if ResourceLoader.exists(path):
		portrait.texture = load(path)
		portrait.visible = true
	else:
		portrait.texture = null
		portrait.visible = false


func _clear_choices() -> void:
	for child in choices_box.get_children():
		child.queue_free()


func _end() -> void:
	if tween:
		tween.kill()
	_clear_choices()
	visible = false
	active = false
	typing = false
	get_tree().paused = false
	var actions := pending_actions.duplicate()
	pending_actions.clear()
	for a in actions:
		action.emit(a)
	finished.emit()
