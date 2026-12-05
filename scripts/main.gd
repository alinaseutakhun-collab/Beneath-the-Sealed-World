extends Node2D

const ROOM_H := 1080.0
const CLICK_SOUND := "click.wav"            # щелчок при нажатии кнопки меню
const HOVER_SOUND := "hover.wav"            # тихий звук при выборе кнопки (мышь или стрелки)
const DOOR_SOUND := "door.wav"              # звук открытия двери
const MUSIC_FILE := "ambient_hall .wav"     # фоновая музыка, включается при нажатии «Играть»
const TOTAL_W := 16320.0
const PASS_TOP := 450.0     # проход в коридорах и дверях
const PASS_BOTTOM := 690.0
const INTERACT = preload("res://scripts/interactable.gd")
const MONSTER = preload("res://scripts/monster.gd")
const SHEETS := {"Nameless": ["nameless", 160], "Heart": ["heart", 320]}

# комнаты: [фон, начало по x, верх пола, низ пола]
const ROOMS = [
	["bg_awakening", 0.0, 290.0, 1040.0],
	["bg_city", 3020.0, 270.0, 1000.0],
	["bg_archive", 6040.0, 280.0, 1040.0],
	["bg_incubator", 7960.0, 300.0, 1010.0],
	["bg_between", 10980.0, 370.0, 780.0],
	["bg_heart", 14400.0, 270.0, 1030.0],
]
# коридоры и арена: [фон, x, y, ширина, высота, верх пола, низ пола]
const HALLS = [
	["bg_corridor", 1920.0, 340.0, 1100.0, 400.0, PASS_TOP, PASS_BOTTOM],
	["bg_corridor", 4940.0, 340.0, 1100.0, 400.0, PASS_TOP, PASS_BOTTOM],
	["bg_corridor_palach", 9880.0, 340.0, 1100.0, 400.0, PASS_TOP, PASS_BOTTOM],
	["bg_arena", 12900.0, 190.0, 1500.0, 700.0, 370.0, 850.0],
]
# двери: 0 алтарь, 1 механизмы, 2 Архивариус, 3 Алгоритм, 4 Наследница, 5 Страж
const DOORS_X = [1940.0, 4960.0, 7960.0, 9900.0, 12900.0, 14400.0]

# враги: [вид, x, y]. Добавляйте или удаляйте строки
const ENEMIES = [
	["shadow", 2400, 570], ["shadow", 2750, 570],
	["shadow", 4300, 780], ["shadow", 4600, 480],
	["shadow", 5300, 570], ["shadow", 5550, 570], ["shadow", 5800, 570],
	["capsule", 8660, 700], ["capsule", 9260, 650],
	["executioner", 10580, 570],
	["shard", 11500, 480], ["shard", 11500, 680],
]

# имя узла: [диалог, комната (0-5), x внутри комнаты, y, картинка]
const OBJECTS = {
	"Altar": ["altar", 0, 550, 550, "altar"],
	"Inscription": ["wall", 0, 1030, 320, "inscription"],
	"Shadow": ["corridor_figure", 0, 1530, 870, "dark_figure"],
	"Ariel": ["ariel_1", 1, 430, 500, "ariel"],
	"Mirror": ["mirror", 1, 620, 300, "mirror"],
	"Mech1": ["mechanism", 1, 920, 330, "mech_off"],
	"Mech2": ["mechanism", 1, 1500, 340, "mech_off"],
	"Mech3": ["mechanism", 1, 1170, 880, "mech_off"],
	"Footsteps": ["footsteps", 1, 1650, 900, ""],
	"Book": ["book", 2, 800, 450, "book"],
	"Archivist": ["archivist", 2, 1400, 420, "archivist"],
	"Terminal": ["terminal_archive", 2, 500, 800, "terminal_archive"],
	"Note1": ["note_014", 2, 1000, 900, "note"],
	"Note2": ["note_027", 2, 360, 430, "note"],
	"IncubatorSign": ["incubator_sign", 3, 960, 320, "plaque"],
	"Capsules": ["capsules", 3, 600, 360, "capsule"],
	"Nameless": ["nameless", 3, 1320, 370, "capsule_nameless"],
	"Record1": ["record_01", 3, 300, 850, "record"],
	"Record2": ["record_02", 3, 500, 880, "record"],
	"Record3": ["record_03", 3, 700, 850, "record"],
	"Algorithm": ["algorithm", 3, 1600, 830, "terminal_algorithm"],
	"Note3": ["note_039", 5, 300, 900, "note_039"],
	"Heart": ["heart", 5, 960, 560, ""],
}

