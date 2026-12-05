extends Node
# Autoload: Project Settings -> Globals -> Autoload, имя "GameState"
# Здесь хранится всё, что игра "помнит": флаги выборов, записки, концовка.

var flags: Dictionary = {}      # например {"trust_ariel": true, "algo_freedom": true}
var notes_found: int = 0

func set_flag(key: String, value = true) -> void:
	flags[key] = value

func has_flag(key: String) -> bool:
	return flags.get(key, false) == true

func add_note() -> void:
	notes_found += 1

# Вызывайте после финального выбора. В диалоге финала ставится флаг final_choice.
func get_ending() -> String:
	match flags.get("final_choice", ""):
		"inherit":
			return "ending_inherit"      # Наследие
		"sacrifice":
			return "ending_sacrifice"    # Последняя жертва
		"free":
			return "ending_free"         # Свободная воля
	return "ending_inherit"
