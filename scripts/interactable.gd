extends Area2D

const BOOK_SOUND := "note_pickup .wav"   # звук листания страниц книги

@export var dialogue_id: String = ""
@export var once: bool = false
@export var give_note: bool = false
@export var requires_flag: String = ""
@export var locked_dialogue: String = ""

var player_inside := false
var used := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body) -> void:
	if body.is_in_group("player"):
		player_inside = true
		print("Рядом: ", name)


func _on_body_exited(body) -> void:
	if body.is_in_group("player"):
		player_inside = false


func _unhandled_input(event: InputEvent) -> void:
	if not player_inside:
		return
	var f_pressed: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or f_pressed:
		if once and used:
			return
		if requires_flag != "" and not GameState.has_flag(requires_flag):
			if locked_dialogue != "":
				Dialogue.start(locked_dialogue)
			return
		if give_note and not used:
			GameState.add_note()  # каждая записка считается один раз
		used = true
		if dialogue_id == "book":
			AudioManager.play_sfx(BOOK_SOUND, -4.0)
		Dialogue.start(dialogue_id)
