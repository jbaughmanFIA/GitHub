extends Node

const SFX_POOL_SIZE: int = 12
const AUDIO_FILES: Dictionary = {
	"kick_light": "res://assets/audio/sfx_kick_light.wav",
	"kick_heavy": "res://assets/audio/sfx_kick_heavy.wav",
	"dash": "res://assets/audio/sfx_dash.wav",
	"glass_crack": "res://assets/audio/sfx_glass_crack.wav",
	"glass_shatter": "res://assets/audio/sfx_glass_shatter.wav",
	"bounce": "res://assets/audio/sfx_bounce.wav",
	"pet_boing": "res://assets/audio/sfx_pet_boing.wav",
	"score_pop": "res://assets/audio/sfx_score_pop.wav",
	"timer_tick": "res://assets/audio/sfx_timer_tick.wav",
	"win": "res://assets/audio/sfx_win.wav",
	"lose": "res://assets/audio/sfx_lose.wav",
	"phone_ring": "res://assets/audio/sfx_phone_ring.wav",
	"phone_busy": "res://assets/audio/sfx_phone_busy.wav",
	"mcd_yes": "res://assets/audio/sfx_mcd_yes.wav",
	"mcd_no": "res://assets/audio/sfx_mcd_no.wav",
	"kitten_pop": "res://assets/audio/sfx_kitten_pop.wav",
	"easter_egg": "res://assets/audio/sfx_easter_egg.wav",
	"charge_loop": "res://assets/audio/sfx_charge_loop.wav",
	"bgm_house_blitz": "res://assets/audio/bgm_house_blitz.wav",
}

var _streams: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _bgm_player: AudioStreamPlayer
var _charge_player: AudioStreamPlayer
var _bgm_should_play: bool = false
var _charge_should_play: bool = false
var _is_headless: bool = false


func _ready() -> void:
	_is_headless = DisplayServer.get_name() == "headless"
	for key in AUDIO_FILES.keys():
		var path: String = AUDIO_FILES[key]
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path)
			if stream is AudioStreamWAV and (key == "bgm_house_blitz" or key == "charge_loop"):
				var wav: AudioStreamWAV = stream.duplicate()
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_begin = 0
				wav.loop_end = _estimate_wav_samples(wav)
				_streams[key] = wav
			else:
				_streams[key] = stream

	for _i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_pool.append(p)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.volume_db = -10.0
	_bgm_player.finished.connect(_on_bgm_finished)
	add_child(_bgm_player)

	_charge_player = AudioStreamPlayer.new()
	_charge_player.volume_db = -11.0
	_charge_player.finished.connect(_on_charge_finished)
	add_child(_charge_player)


func _estimate_wav_samples(wav: AudioStreamWAV) -> int:
	var byte_count: int = wav.data.size()
	if byte_count <= 0:
		return 0
	var channels: int = 2 if wav.stereo else 1
	var bytes_per_sample: int = 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
	return int(byte_count / max(1, channels * bytes_per_sample))


func play_sfx(sfx_name: String, pitch_scale: float = 1.0, volume_db: float = -4.0) -> void:
	if _is_headless:
		return
	var stream: AudioStream = _streams.get(sfx_name, null)
	if stream == null or _sfx_pool.is_empty():
		return
	var player: AudioStreamPlayer = _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	player.stream = stream
	player.pitch_scale = pitch_scale
	player.volume_db = volume_db
	player.play()


func play_bgm() -> void:
	_bgm_should_play = true
	if _is_headless:
		return
	var stream: AudioStream = _streams.get("bgm_house_blitz", null)
	if stream == null:
		return
	if _bgm_player.stream != stream:
		_bgm_player.stream = stream
	_bgm_player.pitch_scale = 1.0
	if not _bgm_player.playing:
		_bgm_player.play()


func stop_bgm() -> void:
	_bgm_should_play = false
	if _bgm_player:
		_bgm_player.stop()


func set_bgm_urgency(level: int) -> void:
	if _bgm_player == null:
		return
	match level:
		0:
			_bgm_player.pitch_scale = 1.0
		1:
			_bgm_player.pitch_scale = 1.06
		_:
			_bgm_player.pitch_scale = 1.13


func start_charge_hum() -> void:
	_charge_should_play = true
	if _is_headless:
		return
	var stream: AudioStream = _streams.get("charge_loop", null)
	if stream == null:
		return
	if _charge_player.stream != stream:
		_charge_player.stream = stream
	_charge_player.pitch_scale = 0.85
	_charge_player.volume_db = -14.0
	if not _charge_player.playing:
		_charge_player.play()


func update_charge_hum(ratio: float) -> void:
	if _charge_player == null or not _charge_should_play:
		return
	var r: float = clampf(ratio, 0.0, 1.0)
	_charge_player.pitch_scale = lerpf(0.85, 1.75, r)
	_charge_player.volume_db = lerpf(-14.0, -7.0, r)


func stop_charge_hum() -> void:
	_charge_should_play = false
	if _charge_player:
		_charge_player.stop()


func _on_bgm_finished() -> void:
	if _bgm_should_play and not _is_headless and _bgm_player.stream != null:
		_bgm_player.play()


func _on_charge_finished() -> void:
	if _charge_should_play and not _is_headless and _charge_player.stream != null:
		_charge_player.play()