# картинки финальных сцен
const ENDING_PICS := {
	"end_inherit": "res://assets/endings/ending_inherit.jpg",
	"end_sacrifice": "res://assets/endings/ending_sacrifice.jpg",
	"end_free": "res://assets/endings/ending_free.jpg",
}

var obj := {}
var sheet_sprites := []
var sheet_time := 0.0
var doors := []
var opened := [false, false, false, false, false, false]
var truth_started := false
var hp_label: Label
var hp_bar: ProgressBar
var curtain_left: ColorRect
var curtain_right: ColorRect
var mana_bar: ProgressBar
var mana_label: Label
var menu_layer: CanvasLayer

# настройки (сохраняются в файл)
const SETTINGS_PATH := "user://settings.cfg"
const DEFAULT_SETTINGS := {
	"volume": 1.0,
	"music": 1.0,
	"sfx": 1.0,
	"fullscreen": false,
	"vsync": true,
	"fps": false,
}
var settings := DEFAULT_SETTINGS.duplicate()
var fps_label: Label

# Ариэль: имя анимации: [кадры, ступни, высота кадра, скорость]
const ARIEL_ANIMS = {"idle": [4, 132, 135, 5], "walk": [5, 127, 131, 9], "cast": [4, 172, 176, 7]}
var ariel_sprite: Sprite2D
var ariel_anim := ""
var ariel_time := 0.0
var ariel_follows := false

func _ready():
	remove_old()
	build_rooms()
	fill_gaps()
	place_objects()
	place_decor()
	setup_player()
	spawn_enemies()
	create_hud()
	load_settings()
	create_curtains()
	Dialogue.finished.connect(_on_dialogue_finished)
	Dialogue.action.connect(_on_action)
	setup_autosave()
	create_arrows()
	show_main_menu()

# убирает старые стены, дверь и лишние объекты (только во время игры)
func remove_old():
	for c in get_children():
		if c.name == "Player":
			continue
		if c is StaticBody2D or c is CharacterBody2D or (c is Area2D and not OBJECTS.has(String(c.name))):
			remove_child(c)
			c.queue_free()

func build_rooms():
	var back := ColorRect.new()
	back.color = Color("0e0a16")
	back.size = Vector2(TOTAL_W, ROOM_H)
	back.z_index = -20
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	make_wall(Rect2(-30, 0, 60, ROOM_H))
	make_wall(Rect2(TOTAL_W - 30, 0, 60, ROOM_H))
	for r in ROOMS:
		add_background(r[0], Color("2a2438"), Rect2(r[1], 0, 1920, ROOM_H))
		make_wall(Rect2(r[1], 0, 1920, r[2]))
		make_wall(Rect2(r[1], r[3], 1920, ROOM_H - r[3]))
	for h in HALLS:
		add_background(h[0], Color("1d1a26"), Rect2(h[1], h[2], h[3], h[4]))
		make_wall(Rect2(h[1], 0, h[3], h[5]))
		make_wall(Rect2(h[1], h[6], h[3], ROOM_H - h[6]))
	# стены с проходом: Архив/Инкубатор и по краям арены
	for x in [7960.0, 12900.0, 14400.0]:
		make_wall(Rect2(x - 20, 0, 40, PASS_TOP))
		make_wall(Rect2(x - 20, PASS_BOTTOM, 40, ROOM_H - PASS_BOTTOM))
	for x in DOORS_X:
		doors.append(make_wall(Rect2(x - 20, PASS_TOP, 40, PASS_BOTTOM - PASS_TOP)))   # дверь невидимая

