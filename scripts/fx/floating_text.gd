class_name FloatingText
extends Node2D

var _label: Label
var _life: float = 0.0
var _duration: float = 0.9
var _vel: Vector2 = Vector2(0.0, -34.0)


func setup(text: String, color: Color = Color(1.0, 0.92, 0.3), font_size: int = 11, duration: float = 0.9) -> void:
	_duration = duration
	z_index = 40
	_label = Label.new()
	_label.text = text
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", font_size)
	_label.add_theme_color_override("font_color", color)
	_label.add_theme_color_override("font_outline_color", Color(0.11, 0.08, 0.19, 1.0))
	_label.add_theme_constant_override("outline_size", 3)
	_label.position = Vector2(-60, -10)
	_label.custom_minimum_size = Vector2(120, 20)
	add_child(_label)
	scale = Vector2(0.6, 0.6)


func _process(delta: float) -> void:
	_life += delta
	if _life >= _duration:
		queue_free()
		return
	var t: float = _life / _duration
	position += _vel * delta
	_vel.y *= pow(0.28, delta)
	var pop: float = 1.0 + 0.35 * maxf(0.0, 1.0 - t * 5.0)
	scale = Vector2(pop, pop)
	modulate.a = clampf(1.0 - maxf(0.0, (t - 0.55) / 0.45), 0.0, 1.0)
