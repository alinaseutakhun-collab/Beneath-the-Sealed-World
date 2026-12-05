extends Sprite2D

@export var frames: int = 4
@export var fps: float = 6.0

var time := 0.0

func _ready() -> void:
	hframes = frames
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	time += delta
	frame = int(time * fps) % frames