# кладка над и под коридорами и тени на стыках
func fill_gaps():
	var brick := Image.create(192, 96, false, Image.FORMAT_RGBA8)
	brick.fill(Color("0f0b1a"))  # швы
	var shades := [Color("1b1530"), Color("181229"), Color("1e1734")]
	for row in 2:
		for i in 3:
			var bx := i * 96 - row * 48
			var part := Rect2i(bx + 2, row * 48 + 2, 92, 44).intersection(Rect2i(0, 0, 192, 96))
			brick.fill_rect(part, shades[(i % 2 + row) % 3])
	var tile := ImageTexture.create_from_image(brick)
	for h in HALLS:
		var x: float = h[1]
		var top: float = h[2]
		var bottom: float = h[2] + h[4]
		var w: float = h[3]
		var tint := Color(0.75, 0.55, 0.7) if h[0] == "bg_corridor_palach" else Color.WHITE
		for r in [Rect2(x, 0, w, top), Rect2(x, bottom, w, ROOM_H - bottom)]:
			var wall := TextureRect.new()
			wall.texture = tile
			wall.stretch_mode = TextureRect.STRETCH_TILE
			wall.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			wall.position = r.position
			wall.size = r.size
			wall.modulate = tint
			wall.z_index = -10
			wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(wall)
		# тени сверху и снизу коридора
		add_shadow(Rect2(x, top - 90, w, 90), Vector2(0, 0), Vector2(0, 1))
		add_shadow(Rect2(x, bottom, w, 90), Vector2(0, 1), Vector2(0, 0))
		# мягкие переходы на левом и правом краях
		for edge in [x, x + w]:
			add_shadow(Rect2(edge - 110, 0, 110, top), Vector2(0, 0), Vector2(1, 0))
			add_shadow(Rect2(edge, 0, 110, top), Vector2(1, 0), Vector2(0, 0))
			add_shadow(Rect2(edge - 110, bottom, 110, ROOM_H - bottom), Vector2(0, 0), Vector2(1, 0))
			add_shadow(Rect2(edge, bottom, 110, ROOM_H - bottom), Vector2(1, 0), Vector2(0, 0))

# градиент: прозрачный в точке from, тёмный в точке to
func add_shadow(r: Rect2, from: Vector2, to: Vector2):
	var g := Gradient.new()
	g.set_color(0, Color(0.055, 0.04, 0.086, 0.0))
	g.set_color(1, Color(0.055, 0.04, 0.086, 0.95))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = from
	tex.fill_to = to
	var view := TextureRect.new()
	view.texture = tex
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.position = r.position
	view.size = r.size
	view.z_index = -9
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)

func add_background(file: String, color: Color, r: Rect2):
	var path := "res://assets/bg/%s.png" % file
	if ResourceLoader.exists(path):
		var bg := Sprite2D.new()
		bg.texture = load(path)
		bg.centered = false
		bg.position = r.position
		bg.scale = r.size / bg.texture.get_size()
		bg.z_index = -10
		add_child(bg)
	else:
		var rect := ColorRect.new()
		rect.color = color
		rect.position = r.position
		rect.size = r.size
		rect.z_index = -10
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(rect)

func make_wall(r: Rect2, color := Color(0, 0, 0, 0)) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = r.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = r.size
	shape.shape = box
	body.add_child(shape)
	var view := ColorRect.new()
	view.color = color
	view.size = r.size
	view.position = -r.size / 2
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(view)
	add_child(body)
	return body

func place_objects():
	for obj_name in OBJECTS:
		var d = OBJECTS[obj_name]
		var n = get_node_or_null(NodePath(obj_name))
		if n == null:
			n = Area2D.new()
			n.set_script(INTERACT)
			n.name = obj_name
			n.dialogue_id = d[0]
			n.add_child(CollisionShape2D.new())
			n.add_child(Sprite2D.new())
			add_child(n)
		n.dialogue_id = d[0]
		n.position = Vector2(ROOMS[d[1]][1] + d[2], d[3])
		n.rotation = 0
		n.scale = Vector2.ONE
		if obj_name.begins_with("Note"):
			n.give_note = true
			n.once = false
		if obj_name == "Archivist":
			n.set("requires_flag", "book_read")
			n.set("locked_dialogue", "archivist_locked")
		for c in n.get_children():
			if c is CollisionShape2D:
				var circle := CircleShape2D.new()
				circle.radius = 90.0
				c.shape = circle
				c.position = Vector2.ZERO
				c.scale = Vector2.ONE
			elif c is Sprite2D:
				set_picture(c, obj_name, d[4])
		obj[obj_name] = n
		if obj_name == "Ariel":
			setup_ariel(n)
			float_up_down(n)

func setup_ariel(n: Node2D):
	if not ResourceLoader.exists("res://assets/ariel/idle.png"):
		return
	for c in n.get_children():
		if c is Sprite2D:
			ariel_sprite = c
	play_ariel("idle")

func play_ariel(anim: String):
	if anim == ariel_anim:
		return
	ariel_anim = anim
	ariel_time = 0.0
	var a = ARIEL_ANIMS[anim]
	ariel_sprite.frame = 0
	ariel_sprite.texture = load("res://assets/ariel/%s.png" % anim)
	ariel_sprite.hframes = a[0]
	ariel_sprite.scale = Vector2(0.9, 0.9)
	ariel_sprite.offset = Vector2(0, 55.0 / 0.9 - (a[1] - a[2] / 2.0))

