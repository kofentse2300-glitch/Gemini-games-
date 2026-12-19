class_name Actor
extends CharacterBody3D
## Shared character logic: procedural animation, gravity, scripted walking.

var rig: Node3D
var parts := {}
var hp := 100.0
var max_hp := 100.0
var speed := 4.0
var dead := false
var radius := 0.45
var display_name := ""
var t := 0.0
var attack_t := 0.0
var attack_len := 0.35
var windup := 0.0
var hurt_t := 0.0
var kb := Vector3.ZERO
var pose := ""
var auto_on := false
var auto_target := Vector3.ZERO
var auto_speed := 3.0
var base_scale := Vector3.ONE
var float_h := 0.0
var blocking := false

func setup_rig(r: Node3D, rad := 0.4, h := 1.7) -> void:
	rig = r
	add_child(r)
	parts = r.get_meta("parts", {})
	base_scale = r.scale
	radius = rad
	collision_layer = 2
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = rad
	sh.height = h
	cs.shape = sh
	cs.position.y = h * 0.5
	add_child(cs)
	Build.blob(self, rad * 1.5)

func face(dir: Vector3, delta: float, rate := 10.0) -> void:
	if dir.length() < 0.01 or rig == null:
		return
	rig.rotation.y = lerp_angle(rig.rotation.y, atan2(dir.x, dir.z), clampf(delta * rate, 0.0, 1.0))

func facing() -> Vector3:
	return Vector3(sin(rig.rotation.y), 0.0, cos(rig.rotation.y))

func face_instant(dir: Vector3) -> void:
	if dir.length() > 0.01:
		rig.rotation.y = atan2(dir.x, dir.z)

func gravity(delta: float) -> void:
	if is_on_floor():
		velocity.y = -1.0
	else:
		velocity.y -= 24.0 * delta

func auto_dir(delta: float) -> Vector3:
	var d := auto_target - global_position
	d.y = 0.0
	if d.length() < 0.35:
		auto_on = false
		return Vector3.ZERO
	face(d, delta, 8.0)
	return d.normalized()

func walk_to(p: Vector3, spd := 3.0) -> void:
	auto_target = p
	auto_speed = spd
	auto_on = true
	var guard := 0
	while auto_on and guard < 3000:
		await get_tree().physics_frame
		guard += 1
	auto_on = false

func animate(delta: float) -> void:
	if rig == null or parts.is_empty():
		return
	var spd := Vector2(velocity.x, velocity.z).length()
	var mv := spd > 0.4 and not dead
	t += delta * (clampf(spd, 1.0, 9.0) * 1.8 if mv else 2.0)
	var sw := sin(t) * (0.8 if mv else 0.025)
	var ll: Node3D = parts.get("leg_l")
	var lr: Node3D = parts.get("leg_r")
	var al: Node3D = parts.get("arm_l")
	var ar: Node3D = parts.get("arm_r")
	var tr: Node3D = parts.get("torso")
	var hd: Node3D = parts.get("head")
	if ll: ll.rotation.x = sw
	if lr: lr.rotation.x = -sw
	if al: al.rotation = Vector3(-sw * 0.8, 0, 0.06)
	if ar: ar.rotation = Vector3(sw * 0.8, 0, -0.06)
	if tr: tr.rotation = Vector3(0.0, 0.0, 0.0)
	if hd: hd.rotation = Vector3.ZERO
	rig.position.y = float_h + (sin(t * 0.8) * 0.06 if float_h > 0.0 else 0.0)
	if windup > 0.0:
		if al: al.rotation.x = -2.6 * windup
		if ar: ar.rotation.x = -2.6 * windup
		if tr: tr.rotation.x = -0.15 * windup
	if attack_t > 0.0:
		attack_t -= delta
		var k := 1.0 - clampf(attack_t / attack_len, 0.0, 1.0)
		var s := sin(k * PI)
		if ar: ar.rotation = Vector3(-2.4 * s, 0.0, -0.2)
		if al: al.rotation = Vector3(0.6 * s, 0.0, 0.2)
		if tr: tr.rotation = Vector3(0.12 * s, 0.7 * (s - 0.4), 0.0)
	if blocking:
		if al: al.rotation = Vector3(-1.5, 0.0, 0.5)
		if ar: ar.rotation = Vector3(-1.5, 0.0, -0.5)
		if tr: tr.rotation.x = 0.12
	if hurt_t > 0.0:
		if tr: tr.rotation.x = -0.4 * (hurt_t / 0.25)
		rig.scale = base_scale * (1.0 + 0.06 * (hurt_t / 0.25))
	elif not dead:
		rig.scale = base_scale
	if pose == "slump":
		rig.position.y = -0.62
		if ll: ll.rotation.x = -1.45
		if lr: lr.rotation.x = -1.45
		if tr: tr.rotation.x = 0.35
		if hd: hd.rotation.x = 0.55
		if al: al.rotation.x = -0.4
		if ar: ar.rotation.x = -0.4
	elif pose == "kneel":
		rig.position.y = -0.3
		if ll: ll.rotation.x = -0.9
		if lr: lr.rotation.x = -0.9
		if tr: tr.rotation.x = 0.1
	if dead:
		rig.rotation.x = lerpf(rig.rotation.x, -1.45, clampf(delta * 4.0, 0.0, 1.0))
		rig.position.y = lerpf(rig.position.y, 0.15, clampf(delta * 4.0, 0.0, 1.0))
	elif pose == "lying":
		rig.position.y = 0.14
	else:
		rig.rotation.x = lerpf(rig.rotation.x, 0.0, clampf(delta * 6.0, 0.0, 1.0))

func smile(on: bool) -> void:
	var l: Node3D = parts.get("mouth_l")
	var r: Node3D = parts.get("mouth_r")
	if l and r:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(l, "rotation:z", -0.7 if on else 0.0, 0.3)
		tw.tween_property(r, "rotation:z", 0.7 if on else 0.0, 0.3)

func take_damage(_amount: float, _from := Vector3.ZERO, _force := false) -> void:
	pass
