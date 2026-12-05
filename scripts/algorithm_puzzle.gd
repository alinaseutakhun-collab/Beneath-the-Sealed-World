extends CanvasLayer

signal solved

var checks := {}
var status: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	get_tree().paused = true

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(460, 0)
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var title := Label.new()
	title.text = "ALGORITHM 07 — ПАРАМЕТРЫ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var hint := Label.new()
	hint.text = "Сейчас приоритет: сохранение Сердца выше жизни миров."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)

	var items := [
		["keep_heart", "СОХРАНЕНИЕ СЕРДЦА", true],
		["free_worlds", "СВОБОДА МИРОВ", false],
		["sacrifice", "ЖЕРТВА ДЛЯ НАСЛЕДНИКА", true],
	]
	for item in items:
		var c := CheckButton.new()
		c.text = item[1]
		c.button_pressed = item[2]
		box.add_child(c)
		checks[item[0]] = c

	status = Label.new()
	status.text = ""
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(status)

	var apply := Button.new()
	apply.text = "Применить"
	apply.pressed.connect(_on_apply)
	box.add_child(apply)

	var close := Button.new()
	close.text = "Закрыть"
	close.pressed.connect(_close)
	box.add_child(close)

	checks["keep_heart"].grab_focus()


func _on_apply() -> void:
	var ok: bool = (not checks["keep_heart"].button_pressed
		and checks["free_worlds"].button_pressed
		and not checks["sacrifice"].button_pressed)
	if ok:
		_close()
		solved.emit()
	else:
		status.text = "Параметры отклонены. Алгоритм сопротивляется."


func _close() -> void:
	get_tree().paused = false
	queue_free()
