class_name KickBurst3D
extends Node3D

var _elapsed: float = 0.0
var _duration: float = 0.20
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _spikes: Array[MeshInstance3D] = []


func setup(aim_dir: Vector3, is_charged: bool = false) -> void:
	_duration = 0.24 if is_charged else 0.16
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.24
	torus.outer_radius = 0.36
	torus.rings = 10
	torus.ring_segments = 6
	_ring.mesh = torus
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.albedo_color = Color(1.0, 0.88, 0.22, 0.92) if is_charged else Color(1.0, 1.0, 0.92, 0.88)
	_ring_mat.emission_enabled = true
	_ring_mat.emission = Color(1.0, 0.65, 0.12) if is_charged else Color(1.0, 0.92, 0.55)
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring.material_override = _ring_mat
	add_child(_ring)

	if aim_dir.length() > 0.01:
		rotation.y = atan2(aim_dir.x, aim_dir.z)
	_ring.rotation.x = PI * 0.5

	var spike_count: int = 6 if is_charged else 4
	for i in range(spike_count):
		var sp := MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(0.14, 0.36 if is_charged else 0.24, 0.06)
		sp.mesh = pr
		sp.material_override = _ring_mat
		var a: float = i * TAU / float(spike_count)
		sp.position = Vector3(cos(a) * 0.26, sin(a) * 0.26, 0.0)
		sp.rotation.z = a - PI * 0.5
		add_child(sp)
		_spikes.append(sp)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return
	var t: float = _elapsed / _duration
	var s: float = lerpf(0.55, 2.25, t)
	_ring.scale = Vector3(s, 1.0, s)
	for sp in _spikes:
		sp.position *= (1.0 + delta * 9.0)
	_ring_mat.albedo_color.a = clampf(1.0 - t, 0.0, 1.0)
