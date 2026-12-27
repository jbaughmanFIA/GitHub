class_name DustPuff
extends Node2D

const DUST_TEX: Texture2D = preload("res://assets/sprites/environment/dust_puff.png")

var _sprite: Sprite2D
var _elapsed: float = 0.0
var _duration: float = 0.36
var _vel: Vector2 = Vector2.ZERO


func setup(vel: Vector2 = Vector2(0.0, -14.0), start_scale: float = 0.7) -> void:
	z_index = 14
	_vel = vel
	_sprite = Sprite2D.new()
	_sprite.texture = DUST_TEX
	_sprite.scale = Vector2(start_scale, start_scale)
	add_child(_sprite)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return
	var t: float = _elapsed / _duration
	position += _vel * delta
	var s: float = lerpf(0.7, 1.45, t)
	_sprite.scale = Vector2(s, s)
	modulate.a = clampf(1.0 - t, 0.0, 1.0)
