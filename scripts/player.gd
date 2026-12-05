extends CharacterBody2D

const SPEED = 300.0
const SIZE = 0.7
const FEET_Y = 48.0
const MAX_HP = 100
const ATTACK_RANGE = 240.0
const MAX_MANA = 100
const MAGIC_COST = 25
const MAGIC_DAMAGE = 3
const MAGIC_RANGE = 340.0
const MANA_REGEN = 8.0

const ANIMS = {
	"idle": [preload("res://assets/hero/idle.png"), 4, 1, 4, 210, 216, 5],
	"walk_down": [preload("res://assets/hero/walk_down.png"), 8, 1, 8, 219, 226, 10],
	"walk_up": [preload("res://assets/hero/walk_up.png"), 8, 1, 8, 207, 217, 10],
	"walk_right": [preload("res://assets/hero/walk_right.png"), 4, 1, 4, 200, 207, 8],
	"walk_left": [preload("res://assets/hero/walk_left.png"), 4, 1, 4, 200, 207, 8],
	"attack": [preload("res://assets/hero/attack.png"), 4, 1, 4, 195, 204, 12],
	"magic": [preload("res://assets/hero/magic.png"), 4, 1, 4, 264, 282, 7],
	"hurt": [preload("res://assets/hero/hurt.png"), 3, 1, 3, 166, 173, 10],
	"death": [preload("res://assets/hero/death.png"), 4, 1, 4, 168, 175, 5],
	"interact": [preload("res://assets/hero/interact.png"), 3, 1, 3, 187, 193, 5],
}

var sprite: Sprite2D
var current := ""
var time := 0.0
var step_timer := 0.0
var facing := "down"
var side := "right"
var busy := false
var hp := MAX_HP
var mana := float(MAX_MANA)
var dying := false
var spawn := Vector2.ZERO
var action_id := 0

func _ready() -> void:
	sprite = get_node_or_null("Sprite2D")
	if sprite == null:
		sprite = Sprite2D.new()
		add_child(sprite)
	sprite.position = Vector2.ZERO
	sprite.scale = Vector2(SIZE, SIZE)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	play("idle")

func _physics_process(delta: float) -> void:
	mana = minf(mana + MANA_REGEN * delta, MAX_MANA)
	var dir := Vector2.ZERO
	if not busy:
		dir = read_move()
	velocity = dir * SPEED
	move_and_slide()
	if not busy:
		choose_walk(dir)
	update_steps(delta, dir)
	animate(delta)

# шаги звучат только пока герой реально движется; первый шаг звучит сразу
func update_steps(delta: float, dir: Vector2) -> void:
	step_timer = maxf(step_timer - delta, 0.0)
	if busy or dir == Vector2.ZERO or get_real_velocity().length() <= 20.0:
		return
	if step_timer > 0.0:
		return
	var steps := ["step1 .wav", "step2 .wav", "step3 .wav"]
	AudioManager.play_sfx(steps.pick_random(), -4.0, 0.1)
	step_timer = 0.42

func read_move() -> Vector2:
	var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_physical_key_pressed(KEY_A):
		dir.x -= 1
	if Input.is_physical_key_pressed(KEY_D):
		dir.x += 1
	if Input.is_physical_key_pressed(KEY_W):
		dir.y -= 1
	if Input.is_physical_key_pressed(KEY_S):
		dir.y += 1
	return dir.limit_length(1.0)

func choose_walk(dir: Vector2) -> void:
	if dir != Vector2.ZERO:
		if abs(dir.x) >= abs(dir.y):
			side = "right" if dir.x > 0 else "left"
			facing = side
		else:
			facing = "down" if dir.y > 0 else "up"
	if dir == Vector2.ZERO:
		play("idle")
		sprite.flip_h = side == "left"
	else:
		play("walk_" + facing)

func play(anim: String) -> void:
	if anim == current:
		return
	current = anim
	time = 0.0
	var a = ANIMS[anim]
	sprite.frame = 0
	sprite.texture = a[0]
	sprite.hframes = a[1]
	sprite.vframes = a[2]
	sprite.offset = Vector2(0, FEET_Y / SIZE - (a[4] - a[5] / 2.0))
	sprite.flip_h = false
	sprite.frame = 0

func play_once(anim: String) -> void:
	busy = true
	action_id += 1
	current = ""
	play(anim)
	sprite.flip_h = side == "left"

func animate(delta: float) -> void:
	var a = ANIMS[current]
	var count: int = a[3]
	time += delta * a[6]
	var i := int(time)
	if busy:
		if i >= count:
			busy = false
			if dying:
				dying = false
				hp = MAX_HP
				mana = MAX_MANA
				position = spawn
			choose_walk(Vector2.ZERO)
			return
		sprite.frame = i
	else:
		sprite.frame = i % count

func _unhandled_input(event: InputEvent) -> void:
	if busy:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		side = "right" if get_global_mouse_position().x >= global_position.x else "left"
		facing = side
		attack()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_J:
			attack()
		KEY_K:
			cast_magic()
		KEY_H:
			take_damage(1)
		KEY_G:
			heal(25)
		KEY_U:
			AudioManager.play_sfx("note_pickup .wav", -4.0)
			play_once("interact")

func attack() -> void:
	play_once("attack")
	var id := action_id
	AudioManager.play_random_sfx(["sword_swing1 .wav", "sword_swing2 .wav"], -3.0, 0.1)
	await get_tree().create_timer(0.18, false).timeout
	if id != action_id:
		return
	var x := 1.0 if side == "right" else -1.0
	for enemy in get_tree().get_nodes_in_group("enemy"):
		var to: Vector2 = enemy.global_position - global_position
		if to.length() <= ATTACK_RANGE and to.x * x >= 0:
			enemy.take_damage(1)

func cast_magic() -> void:
	if mana < MAGIC_COST:
		return
	play_once("magic")
	var id := action_id
	AudioManager.play_sfx("mechanism .wav", -2.0, 0.05)
	await get_tree().create_timer(0.3, false).timeout
	if id != action_id:
		return
	mana -= MAGIC_COST
	show_magic_ring()
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if global_position.distance_to(enemy.global_position) <= MAGIC_RANGE:
			enemy.take_damage(MAGIC_DAMAGE)

func show_magic_ring() -> void:
	var ring := Line2D.new()
	for i in 48:
		ring.add_point(Vector2.from_angle(TAU * i / 48.0) * MAGIC_RANGE)
	ring.closed = true
	ring.width = 14.0
	ring.default_color = Color("d9a8ff")
	ring.position = position
	ring.scale = Vector2(0.1, 0.1)
	get_parent().add_child(ring)
	var tween := ring.create_tween()
	tween.tween_property(ring, "scale", Vector2.ONE, 0.35)
	tween.parallel().tween_property(ring, "modulate:a", 0.0, 0.35)
	tween.tween_callback(ring.queue_free)

func take_damage(amount: int) -> void:
	if dying:
		return
	hp -= amount
	AudioManager.play_sfx("sword_hit1 .wav", -2.0, 0.08)
	if hp <= 0:
		hp = 0
		dying = true
		play_once("death")
		return
	play_once("hurt")

func heal(amount: int) -> void:
	if dying:
		return
	hp = mini(hp + amount, MAX_HP)