# после ответа "Я тебе доверяю" Ариэль колдует и идёт следом
func update_ariel(delta: float):
	if ariel_sprite == null:
		return
	var ariel = obj["Ariel"]
	if not ariel_follows and GameState.has_flag("trust_ariel"):
		ariel_follows = true
		ariel.monitoring = false
		ariel.player_inside = false
		ariel.set_process_unhandled_input(false)
		if ariel.position.distance_to($Player.position) > 600:
			ariel.position = $Player.position + Vector2(-110, 0)
		play_ariel("cast")
	ariel_time += delta * ARIEL_ANIMS[ariel_anim][3]
	if ariel_anim == "cast" and ariel_time < 4:
		ariel_sprite.frame = int(ariel_time)
		return
	if ariel_follows:
		var behind := -90.0 if $Player.side == "right" else 90.0
		var target: Vector2 = $Player.position + Vector2(behind, -5)
		var to: Vector2 = target - ariel.position
		if to.length() > 700:
			ariel.position = target
		elif to.length() > 12:
			ariel.position = ariel.position.move_toward(target, 210.0 * delta)
			ariel_sprite.flip_h = to.x < 0
			play_ariel("walk")
		else:
			play_ariel("idle")
	else:
		ariel_sprite.flip_h = $Player.position.x < ariel.position.x
		play_ariel("idle")
	ariel_sprite.frame = int(ariel_time) % ARIEL_ANIMS[ariel_anim][0]

# Ариэль плавно парит, даже во время диалога
func float_up_down(n: Node2D):
	for c in n.get_children():
		if c is Sprite2D:
			var tween: Tween = c.create_tween().set_loops()
			tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tween.set_trans(Tween.TRANS_SINE)
			tween.tween_property(c, "position:y", -10.0, 1.4)
			tween.tween_property(c, "position:y", 0.0, 1.4)

# картинки лежат в res://assets/items/
func set_picture(sprite: Sprite2D, obj_name: String, file: String):
	sprite.set_script(null)  # старый anim_sheet.gd на узле больше не нужен
	sprite.frame = 0
	sprite.hframes = 1
	sprite.vframes = 1
	sprite.position = Vector2.ZERO
	sprite.scale = Vector2.ONE
	sprite.offset = Vector2.ZERO
	sprite.modulate = Color.WHITE
	if SHEETS.has(obj_name) and obj_name == "Heart":
		sprite.texture = load("res://assets/characters/heart.png")
		sprite.hframes = 4
		var s: float = SHEETS[obj_name][1] / float(sprite.texture.get_height())
		sprite.scale = Vector2(s, s)
		sheet_sprites.append(sprite)
		return
	if file == "":
		sprite.visible = false
		return
	sprite.texture = load("res://assets/items/%s.png" % file)

