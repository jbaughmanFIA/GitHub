class_name GlassShard
extends Node2D

const SHARD_TEX: Texture2D = preload("res://assets/sprites/environment/glass_shard.png")
const GRAVITY: float = 540.0

var vel_xy: Vector2 = Vector2.ZERO
var z_height: float = 8.0
var vel_z: float = 80.0
var spin: float = 8.0
var _life: float = 0.0
var _duration: float = 1.4
var _sprite: Sprite2D


func setup(dir: Vector2, speed: float) -> void:
	z_index = 24
	_sprite = Sprite2D.new()
	_sprite.texture = SHARD_TEX
	var s: float = randf_range(0.75, 1.35)
	_sprite.scale = Vector2(s, s)
	_sprite.rotation = randf() * TAU
	add_child(_sprite)
	vel_xy = dir.normalized() * speed
	z_height = randf_range(6.0, 16.0)
	vel_z = randf_range(70.0, 185.0)
	spin = randf_range(-16.0, 16.0)
	_duration = randf_range(1.1, 1.8)


func _process(delta: float) -> void:
	_life += delta
	if _life >= _duration:
		queue_free()
		return
	position += vel_xy * delta
	vel_xy *= pow(0.35, delta)
	vel_z -= GRAVITY * delta
	z_height += vel_z * delta
	if z_height <= 0.0:
		z_height = 0.0
		if absf(vel_z) > 35.0:
			vel_z = -vel_z * 0.42
		else:
			vel_z = 0.0
			vel_xy *= 0.65
			spin *= 0.5
	_sprite.position = Vector2(0.0, -z_height)
	_sprite.rotation += spin * delta
	var t: float = _life / _duration
	modulate.a = clampf(1.0 - maxf(0.0, (t - 0.6) / 0.4), 0.0, 1.0)
