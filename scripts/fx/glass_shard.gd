class_name GlassShard3D
extends Node3D

const GRAVITY: float = 24.0

var vel: Vector3 = Vector3.ZERO
var spin: Vector3 = Vector3.ZERO
var _life: float = 0.0
var _duration: float = 1.3
var _base_alpha: float = 0.85
var _mesh: MeshInstance3D


func setup(dir_xz: Vector3, speed: float, shard_color: Color = Color(0.76, 0.94, 1.0, 0.85)) -> void:
	_mesh = MeshInstance3D.new()
	var pr := PrismMesh.new()
	var s: float = randf_range(0.14, 0.32)
	pr.size = Vector3(s, s * 1.2, 0.04)
	_mesh.mesh = pr
	var mat := StandardMaterial3D.new()
	mat.albedo_color = shard_color
	_base_alpha = shard_color.a
	mat.roughness = 0.1
	mat.metallic = 0.25
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh.material_override = mat
	add_child(_mesh)

	var d: Vector3 = dir_xz.normalized() if dir_xz.length() > 0.01 else Vector3.FORWARD
	vel = Vector3(d.x * speed, randf_range(3.0, 7.5), d.z * speed)
	spin = Vector3(randf_range(-14.0, 14.0), randf_range(-14.0, 14.0), randf_range(-14.0, 14.0))
	_duration = randf_range(0.95, 1.65)


func _process(delta: float) -> void:
	_life += delta
	if _life >= _duration:
		queue_free()
		return
	vel.y -= GRAVITY * delta
	position += vel * delta
	if position.y <= 0.05:
		position.y = 0.05
		if absf(vel.y) > 1.2:
			vel.y = -vel.y * 0.42
			vel.x *= 0.72
			vel.z *= 0.72
		else:
			vel = Vector3.ZERO
			spin *= 0.4
	_mesh.rotation += spin * delta
	var t: float = _life / _duration
	var alpha: float = clampf(1.0 - maxf(0.0, (t - 0.55) / 0.45), 0.0, 1.0)
	scale = Vector3.ONE * lerpf(1.0, 0.3, maxf(0.0, (t - 0.65) / 0.35))
	var mat: StandardMaterial3D = _mesh.material_override as StandardMaterial3D
	if mat:
		mat.albedo_color.a = alpha * _base_alpha