func add_decor(file: String, pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/items/%s.png" % file)
	s.position = pos
	s.z_index = -5
	add_child(s)
	return s

func place_decor():
	var between_x: float = ROOMS[4][1]
	add_decor("broken_mirror", Vector2(between_x + 960, 360))
	add_decor("terminal_between", Vector2(between_x + 400, 660))
	# Безымянный в Инкубаторе и Междумирье
	for pos in [Vector2(ROOMS[3][1] + 960, 380), Vector2(between_x + 1300, 520)]:
		var n := Sprite2D.new()
		n.texture = load("res://assets/characters/%s.png" % SHEETS["Nameless"][0])
		n.hframes = 4
		var k: float = SHEETS["Nameless"][1] / float(n.texture.get_height())
		n.scale = Vector2(k, k)
		n.position = pos
		add_child(n)
		sheet_sprites.append(n)
	# сферы миров парят в комнате Сердца
	for i in 8:
		var ball := add_decor("sphere_%d" % (i + 1), Vector2(ROOMS[5][1] + 180 + i * 220, 130 + (i % 3) * 55))
		var tween := ball.create_tween().set_loops()
		tween.set_trans(Tween.TRANS_SINE)
		tween.tween_property(ball, "position:y", ball.position.y - 14, 1.5 + i * 0.1)
		tween.tween_property(ball, "position:y", ball.position.y, 1.5 + i * 0.1)

func setup_player():
	var player = $Player
	player.position = Vector2(220, 640)  # старт
	player.spawn = player.position
	move_child(player, -1)
	var cam: Camera2D = player.get_node_or_null("Camera2D")
	if cam == null:
		cam = Camera2D.new()
		player.add_child(cam)
	cam.zoom = Vector2.ONE
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(TOTAL_W)
	cam.limit_bottom = int(ROOM_H)
	cam.make_current()

func spawn_enemies():
	for e in ENEMIES:
		spawn_monster(e[0], Vector2(e[1], e[2]))
	var heiress = spawn_monster("heiress", Vector2(11940, 575))   # середина комнаты
	heiress.died.connect(_on_heiress_died)
	# Сердце недоступно, пока не побеждён Страж
	obj["Heart"].monitoring = false
	move_child($Player, -1)

func spawn_monster(kind: String, pos: Vector2) -> Node2D:
	var enemy = MONSTER.new()
	enemy.kind = kind
	enemy.position = pos
	add_child(enemy)
	return enemy

func _on_heiress_died():
	add_decor.call_deferred("shard", Vector2(11940, 640))
	open_door.call_deferred(4)
	spawn_guardian.call_deferred()

func spawn_guardian():
	var guardian = spawn_monster("guardian", Vector2(13650, 600))   # середина арены
	guardian.died.connect(_on_guardian_died)

func _on_guardian_died():
	obj["Heart"].set_deferred("monitoring", true)
	open_door.call_deferred(5)

func create_hud():
	var layer := CanvasLayer.new()
	add_child(layer)
	hp_bar = make_bar(layer, 20, Color("b8324f"), $Player.MAX_HP)
	hp_label = make_bar_label(layer, 20)
	mana_bar = make_bar(layer, 64, Color("3f6fe0"), $Player.MAX_MANA)
	mana_label = make_bar_label(layer, 64)

func make_bar(layer: CanvasLayer, y: float, color: Color, max_value: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = Vector2(20, y)
	bar.size = Vector2(320, 34)
	bar.max_value = max_value
	bar.value = max_value
	bar.show_percentage = false
	var back := StyleBoxFlat.new()
	back.bg_color = Color("0e0a16")
	back.border_color = Color("d9a8ff")
	back.set_border_width_all(3)
	back.set_corner_radius_all(6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.border_color = Color(0, 0, 0, 0)
	fill.set_border_width_all(3)
	fill.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", fill)
	layer.add_child(bar)
	return bar

# цифры правее шкалы
func make_bar_label(layer: CanvasLayer, y: float) -> Label:
	var label := Label.new()
	label.position = Vector2(354, y)
	label.size = Vector2(160, 34)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color("0e0a16"))
	layer.add_child(label)
	return label

func _process(delta):
	update_curtains()
	update_arrows()
	update_ariel(delta)
	sheet_time += delta
	for s in sheet_sprites:
		s.frame = int(sheet_time * 5) % 4
	hp_bar.value = $Player.hp
	hp_label.text = "%d / %d" % [$Player.hp, $Player.MAX_HP]
	mana_bar.value = $Player.mana
	mana_label.text = "%d / %d" % [int($Player.mana), $Player.MAX_MANA]
	if fps_label and fps_label.visible:
		fps_label.text = "FPS: %d" % Engine.get_frames_per_second()

# после смерти героиня возвращается к началу последней комнаты
func _physics_process(_delta):
	for i in range(1, ROOMS.size()):
		var x: float = $Player.position.x - ROOMS[i][1]
		if x > 100 and x < 1920:
			$Player.spawn = Vector2(ROOMS[i][1] + 150, 600)

func _on_dialogue_finished():
	for m in ["Mech1", "Mech2", "Mech3"]:
		if obj[m].used:
			for c in obj[m].get_children():
				if c is Sprite2D:
					c.texture = load("res://assets/items/mech_on.png")
	if GameState.has_flag("altar_done"):
		open_door(0)
	if GameState.has_flag("archivist_done"):
		open_door(2)
	if obj["Algorithm"].used:
		open_door(3)
	if not opened[1] and obj["Mech1"].used and obj["Mech2"].used and obj["Mech3"].used:
		Dialogue.start.call_deferred("mechanisms_done")
		open_door(1)
		return
	if not truth_started and GameState.has_flag("archivist_done"):
		truth_started = true
		Dialogue.start.call_deferred("ariel_truth")

func _on_action(action_name):
	if action_name == "open_algorithm":
		open_algorithm()
	elif action_name.begins_with("end_"):
		show_ending(action_name)

func open_door(i: int):
	if opened[i]:
		return
	opened[i] = true
	AudioManager.play_sfx(DOOR_SOUND, -2.0)   # звук открытия двери
	var tween := create_tween()
	tween.tween_property(doors[i], "position:y", doors[i].position.y - 900, 2.0)

func open_algorithm():
	if GameState.has_flag("algo_freedom"):
		return
	var puzzle = preload("res://scripts/algorithm_puzzle.gd").new()
	puzzle.solved.connect(_on_algorithm_solved)
	add_child(puzzle)

func _on_algorithm_solved():
	GameState.set_flag("algo_freedom", true)
	Dialogue.start.call_deferred("algo_error")

func show_ending(kind: String) -> void:
	var titles := {
		"end_inherit": "КОНЦОВКА: НАСЛЕДНИЦА",
		"end_sacrifice": "КОНЦОВКА: ЖЕРТВА",
		"end_free": "КОНЦОВКА: СВОБОДА",
	}
	get_tree().paused = true
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)

	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)

	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

	var path: String = ENDING_PICS.get(kind, "")
	if path != "" and ResourceLoader.exists(path):
		# картинка концовки плавно проявляется
		var art := TextureRect.new()
		art.texture = load(path)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.modulate.a = 0.0
		layer.add_child(art)
		tween.tween_property(art, "modulate:a", 1.0, 2.5)
	else:
		# запасной вариант, если картинки нет в проекте
		var label := Label.new()
		label.text = titles.get(kind, "КОНЕЦ")
		label.set_anchors_preset(Control.PRESET_FULL_RECT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 52)
		layer.add_child(label)

	# кнопки в правом нижнем углу, появляются через несколько секунд
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_bottom", 30)
	layer.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.size_flags_horizontal = Control.SIZE_SHRINK_END
	row.size_flags_vertical = Control.SIZE_SHRINK_END
	row.modulate.a = 0.0
	margin.add_child(row)

	var again := Button.new()
	again.text = "В главное меню"
	again.custom_minimum_size = Vector2(240, 50)
	again.pressed.connect(restart_game)
	row.add_child(again)

	var quit := Button.new()
	quit.text = "Выйти"
	quit.custom_minimum_size = Vector2(160, 50)
	quit.pressed.connect(get_tree().quit)
	row.add_child(quit)

	tween.tween_interval(2.0)
	tween.tween_property(row, "modulate:a", 1.0, 1.0)
	again.grab_focus()

