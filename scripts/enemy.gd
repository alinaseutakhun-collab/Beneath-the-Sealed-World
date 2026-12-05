extends CharacterBody2D

const SPEED = 110.0
const SEE_RANGE = 450.0
const HIT_RANGE = 60.0
const HIT_DELAY = 1.3

const LEFT = preload("res://assets/hero/walk_left.png")
const RIGHT = preload("res://assets/hero/walk_right.png")

var hp := 3
var cooldown := 0.5
var time := 0.0
var sprite := Sprite2D.new()

func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 22.0
	shape.shape = circle
	shape.position = Vector2(0, 25)
	add_child(shape)
	sprite.texture = RIGHT
	sprite.hframes = 4
	sprite.scale = Vector2(0.5, 0.5)
	sprite.offset = Vector2(0, -0.5)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.self_modulate = Color(0.9, 0.25, 0.35)  # цвет тени
	add_child(sprite)

func _physics_process(delta: float) -> void:
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	add_collision_exception_with(player)
	cooldown -= delta
	var to: Vector2 = player.global_position - global_position
	velocity = Vector2.ZERO
	if to.length() < SEE_RANGE:
		if to.length() > HIT_RANGE - 15:
			velocity = to.normalized() * SPEED
			time += delta * 9.0
		sprite.texture = RIGHT if to.x >= 0 else LEFT
		if to.length() <= HIT_RANGE and cooldown <= 0.0:
			cooldown = HIT_DELAY
			player.take_damage(1)
	sprite.frame = int(time) % 4
	move_and_slide()

func take_damage(amount: int) -> void:
	hp -= amount
	if hp <= 0:
		queue_free()
		return
	sprite.modulate = Color(3, 3, 3)
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.25)
