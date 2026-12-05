extends Node

# музыка не громче этого уровня (минус = тише), чтобы не заглушала шаги и звуки
const MUSIC_MAX_DB := -18.0
# один и тот же звук не играет больше стольких раз одновременно (меньше каши)
const MAX_SAME_SFX := 2
# за сколько секунд музыка плавно затихает и включается при смене комнаты
const FADE_TIME := 0.8

# где начинается каждый участок карты (так же, как в main.gd)
# 0 пробуждение, 1 коридор, 2 город, 3 коридор, 4 архив,
# 5 инкубатор, 6 коридор палача, 7 междумирье, 8 арена, 9 сердце
const AREA_STARTS := [0.0, 1920.0, 3020.0, 4940.0, 6040.0, 7960.0, 9880.0, 10980.0, 12900.0, 14400.0, 16320.0]

# музыка каждого участка: имя файла из папки sounds или "" (тишина)
# Чтобы у комнаты была своя музыка, положи файл в sounds и впиши его имя на нужное место
const AREA_MUSIC := [
	"ambient_hall .wav",  # 0 пробуждение
	"",                   # 1 коридор
	"ambient_hall .wav",  # 2 город
	"",                   # 3 коридор
	"ambient_hall .wav",  # 4 архив
	"ambient_hall .wav",  # 5 инкубатор
	"",                   # 6 коридор палача
	"ambient_hall .wav",  # 7 междумирье
	"",                   # 8 арена
	"ambient_hall .wav",  # 9 сердце
]

# звуки, которые загружаются заранее, чтобы не было задержки при первом проигрывании
# (если такого файла нет, он просто пропускается)
const PRELOAD_SFX := [
	"step1 .wav", "step2 .wav", "step3 .wav",
	"sword_swing1 .wav", "sword_swing2 .wav", "sword_hit1 .wav",
	"note_pickup .wav", "mechanism .wav", "door.wav", "enemy_die.wav",
	"click.wav",
]

var music_player := AudioStreamPlayer.new()
var current_music_path := ""   # что играет сейчас
var target_music_path := ""    # что должно играть в этой комнате
var game_music_on := false     # музыка включена (после нажатия «Играть»)
var current_area := -1
var fade_tween: Tween
var sfx_cache := {}
var sfx_active := {}           # сколько копий каждого звука играет прямо сейчас
var channels := {}  # по одному плееру на канал: "steps", "enemy_death"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(music_player)
	music_player.bus = "Music" if AudioServer.get_bus_index("Music") >= 0 else "Master"
	preload_sfx()

func preload_sfx() -> void:
	for file_name in PRELOAD_SFX:
		var path: String = "res://assets/sounds/" + str(file_name)
		if ResourceLoader.exists(path) and not sfx_cache.has(path):
			sfx_cache[path] = _without_loop(load(path))

# ---------- МУЗЫКА ПО КОМНАТАМ ----------

func _process(_delta: float) -> void:
	if not game_music_on:
		return
	var scene := get_tree().current_scene
	if scene == null:
		return
	var player: Node2D = scene.get_node_or_null("Player")
	if player == null:
		return
	var area := _area_at(player.position.x)
	if area != current_area:
		current_area = area
		var file_name: String = AREA_MUSIC[area]
		_play_area_music(file_name)

func _area_at(x: float) -> int:
	var i := 0
	while i < AREA_STARTS.size() - 2 and x >= AREA_STARTS[i + 1]:
		i += 1
	return i

# плавно меняет музыку при входе в другую комнату
func _play_area_music(file_name: String) -> void:
	var wanted: String = "" if file_name == "" else "res://assets/sounds/" + file_name
	if wanted == target_music_path:
		return
	target_music_path = wanted
	if fade_tween:
		fade_tween.kill()
	# вернулись к той же музыке, пока она затихала: просто делаем громче
	if wanted != "" and wanted == current_music_path and music_player.playing:
		fade_tween = create_tween()
		fade_tween.tween_property(music_player, "volume_db", MUSIC_MAX_DB, FADE_TIME)
		return
	fade_tween = create_tween()
	if music_player.playing:
		fade_tween.tween_property(music_player, "volume_db", -60.0, FADE_TIME)
	fade_tween.tween_callback(_start_area_track.bind(wanted))