# ---------- СКРЫТИЕ СОСЕДНИХ КОМНАТ ----------

# участки карты по порядку: где начинается каждый
const AREA_STARTS = [0.0, 1920.0, 3020.0, 4940.0, 6040.0, 7960.0, 9880.0, 10980.0, 12900.0, 14400.0, TOTAL_W]
const EDGE := 0.0                          # сколько видно за краем (0 - ничего)
const DIM_COLOR := Color(0, 0, 0, 1.0)     # полностью чёрный

func create_curtains():
	curtain_left = make_curtain()
	curtain_right = make_curtain()
	update_curtains()

func make_curtain() -> ColorRect:
	var rect := ColorRect.new()
	rect.color = DIM_COLOR
	rect.z_index = 100
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	return rect

func update_curtains():
	var x: float = $Player.position.x
	var i := 0
	while i < AREA_STARTS.size() - 2 and x >= AREA_STARTS[i + 1]:
		i += 1
	var left: float = AREA_STARTS[i] - EDGE
	var right: float = AREA_STARTS[i + 1] + EDGE
	curtain_left.position = Vector2(left - 20000, -5000)
	curtain_left.size = Vector2(20000, 11000)
	curtain_right.position = Vector2(right, -5000)
	curtain_right.size = Vector2(20000, 11000)

# ---------- МЕНЮ ----------

func show_main_menu():
	var box := open_menu("ПОД ЗАПЕЧАТАННЫМ МИРОМ", true)
	var first: Button
	if FileAccess.file_exists(SAVE_PATH):
		first = add_button(box, "Продолжить", continue_game)
	var play := add_button(box, "Играть", start_game)
	add_help(box)
	add_button(box, "Настройки", open_settings)
	add_button(box, "Выход", get_tree().quit)
	if first:
		first.grab_focus()
	else:
		play.grab_focus()

func start_game():
	close_menu()
	AudioManager.play_music(MUSIC_FILE)   # фоновая музыка сразу при старте игры
	Dialogue.start("boot")

