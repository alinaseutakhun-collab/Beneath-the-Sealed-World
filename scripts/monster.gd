extends CharacterBody2D

signal died

@export_enum("shadow", "capsule", "executioner", "shard", "heiress", "guardian") var kind: String = "shadow"
@export var detect_range: float = 450.0

const STATS := {
	"shadow":      {"hp": 3,  "dmg": 4,  "speed": 110.0, "reach": 75.0,  "radius": 22.0},
	"capsule":     {"hp": 8,  "dmg": 8,  "speed": 65.0,  "reach": 95.0,  "radius": 32.0},
	"executioner": {"hp": 12, "dmg": 10, "speed": 80.0,  "reach": 110.0, "radius": 28.0},
	"shard":       {"hp": 2,  "dmg": 3,  "speed": 90.0,  "reach": 70.0,  "radius": 18.0},
	"heiress":     {"hp": 30, "dmg": 10, "speed": 75.0,  "reach": 150.0, "radius": 45.0},
	"guardian":    {"hp": 40, "dmg": 14, "speed": 50.0,  "reach": 160.0, "radius": 60.0},
}
const FRAMES := 4

var hp: int
var sprite := Sprite2D.new()
var sheet: Texture2D
const ROWS := {"walk": 0, "attack": 1, "death": 2}
var anim := ""
var time := 0.0
var cooldown := 0.0
var dead := false
var struck := false

func _ready() -> void:
	hp = STATS[kind]["hp"]
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	add_to_group("enemy")
	sheet = load("res://assets/characters/%s.png" % kind)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	_play("walk")
	sprite.offset = Vector2(0, -sheet.get_height() / 6.0 + 2.0)
	sprite.position = Vector2(0, 40)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = STATS[kind]["radius"]
	shape.shape = circle
	shape.position = Vector2(0, 20)
	add_child(shape)

func _play(a: String) -> void:
	if anim == a:
		return
	anim = a
	time = 0.0
	sprite.texture = sheet
	sprite.hframes = FRAMES
	sprite.vframes = 3
	sprite.frame = ROWS[a] * FRAMES

func _physics_process(delta: float) -> void:
	time += delta
	cooldown -= delta
	if dead:
		sprite.frame = ROWS[anim] * FRAMES + mini(int(time * 8), FRAMES - 1)
		if time > 0.6:
			queue_free()
		return
	sprite.frame = ROWS[anim] * FRAMES + int(time * 8) % FRAMES
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	add_collision_exception_with(player)
	var to := player.global_position - global_position
	var reach: float = STATS[kind]["reach"]
	velocity = Vector2.ZERO
	if anim == "attack":
		if not struck and time >= 0.35:
			struck = true
			AudioManager.play_random_sfx(["sword_swing1 .wav", "sword_swing2 .wav"], -6.0, 0.15)
			if to.length() <= reach + 20.0 and player.has_method("take_damage"):
				player.take_damage(STATS[kind]["dmg"])
		sprite.frame = ROWS["attack"] * FRAMES + mini(int(time * 8), FRAMES - 1)
		if time >= 0.55:
			cooldown = 1.2
			_play("walk")
		return
	if player.get("dying"):
		return  # не рубим умирающего героя
	if to.length() < detect_range:
		sprite.flip_h = to.x < 0
		if to.length() > reach - 15.0:
			velocity = to.normalized() * STATS[kind]["speed"]
		elif cooldown <= 0.0:
			struck = false
			_play("attack")
	move_and_slide()

func take_damage(amount: int = 1) -> void:
	if dead:
		return
	hp -= amount
	AudioManager.play_sfx("sword_hit1 .wav", -2.0, 0.1)
	sprite.modulate = Color(3, 3, 3)
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.25)
	if hp <= 0:
		dead = true
		AudioManager.play_on_channel("enemy_death", "enemy_die.wav", -2.0, 0.08)
		_play("death")
		died.emit()
