class_name KickBurst
extends Node2D

const BURST_TEX: Texture2D = preload("res://assets/sprites/player/kick_fx.png")

var _sprite: Sprite2D
var _elapsed: float = 0.0
var _duration: float = 0.16


func setup(aim_dir: Vector2, is_charged: bool = false) -> void:
	z_index = 26
	_sprite = Sprite2D.new()
	_sprite.texture = BURST_TEX
	_sprite.hframes = 4
	_sprite.frame = 0
	var s: float = 1.45 if is_charged else 0.95
	_sprite.scale = Vector2(s, s)
	_sprite.rotation = aim_dir.angle()
	add_child(_sprite)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return
	var idx: int = clampi(int((_elapsed / _duration) * 4.0), 0, 3)
	_sprite.frame = idx