func show_pause_menu():
	var box := open_menu("ПАУЗА", false)
	var resume := add_button(box, "Продолжить", close_menu)
	# Esc ещё раз тоже продолжает игру
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	var shortcut := Shortcut.new()
	shortcut.events = [esc]
	resume.shortcut = shortcut
	add_help(box)
	add_button(box, "Настройки", open_settings)
	add_button(box, "В главное меню", restart_game)
	add_button(box, "Выход", get_tree().quit)
	resume.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	# во время диалога игра уже на паузе, и это меню не открывается
	if event.is_action_pressed("ui_cancel") and not get_tree().paused:
		get_viewport().set_input_as_handled()
		show_pause_menu()

func open_menu(title: String, picture: bool) -> VBoxContainer:
	get_tree().paused = true
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 80
	menu_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(menu_layer)

	if picture:
		var art := TextureRect.new()
		art.texture = load("res://assets/bg/bg_heart.png")
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		menu_layer.add_child(art)

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.09, 0.65)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)

	var label := Label.new()
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 52)
	label.add_theme_color_override("font_color", Color("d9a8ff"))
	box.add_child(label)
	return box

# кнопка меню: звук при выборе (мышь или стрелки) и при нажатии
func add_button(box: VBoxContainer, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(340, 56)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 26)
	var born := Time.get_ticks_msec()
	# наведение мыши
	button.mouse_entered.connect(func():
		AudioManager.play_sfx(HOVER_SOUND, -4.0))
	# переключение стрелками; первый фокус при открытии меню и клик мышью не считаются
	button.focus_entered.connect(func():
		if Time.get_ticks_msec() - born > 150 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			AudioManager.play_sfx(HOVER_SOUND, -4.0))
	button.pressed.connect(func():
		AudioManager.play_sfx(CLICK_SOUND, -2.0))
	button.pressed.connect(action)
	box.add_child(button)
	return button

func add_help(box: VBoxContainer):
	var help := Label.new()
	help.text = "WASD или стрелки - ходить, E - говорить и осматривать\nJ или левая кнопка мыши - удар, K - магия, Esc - пауза"
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(help)

# ---------- НАСТРОЙКИ ----------

func load_settings():
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		for key in settings:
			settings[key] = cfg.get_value("main", key, settings[key])
	apply_settings()

func save_settings():
	var cfg := ConfigFile.new()
	for key in settings:
		cfg.set_value("main", key, settings[key])
	cfg.save(SETTINGS_PATH)

func set_bus_volume(bus_name: String, value: float):
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(value, 0.0001)))
	AudioServer.set_bus_mute(idx, value <= 0.001)

func apply_settings():
	set_bus_volume("Master", settings["volume"])
	set_bus_volume("Music", settings["music"])
	set_bus_volume("SFX", settings["sfx"])
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if settings["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if settings["vsync"] else DisplayServer.VSYNC_DISABLED)
	if fps_label == null:
		var fps_layer := CanvasLayer.new()
		fps_layer.layer = 95
		fps_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(fps_layer)
		fps_label = Label.new()
		fps_label.position = Vector2(20, 110)
		fps_label.add_theme_font_size_override("font_size", 20)
		fps_label.add_theme_constant_override("outline_size", 6)
		fps_label.add_theme_color_override("font_outline_color", Color("0e0a16"))
		fps_layer.add_child(fps_label)
	fps_label.visible = settings["fps"]

func add_slider(box: VBoxContainer, text: String, key: String):
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(240, 0)
	label.add_theme_font_size_override("font_size", 26)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.custom_minimum_size = Vector2(300, 30)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value = settings[key]
	row.add_child(slider)
	var pct := Label.new()
	pct.text = "%d%%" % int(settings[key] * 100)
	pct.custom_minimum_size = Vector2(70, 0)
	pct.add_theme_font_size_override("font_size", 26)
	row.add_child(pct)
	slider.value_changed.connect(func(v: float):
		settings[key] = v
		pct.text = "%d%%" % int(v * 100)
		apply_settings())

func add_check(box: VBoxContainer, text: String, key: String):
	var check := CheckBox.new()
	check.text = text
	check.add_theme_font_size_override("font_size", 26)
	check.button_pressed = settings[key]
	check.mouse_entered.connect(func():
		AudioManager.play_sfx(HOVER_SOUND, -4.0))
	check.toggled.connect(func(on: bool):
		settings[key] = on
		AudioManager.play_sfx(CLICK_SOUND, -2.0)
		apply_settings())
	box.add_child(check)

func add_section(box: VBoxContainer, text: String):
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", Color("d9a8ff"))
	box.add_child(label)

func open_settings():
	menu_layer.visible = false   # прячем меню, пока открыты настройки

	var layer := CanvasLayer.new()
	layer.layer = 90
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)

	var bg := ColorRect.new()
	bg.color = Color("0e0a16")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var title := Label.new()
	title.text = "НАСТРОЙКИ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color("d9a8ff"))
	box.add_child(title)

	add_section(box, "Звук")
	add_slider(box, "Общая громкость", "volume")
	# отдельные ползунки появятся, если в проекте есть шины "Music" и "SFX"
	if AudioServer.get_bus_index("Music") >= 0:
		add_slider(box, "Музыка", "music")
	if AudioServer.get_bus_index("SFX") >= 0:
		add_slider(box, "Эффекты", "sfx")

	add_section(box, "Экран")
	add_check(box, "Полный экран", "fullscreen")
	add_check(box, "Вертикальная синхронизация", "vsync")
	add_check(box, "Показывать FPS", "fps")

	var reset := add_button(box, "Сбросить настройки", func():
		settings = DEFAULT_SETTINGS.duplicate()
		apply_settings()
		save_settings()
		layer.queue_free()
		open_settings())

	var back := add_button(box, "Назад", func():
		save_settings()
		layer.queue_free()
		menu_layer.visible = true)
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	var shortcut := Shortcut.new()
	shortcut.events = [esc]
	back.shortcut = shortcut
	back.grab_focus()