func _start_area_track(path: String) -> void:
	if path == "":
		music_player.stop()
		current_music_path = ""
		return
	if not ResourceLoader.exists(path):
		push_warning("Нет музыки: " + path)
		music_player.stop()
		current_music_path = ""
		return
	music_player.stream = load(path)
	music_player.volume_db = -60.0
	music_player.play()
	current_music_path = path
	fade_tween = create_tween()
	fade_tween.tween_property(music_player, "volume_db", MUSIC_MAX_DB, FADE_TIME)

# main.gd вызывает это при нажатии «Играть»: включает музыку по комнатам
func play_music(file_name: String, volume_db: float = -4.0) -> void:
	var path = "res://assets/sounds/" + file_name
	game_music_on = true
	target_music_path = path
	music_player.volume_db = minf(volume_db, MUSIC_MAX_DB)
	if current_music_path == path and music_player.playing:
		return
	if not ResourceLoader.exists(path):
		push_warning("Нет музыки: " + path)
		return
	music_player.stream = load(path)
	music_player.play()
	current_music_path = path
	# после старта музыка сама подстроится под комнату, где стоит героиня
	current_area = -1

func stop_music() -> void:
	game_music_on = false
	target_music_path = ""
	if fade_tween:
		fade_tween.kill()
	music_player.stop()
	current_music_path = ""

# ---------- ЗВУКОВЫЕ ЭФФЕКТЫ ----------

func play_sfx(file_name: String, volume_db: float = 0.0, pitch_random: float = 0.0) -> void:
	var path = "res://assets/sounds/" + file_name
	if not ResourceLoader.exists(path):
		push_warning("Звук не найден: " + path)
		return
	# слишком много одинаковых звуков сразу превращаются в кашу
	if int(sfx_active.get(path, 0)) >= MAX_SAME_SFX:
		return
	sfx_active[path] = int(sfx_active.get(path, 0)) + 1
	if not sfx_cache.has(path):
		sfx_cache[path] = _without_loop(load(path))
	var stream: AudioStream = sfx_cache[path]
	var player := AudioStreamPlayer.new()
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	player.stream = stream
	player.volume_db = volume_db
	if pitch_random > 0.0:
		player.pitch_scale = randf_range(1.0 - pitch_random, 1.0 + pitch_random)
	add_child(player)
	player.finished.connect(func():
		sfx_active[path] = maxi(int(sfx_active.get(path, 1)) - 1, 0)
		player.queue_free())
	player.play()

# Эффект должен прозвучать один раз: зацикленный звук никогда не посылает
# finished, играет бесконечно, и его плеер не удаляется.
func _without_loop(source: AudioStream) -> AudioStream:
	var copy: AudioStream = source.duplicate()  # оригинал не трогаем
	if copy is AudioStreamWAV:
		copy.loop_mode = AudioStreamWAV.LOOP_DISABLED
	elif copy is AudioStreamOggVorbis or copy is AudioStreamMP3:
		copy.loop = false
	return copy

# Звук в канале всегда один: новый сразу обрывает предыдущий.
func play_on_channel(channel: String, file_name: String, volume_db: float = 0.0, pitch_random: float = 0.0) -> void:
	var path = "res://assets/sounds/" + file_name
	if not ResourceLoader.exists(path):
		push_warning("Звук не найден: " + path)
		return
	if not sfx_cache.has(path):
		sfx_cache[path] = _without_loop(load(path))
	if not channels.has(channel):
		var new_player := AudioStreamPlayer.new()
		new_player.process_mode = Node.PROCESS_MODE_PAUSABLE  # замолкает на паузе и в диалогах
		new_player.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		add_child(new_player)
		channels[channel] = new_player
	var player: AudioStreamPlayer = channels[channel]
	player.stream = sfx_cache[path]
	player.volume_db = volume_db
	player.pitch_scale = randf_range(1.0 - pitch_random, 1.0 + pitch_random)
	player.play()

func stop_channel(channel: String) -> void:
	if channels.has(channel):
		channels[channel].stop()

func play_random_sfx(file_names: Array, volume_db: float = 0.0, pitch_random: float = 0.08) -> void:
	if file_names.is_empty():
		return
	play_sfx(file_names[randi() % file_names.size()], volume_db, pitch_random)
