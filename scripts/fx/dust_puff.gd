class_name DustPuff3D
extends Node3D

var _mesh: MeshInstance3D
var _mat: StandardMaterial3D
var _elapsed: float = 0.0
var _duration: float = 0.36
var _vel: Vector3 = Vector3(0.0, 1.2, 0.0)
var _base_scale: float = 1.0


func setup(vel: Vector3 = Vector3(0.0, 1.2, 0.0), start_scale: float = 0.28) -> void:
	_vel = vel
	_base_scale = start_scale
	_mesh = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.45
	sph.height = 0.9
	sph.radial_segments = 7
	sph.rings = 5
	_mesh.mesh = sph
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.96, 0.94, 0.88, 0.82)
	_mat.roughness = 1.0
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mesh.material_override = _mat
	add_child(_mesh)
	scale = Vector3.ONE * _base_scale


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return
	var t: float = _elapsed / _duration
	position += _vel * delta
	scale = Vector3.ONE * lerpf(_base_scale, _base_scale * 2.2, t)
	_mat.albedo_color.a = clampf((1.0 - t) * 0.82, 0.0, 1.0)