func close_menu():
	menu_layer.queue_free()
	get_tree().paused = false

# начать заново: стираем всё, что игра запомнила
func restart_game():
	GameState.flags.clear()
	GameState.notes_found = 0
	get_tree().paused = false
	get_tree().reload_current_scene()

# ---------- СОХРАНЕНИЯ ----------

const SAVE_PATH := "user://save.json"

func setup_autosave():
	Dialogue.finished.connect(save_game, CONNECT_DEFERRED)
	var timer := Timer.new()
	timer.wait_time = 3.0
	timer.autostart = true
	timer.timeout.connect(save_game)
	add_child(timer)

func save_game():
	var used_items := []
	for item_name in obj:
		if obj[item_name].used:
			used_items.append(item_name)
	var data := {
		"x": $Player.position.x,
		"y": $Player.position.y,
		"opened": opened,
		"used": used_items,
		"flags": GameState.flags,
		"notes": GameState.notes_found,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))

func continue_game():
	close_menu()
	AudioManager.play_music(MUSIC_FILE)
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not data is Dictionary:
		Dialogue.start("boot")
		return

	$Player.position = Vector2(data["x"], data["y"])
	$Player.spawn = $Player.position
	GameState.flags = data["flags"]
	GameState.notes_found = int(data["notes"])
	truth_started = GameState.has_flag("trust_ariel") or GameState.has_flag("distrust_ariel")

	for item_name in data["used"]:
		if obj.has(item_name):
			obj[item_name].used = true
	for m in ["Mech1", "Mech2", "Mech3"]:
		if obj[m].used:
			for c in obj[m].get_children():
				if c is Sprite2D:
					c.texture = load("res://assets/items/mech_on.png")

	for i in opened.size():
		if data["opened"][i]:
			opened[i] = true
			doors[i].position.y -= 900

	# побеждённые боссы не появляются снова
	if opened[4]:
		for c in get_children():
			if c.get_script() == MONSTER and c.kind == "heiress":
				c.queue_free()
		add_decor("shard", Vector2(11940, 640))
		if opened[5]:
			obj["Heart"].monitoring = true
		else:
			spawn_guardian()

# ---------- УКАЗАТЕЛИ К ПРОХОДАМ ----------

var arrows := []

func create_arrows():
	for x in DOORS_X:
		var arrow := Polygon2D.new()
		arrow.polygon = PackedVector2Array([
			Vector2(-50, -14), Vector2(0, -14), Vector2(0, -34), Vector2(45, 0),
			Vector2(0, 34), Vector2(0, 14), Vector2(-50, 14)])
		arrow.color = Color("d9a8ff")
		arrow.position = Vector2(x - 130, (PASS_TOP + PASS_BOTTOM) / 2)
		arrow.z_index = 5
		arrow.visible = false
		add_child(arrow)
		arrows.append(arrow)
		# стрелка покачивается в сторону прохода
		var tween := arrow.create_tween().set_loops()
		tween.set_trans(Tween.TRANS_SINE)
		tween.tween_property(arrow, "position:x", x - 100, 0.6)
		tween.tween_property(arrow, "position:x", x - 130, 0.6)

# стрелка видна, только когда проход открыт
func update_arrows():
	for i in arrows.size():
		arrows[i].visible = opened[i]
