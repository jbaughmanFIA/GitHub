class_name FloatingText3D
extends Node3D

var _label: Label3D
var _life: float = 0.0
var _duration: float = 1.05
var _vel_y: float = 2.4


func setup(text: String, color: Color = Color(1.0, 0.92, 0.3), font_size: int = 44, duration: float = 1.05) -> void:
	_duration = duration
	_label = Label3D.new()
	_label.text = text
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = font_size
	_label.pixel_size = 0.0085
	_label.modulate = color
	_label.outline_modulate = Color(0.09, 0.06, 0.16, 1.0)
	_label.outline_size = 12
	_label.render_priority = 20
	add_child(_label)
	scale = Vector3.ONE * 0.55


func _process(delta: float) -> void:
	_life += delta
	if _life >= _duration:
		queue_free()
		return
	var t: float = _life / _duration
	position.y += _vel_y * delta
	_vel_y *= pow(0.28, delta)
	var pop: float = 1.0 + 0.35 * maxf(0.0, 1.0 - t * 4.5)
	scale = Vector3.ONE * pop
	var alpha: float = clampf(1.0 - maxf(0.0, (t - 0.55) / 0.45), 0.0, 1.0)
	_label.modulate.a = alpha
	_label.outline_modulate.a = alpha
