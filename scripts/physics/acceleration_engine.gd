class_name AccelerationEngine
extends RefCounted

# Smooth Super Mario 64–inspired kinematic acceleration engine:
#   - Smooth ramp-up acceleration & deceleration (no instant binary snaps)
#   - Continuous sprint momentum build-up (feeds into kick power!)
#   - Curved turning traction & sharp-reversal skid detection
#   - Frame-rate-independent exponential damping helpers for camera/animation
#   - Lean forward & banking roll angles driven by actual acceleration vector

@export var max_speed: float = 6.8
@export var sprint_bonus_mult: float = 1.24
@export var sprint_ramp_time: float = 0.85
@export var accel_rate: float = 22.0
@export var decel_rate: float = 26.0
@export var turn_traction: float = 14.5
@export var skid_dot_threshold: float = -0.45
@export var max_lean_rad: float = 0.22
@export var max_bank_rad: float = 0.26

var velocity: Vector3 = Vector3.ZERO
var speed: float = 0.0
var speed_ratio: float = 0.0
var sprint_ratio: float = 0.0
var is_skidding: bool = false
var lean_forward: float = 0.0
var bank_roll: float = 0.0

var _prev_velocity: Vector3 = Vector3.ZERO
var _run_time: float = 0.0


func reset() -> void:
	velocity = Vector3.ZERO
	_prev_velocity = Vector3.ZERO
	speed = 0.0
	speed_ratio = 0.0
	sprint_ratio = 0.0
	is_skidding = false
	lean_forward = 0.0
	bank_roll = 0.0
	_run_time = 0.0


func apply_impulse(impulse_xz: Vector3) -> void:
	var flat := Vector3(impulse_xz.x, 0.0, impulse_xz.z)
	velocity += flat
	speed = velocity.length()
	speed_ratio = clampf(speed / maxf(0.01, max_speed), 0.0, 1.8)


func get_kick_momentum_mult() -> float:
	return 1.0 + sprint_ratio * 0.24


func step_xz(input_dir: Vector3, delta: float, speed_mult: float = 1.0) -> Vector3:
	if delta <= 0.0:
		return velocity

	_prev_velocity = velocity
	var flat_in := Vector3(input_dir.x, 0.0, input_dir.z)
	var in_mag: float = minf(1.0, flat_in.length())
	is_skidding = false

	if in_mag > 0.05:
		var target_dir: Vector3 = flat_in.normalized()
		var cur_spd: float = velocity.length()
		var cur_dir: Vector3 = velocity / cur_spd if cur_spd > 0.05 else target_dir

		# Detect sharp 180-degree Mario 64 skid reversal while sprinting!
		var alignment: float = cur_dir.dot(target_dir)
		if cur_spd > max_speed * 0.55 and alignment < skid_dot_threshold:
			is_skidding = true
			_run_time = maxf(0.0, _run_time - delta * 2.2)
		elif speed_mult >= 0.95 and alignment > 0.45:
			_run_time = minf(sprint_ramp_time, _run_time + delta * in_mag)
		else:
			_run_time = maxf(0.0, _run_time - delta * 1.1)

		sprint_ratio = clampf(_run_time / maxf(0.01, sprint_ramp_time), 0.0, 1.0)
		var eff_max: float = max_speed * speed_mult * lerpf(1.0, sprint_bonus_mult, sprint_ratio)
		var target_vel: Vector3 = target_dir * (eff_max * in_mag)

		# Smooth turn traction curves momentum instead of snapping sharply
		if cur_spd > 0.35:
			var blended_spd: float = move_toward(cur_spd, target_vel.length(), (decel_rate if is_skidding else accel_rate) * delta)
			if is_skidding:
				velocity = velocity.move_toward(target_vel, decel_rate * 1.25 * delta)
			else:
				var turned_dir: Vector3 = exp_damp_vec3(cur_dir, target_dir, turn_traction, delta).normalized()
				velocity = turned_dir * blended_spd
		else:
			velocity = velocity.move_toward(target_vel, accel_rate * delta)
	else:
		_run_time = maxf(0.0, _run_time - delta * 2.4)
		sprint_ratio = clampf(_run_time / maxf(0.01, sprint_ramp_time), 0.0, 1.0)
		velocity = velocity.move_toward(Vector3.ZERO, decel_rate * delta)

	velocity.y = 0.0
	speed = velocity.length()
	speed_ratio = clampf(speed / maxf(0.01, max_speed), 0.0, 1.5)

	# Compute organic SM64 forward pitch lean & lateral corner banking!
	var target_lean: float = clampf(speed_ratio * 0.16 + sprint_ratio * 0.08, 0.0, max_lean_rad)
	var target_bank: float = 0.0
	if speed > 0.3:
		var fwd: Vector3 = velocity / speed
		var accel_vec: Vector3 = (velocity - _prev_velocity) / delta
		var right := Vector3(fwd.z, 0.0, -fwd.x)
		var lat_accel: float = accel_vec.dot(right)
		target_bank = clampf(-lat_accel * 0.012, -max_bank_rad, max_bank_rad)
		if is_skidding:
			target_lean = -max_lean_rad * 0.85

	lean_forward = exp_damp(lean_forward, target_lean, 12.0, delta)
	bank_roll = exp_damp(bank_roll, target_bank, 10.0, delta)
	return velocity


static func exp_damp(current: float, target: float, sharpness: float, delta: float) -> float:
	if delta <= 0.0:
		return current
	var alpha: float = 1.0 - exp(-sharpness * delta)
	return lerpf(current, target, alpha)


static func exp_damp_vec3(current: Vector3, target: Vector3, sharpness: float, delta: float) -> Vector3:
	if delta <= 0.0:
		return current
	var alpha: float = 1.0 - exp(-sharpness * delta)
	return current.lerp(target, alpha)


static func exp_damp_angle(current: float, target: float, sharpness: float, delta: float) -> float:
	if delta <= 0.0:
		return current
	var alpha: float = 1.0 - exp(-sharpness * delta)
	return lerp_angle(current, target, alpha)
