class_name Build
extends RefCounted
## Procedural models: materials, primitives, humanoid rigs, gods, demons, props.

static var _cache := {}
static var _tex := {}

# ---------------- materials ----------------
static func M(c: Color, r := 0.7, m := 0.0) -> StandardMaterial3D:
	var key := "m%s_%s_%s" % [c.to_html(), r, m]
	if _cache.has(key):
		return _cache[key]
	var mt := StandardMaterial3D.new()
	mt.albedo_color = c
	mt.roughness = r
	mt.metallic = m
	_cache[key] = mt
	return mt

static func glow(c: Color, e := 2.0) -> StandardMaterial3D:
	var key := "g%s_%s" % [c.to_html(), e]
	if _cache.has(key):
		return _cache[key]
	var mt := StandardMaterial3D.new()
	mt.albedo_color = c.darkened(0.5)
	mt.emission_enabled = true
	mt.emission = c
	mt.emission_energy_multiplier = e
	mt.roughness = 0.4
	_cache[key] = mt
	return mt

static func ghost(c: Color, a := 0.5, e := 1.5) -> StandardMaterial3D:
	var key := "t%s_%s_%s" % [c.to_html(), a, e]
	if _cache.has(key):
		return _cache[key]
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(c.r, c.g, c.b, a)
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.emission_enabled = true
	mt.emission = c
	mt.emission_energy_multiplier = e
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cache[key] = mt
	return mt

static func tex_mat(c1: Color, c2: Color, freq := 0.02, rough := 0.9, nstr := 3.0, tile := 0.12) -> StandardMaterial3D:
	var key := "x%s_%s_%s_%s_%s_%s" % [c1.to_html(), c2.to_html(), freq, rough, nstr, tile]
	if _tex.has(key):
		return _tex[key]
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = 4
	var g := Gradient.new()
	g.colors = PackedColorArray([c1, c2])
	g.offsets = PackedFloat32Array([0.0, 1.0])
	var t := NoiseTexture2D.new()
	t.noise = n
	t.width = 256
	t.height = 256
	t.seamless = true
	t.color_ramp = g
	var nt := NoiseTexture2D.new()
	nt.noise = n
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = nstr
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = t
	mt.normal_enabled = true
	mt.normal_texture = nt
	mt.roughness = rough
	mt.uv1_triplanar = true
	mt.uv1_scale = Vector3(tile, tile, tile)
	_tex[key] = mt
	return mt

# ---------------- primitives ----------------
static func mi(parent: Node, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.position = pos
	n.rotation = rot
	n.scale = scl
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = 140.0
	parent.add_child(n)
	return n

static func sph(parent: Node, r: float, mat: Material, pos := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	return mi(parent, s, mat, pos, Vector3.ZERO, scl)

static func cap(parent: Node, r: float, h: float, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(h, r * 2.01)
	c.radial_segments = 12
	c.rings = 4
	return mi(parent, c, mat, pos, rot, scl)

static func box(parent: Node, size: Vector3, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return mi(parent, b, mat, pos, rot)

static func cyl(parent: Node, rt: float, rb: float, h: float, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, seg := 16) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return mi(parent, c, mat, pos, rot)

static func cone(parent: Node, r: float, h: float, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	return cyl(parent, 0.0, r, h, mat, pos, rot, 10)

static func tor(parent: Node, inner: float, outer: float, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 20
	t.ring_segments = 8
	return mi(parent, t, mat, pos, rot)

static func light(parent: Node, col: Color, energy: float, rng: float, pos := Vector3.ZERO) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.position = pos
	parent.add_child(l)
	return l

static func fx(parent: Node, color: Color, amount := 24, life := 1.5, vel := 1.0, size := 0.08, grav := Vector3(0, 1.0, 0), pos := Vector3.ZERO, spread := 180.0, one_shot := false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.4
	p.direction = Vector3.UP
	p.spread = spread
	p.initial_velocity_min = vel * 0.5
	p.initial_velocity_max = vel
	p.gravity = grav
	p.scale_amount_min = size
	p.scale_amount_max = size * 1.7
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 6
	sm.rings = 3
	sm.material = glow(color, 3.0)
	p.mesh = sm
	p.position = pos
	p.one_shot = one_shot
	p.explosiveness = 0.9 if one_shot else 0.0
	parent.add_child(p)
	p.emitting = true
	return p

# ---------------- humanoid rig ----------------
static func humanoid(o: Dictionary) -> Node3D:
	var skin: Color = o.get("skin", Color(0.8, 0.6, 0.5))
	var cloth: Color = o.get("cloth", Color(0.3, 0.3, 0.3))
	var pants: Color = o.get("pants", cloth.darkened(0.25))
	var sh: float = o.get("shoulder", 0.25)
	var lr: float = o.get("limb", 0.065)
	var th: float = o.get("torso", 0.5)
	var ll: float = o.get("legs", 0.8)
	var hr: float = o.get("head", 0.115)
	var bare: bool = o.get("bare", false)
	var face: bool = o.get("face", true)
	var hair = o.get("hair", null)
	var abs_on: bool = o.get("abs", false)
	var skinm := M(skin, 0.5)
	var clothm := M(cloth, 0.85)
	var pantsm := M(pants, 0.85)
	var rig := Node3D.new()
	rig.name = "Rig"
	var parts := {}
	# legs
	for side in [-1, 1]:
		var leg := Node3D.new()
		leg.position = Vector3(side * sh * 0.42, ll, 0)
		rig.add_child(leg)
		cap(leg, lr * 1.3, ll * 0.58, pantsm, Vector3(0, -ll * 0.27, 0))
		cap(leg, lr * 1.0, ll * 0.58, pantsm, Vector3(0, -ll * 0.72, 0))
		box(leg, Vector3(lr * 2.1, lr * 1.3, lr * 3.6), M(Color(0.14, 0.1, 0.08), 0.8), Vector3(0, -ll + lr * 0.65, lr * 0.9))
		parts["leg_l" if side < 0 else "leg_r"] = leg
	var hip := Node3D.new()
	hip.position = Vector3(0, ll, 0)
	rig.add_child(hip)
	parts["hip"] = hip
	box(hip, Vector3(sh * 1.6, 0.15, 0.22), pantsm, Vector3(0, 0.0, 0))
	var torso := Node3D.new()
	hip.add_child(torso)
	parts["torso"] = torso
	var chestm: StandardMaterial3D = skinm if bare else clothm
	cap(torso, 0.15, th * 0.7, chestm, Vector3(0, th * 0.25, 0), Vector3.ZERO, Vector3(sh * 5.0, 1.0, 1.15))
	sph(torso, 0.5, chestm, Vector3(0, th * 0.72, 0), Vector3(sh * 2.25, th * 0.68, 0.4))
	if bare:
		for sd in [-1, 1]:
			sph(torso, 0.1, skinm, Vector3(sd * sh * 0.5, th * 0.78, 0.1), Vector3(1.2, 0.9, 0.8))
		if abs_on:
			for row in 3:
				for sd2 in [-1, 1]:
					sph(torso, 0.045, skinm, Vector3(sd2 * 0.05, th * (0.52 - row * 0.12), 0.14), Vector3(1.0, 0.8, 0.5))
	# neck + head
	cyl(torso, hr * 0.42, hr * 0.5, 0.1, skinm, Vector3(0, th * 1.02, 0))
	var head := Node3D.new()
	head.position = Vector3(0, th * 1.02 + hr * 1.0, 0)
	torso.add_child(head)
	parts["head"] = head
	sph(head, hr, skinm, Vector3.ZERO, Vector3(1.0, 1.08, 1.0))
	if face:
		for sd3 in [-1, 1]:
			sph(head, hr * 0.2, M(Color(0.95, 0.95, 0.95), 0.3), Vector3(sd3 * hr * 0.38, hr * 0.1, hr * 0.84), Vector3(1.0, 1.0, 0.5))
			sph(head, hr * 0.11, M(Color(0.08, 0.05, 0.04), 0.2), Vector3(sd3 * hr * 0.38, hr * 0.1, hr * 0.95), Vector3(1.0, 1.0, 0.5))
			box(head, Vector3(hr * 0.5, hr * 0.07, hr * 0.12), M(skin.darkened(0.45), 0.7), Vector3(sd3 * hr * 0.38, hr * 0.38, hr * 0.88), Vector3(0, 0, sd3 * -0.12))
			sph(head, hr * 0.18, skinm, Vector3(sd3 * hr * 0.98, 0, 0), Vector3(0.4, 1.0, 0.7))
		sph(head, hr * 0.13, skinm, Vector3(0, -hr * 0.12, hr * 0.98), Vector3(1.0, 1.1, 0.9))
		# mouth that can smile
		var mouth := Node3D.new()
		mouth.position = Vector3(0, -hr * 0.5, hr * 0.9)
		head.add_child(mouth)
		var mm := M(Color(0.25, 0.08, 0.08), 0.6)
		box(mouth, Vector3(hr * 0.5, hr * 0.07, hr * 0.06), mm)
		for sd4 in [-1, 1]:
			var hinge := Node3D.new()
			hinge.position = Vector3(sd4 * hr * 0.25, 0, 0)
			mouth.add_child(hinge)
			box(hinge, Vector3(hr * 0.25, hr * 0.07, hr * 0.06), mm, Vector3(sd4 * hr * 0.12, 0, 0))
			parts["mouth_l" if sd4 < 0 else "mouth_r"] = hinge
	if hair != null:
		var hm := M(hair, 0.8)
		sph(head, hr * 1.06, hm, Vector3(0, hr * 0.28, -hr * 0.1), Vector3(1.0, 0.8, 1.0))
		for k in 7:
			var a := TAU * k / 7.0
			cone(head, hr * 0.2, hr * 0.7, hm, Vector3(sin(a) * hr * 0.6, hr * 0.95, cos(a) * hr * 0.55), Vector3(cos(a) * 0.5, 0, -sin(a) * 0.5))
	# arms
	for side2 in [-1, 1]:
		var arm := Node3D.new()
		arm.position = Vector3(side2 * sh * 1.12, th * 0.93, 0)
		torso.add_child(arm)
		sph(arm, lr * 1.8, skinm if bare else clothm)
		cap(arm, lr * 1.35, 0.34, skinm, Vector3(0, -0.17, 0))
		cap(arm, lr * 1.2, 0.34, skinm, Vector3(0, -0.46, 0))
		sph(arm, lr * 1.35, skinm, Vector3(0, -0.64, 0))
		var hand := Node3D.new()
		hand.position = Vector3(0, -0.64, 0)
		arm.add_child(hand)
		parts["arm_l" if side2 < 0 else "arm_r"] = arm
		parts["hand_l" if side2 < 0 else "hand_r"] = hand
	rig.set_meta("parts", parts)
	return rig

static func hero() -> Node3D:
	var rig := humanoid({"skin": Color(0.74, 0.54, 0.42), "cloth": Color(0.32, 0.25, 0.18), "pants": Color(0.28, 0.22, 0.16), "bare": true, "abs": true,
		"shoulder": 0.28, "limb": 0.078, "torso": 0.5, "legs": 0.76, "head": 0.122, "hair": Color(0.07, 0.05, 0.04)})
	var p: Dictionary = rig.get_meta("parts")
	var torso: Node3D = p.torso
	var metal := M(Color(0.16, 0.16, 0.18), 0.45, 0.9)
	var rune := glow(Color(1.0, 0.3, 0.2), 1.5)
	var collar := Node3D.new()
	collar.position = Vector3(0, 0.5 * 1.02 - 0.01, 0)
	torso.add_child(collar)
	tor(collar, 0.075, 0.115, metal)
	box(collar, Vector3(0.05, 0.03, 0.02), rune, Vector3(0, 0, 0.115))
	p["collar"] = collar
	for sd in [-1, 1]:
		var arm: Node3D = p["arm_l" if sd < 0 else "arm_r"]
		var cuff := Node3D.new()
		cuff.position = Vector3(0, -0.5, 0)
		arm.add_child(cuff)
		tor(cuff, 0.085, 0.125, metal)
		box(cuff, Vector3(0.04, 0.03, 0.02), rune, Vector3(0, 0, 0.125))
		# chain link
		tor(cuff, 0.012, 0.03, metal, Vector3(0, -0.05, 0.1), Vector3(PI / 2.0, 0, 0))
		p["cuff_l" if sd < 0 else "cuff_r"] = cuff
	# loincloth rags
	box(p.hip, Vector3(0.42, 0.3, 0.05), M(Color(0.3, 0.22, 0.15), 0.95), Vector3(0, -0.16, 0.12))
	# ragged scars
	box(torso, Vector3(0.012, 0.22, 0.01), M(Color(0.5, 0.3, 0.25), 0.7), Vector3(0.1, 0.42, 0.172), Vector3(0, 0, 0.5))
	rig.scale = Vector3.ONE
	return rig

static func slave(i: int) -> Node3D:
	var tones := [Color(0.55, 0.4, 0.3), Color(0.7, 0.52, 0.4), Color(0.4, 0.28, 0.22), Color(0.82, 0.65, 0.5)]
	return humanoid({"skin": tones[i % 4], "cloth": Color(0.4, 0.34, 0.26), "shoulder": 0.2, "limb": 0.042, "torso": 0.48, "legs": 0.78, "head": 0.11,
		"hair": Color(0.1, 0.08, 0.06)})

static func guard() -> Node3D:
	var rig := humanoid({"skin": Color(0.68, 0.52, 0.42), "cloth": Color(0.42, 0.42, 0.46), "pants": Color(0.2, 0.17, 0.15), "shoulder": 0.27, "limb": 0.07,
		"torso": 0.55, "legs": 0.85, "head": 0.12})
	var p: Dictionary = rig.get_meta("parts")
	var steel := M(Color(0.5, 0.5, 0.55), 0.35, 0.9)
	var gold := glow(Color(1.0, 0.8, 0.3), 1.2)
	box(p.torso, Vector3(0.62, 0.48, 0.3), steel, Vector3(0, 0.3, 0))
	box(p.torso, Vector3(0.12, 0.12, 0.02), gold, Vector3(0, 0.36, 0.16))
	var head: Node3D = p.head
	sph(head, 0.14, steel, Vector3(0, 0.03, 0), Vector3(1.0, 1.0, 1.05))
	box(head, Vector3(0.2, 0.03, 0.04), M(Color(0.02, 0.02, 0.02), 0.5), Vector3(0, 0.02, 0.14))
	cone(head, 0.03, 0.2, M(Color(0.7, 0.1, 0.1), 0.8), Vector3(0, 0.22, 0))
	for sd in [-1, 1]:
		sph(p["arm_l" if sd < 0 else "arm_r"], 0.1, steel, Vector3(0, 0.0, 0), Vector3(1.2, 0.8, 1.2))
	# spear
	var hr: Node3D = p.hand_r
	cyl(hr, 0.02, 0.02, 2.0, M(Color(0.35, 0.25, 0.15), 0.8), Vector3(0, 0.3, 0.05))
	cone(hr, 0.045, 0.3, steel, Vector3(0, 1.45, 0.05))
	# shield
	var hl: Node3D = p.hand_l
	cyl(hl, 0.3, 0.3, 0.04, steel, Vector3(-0.12, 0.05, 0.1), Vector3(0, 0, PI / 2.0), 20)
	# cape
	box(p.torso, Vector3(0.5, 0.8, 0.03), M(Color(0.55, 0.08, 0.08), 0.9), Vector3(0, 0.1, -0.2), Vector3(0.1, 0, 0))
	return rig

static func angel() -> Node3D:
	var rig := humanoid({"skin": Color(0.92, 0.82, 0.74), "cloth": Color(0.95, 0.93, 0.88), "shoulder": 0.2, "limb": 0.045, "torso": 0.5, "legs": 0.8, "head": 0.115,
		"hair": Color(0.95, 0.8, 0.45)})
	var p: Dictionary = rig.get_meta("parts")
	p.leg_l.visible = false
	p.leg_r.visible = false
	var white := glow(Color(1.0, 0.97, 0.88), 0.35)
	var gold := glow(Color(1.0, 0.8, 0.3), 2.5)
	cyl(rig, 0.2, 0.5, 1.0, white, Vector3(0, 0.55, 0), Vector3.ZERO, 20)
	tor(rig, 0.19, 0.23, gold, Vector3(0, 0.82, 0))
	# long hair
	cap(p.head, 0.09, 0.5, M(Color(0.95, 0.8, 0.45), 0.7), Vector3(0, -0.2, -0.1))
	# halo
	tor(p.head, 0.15, 0.185, gold, Vector3(0, 0.26, 0), Vector3(0.12, 0, 0))
	# wings
	var wings := Node3D.new()
	wings.position = Vector3(0, 0.38, -0.16)
	p.torso.add_child(wings)
	for sd in [-1, 1]:
		var w := Node3D.new()
		wings.add_child(w)
		for i in 7:
			var len := 0.95 - i * 0.09
			box(w, Vector3(0.1, len, 0.02), white, Vector3(sd * (0.18 + i * 0.1), 0.2 + (i * 0.02) + len * 0.35, -0.02 * i), Vector3(0, 0, -sd * (0.35 + i * 0.1)))
		p["wing_l" if sd < 0 else "wing_r"] = w
	var l := light(rig, Color(1.0, 0.93, 0.75), 2.2, 9.0, Vector3(0, 1.2, 0.5))
	l.shadow_enabled = false
	fx(rig, Color(1.0, 0.9, 0.5), 16, 2.0, 0.4, 0.04, Vector3(0, 0.3, 0), Vector3(0, 0.8, 0))
	return rig

static func god_of_death() -> Node3D:
	var rig := humanoid({"skin": Color(0.84, 0.8, 0.72), "cloth": Color(0.05, 0.04, 0.07), "pants": Color(0.04, 0.03, 0.06), "shoulder": 0.3, "limb": 0.075,
		"torso": 0.62, "legs": 0.95, "head": 0.14, "face": false})
	var p: Dictionary = rig.get_meta("parts")
	p.leg_l.visible = false
	p.leg_r.visible = false
	var black := M(Color(0.04, 0.03, 0.06), 0.9)
	var bone := M(Color(0.86, 0.83, 0.74), 0.5)
	var soul := glow(Color(0.75, 0.35, 1.0), 4.0)
	var gold := M(Color(0.7, 0.55, 0.2), 0.4, 0.9)
	# robe
	cyl(rig, 0.3, 0.75, 1.3, black, Vector3(0, 0.75, 0), Vector3.ZERO, 20)
	for i in 14:
		var a := TAU * i / 14.0
		box(rig, Vector3(0.2, 0.35, 0.03), black, Vector3(sin(a) * 0.72, 0.1, cos(a) * 0.72), Vector3(0.0, a, 0.0))
	box(p.torso, Vector3(0.7, 0.55, 0.32), black, Vector3(0, 0.32, 0))
	tor(p.torso, 0.2, 0.26, gold, Vector3(0, 0.5, 0.18), Vector3(PI / 2.0, 0, 0))
	# skull head
	var head: Node3D = p.head
	sph(head, 0.15, bone, Vector3(0, 0.02, 0), Vector3(1.0, 1.1, 1.05))
	for sd in [-1, 1]:
		sph(head, 0.045, M(Color(0.02, 0.0, 0.04), 0.3), Vector3(sd * 0.06, 0.03, 0.13), Vector3(1.0, 1.2, 0.6))
		sph(head, 0.022, soul, Vector3(sd * 0.06, 0.03, 0.15))
		cone(head, 0.05, 0.6, bone, Vector3(sd * 0.14, 0.25, -0.02), Vector3(0.0, 0.0, -sd * 0.6))
		cone(head, 0.035, 0.35, bone, Vector3(sd * 0.3, 0.52, -0.02), Vector3(0.0, 0.0, -sd * 1.0))
	box(head, Vector3(0.1, 0.1, 0.1), bone, Vector3(0, -0.1, 0.12))
	box(head, Vector3(0.16, 0.06, 0.12), bone, Vector3(0, -0.16, 0.08))
	for k in 6:
		box(head, Vector3(0.016, 0.04, 0.016), M(Color(0.95, 0.93, 0.85), 0.5), Vector3(-0.05 + k * 0.02, -0.14, 0.14))
	# hood
	cyl(head, 0.16, 0.26, 0.3, black, Vector3(0, 0.03, -0.1), Vector3(-0.15, 0, 0), 14)
	# pauldrons
	for sd2 in [-1, 1]:
		var arm: Node3D = p["arm_l" if sd2 < 0 else "arm_r"]
		sph(arm, 0.17, gold, Vector3(0, 0.02, 0), Vector3(1.2, 0.8, 1.2))
		for k in 3:
			cone(arm, 0.035, 0.2, gold, Vector3(sd2 * (0.1 + k * 0.05), 0.12 + k * 0.03, 0), Vector3(0, 0, -sd2 * (0.9 + k * 0.2)))
	# scythe
	var hr: Node3D = p.hand_r
	var staff := Node3D.new()
	hr.add_child(staff)
	p["scythe"] = staff
	cyl(staff, 0.03, 0.03, 3.1, M(Color(0.12, 0.08, 0.06), 0.7), Vector3(0, 0.6, 0.0))
	var blade := M(Color(0.75, 0.78, 0.85), 0.25, 1.0)
	box(staff, Vector3(0.9, 0.07, 0.02), blade, Vector3(0.4, 2.1, 0), Vector3(0, 0, -0.12))
	box(staff, Vector3(0.5, 0.06, 0.02), blade, Vector3(0.95, 1.95, 0), Vector3(0, 0, -0.65))
	box(staff, Vector3(0.9, 0.025, 0.025), glow(Color(0.8, 0.5, 1.0), 2.5), Vector3(0.4, 2.07, 0), Vector3(0, 0, -0.12))
	var l := light(rig, Color(0.7, 0.35, 1.0), 3.0, 14.0, Vector3(0, 1.8, 1.0))
	l.shadow_enabled = false
	fx(rig, Color(0.75, 0.4, 1.0), 28, 2.4, 0.6, 0.07, Vector3(0, 0.6, 0), Vector3(0, 1.2, 0))
	return rig

static func imp() -> Node3D:
	var rig := humanoid({"skin": Color(0.5, 0.1, 0.08), "cloth": Color(0.3, 0.06, 0.05), "bare": true, "shoulder": 0.2, "limb": 0.05, "torso": 0.4, "legs": 0.5, "head": 0.14, "face": false})
	var p: Dictionary = rig.get_meta("parts")
	var head: Node3D = p.head
	var horn := M(Color(0.85, 0.8, 0.65), 0.5)
	var eye := glow(Color(1.0, 0.85, 0.1), 4.0)
	for sd in [-1, 1]:
		sph(head, 0.03, eye, Vector3(sd * 0.06, 0.03, 0.125), Vector3(1.4, 0.8, 0.6))
		cone(head, 0.035, 0.18, horn, Vector3(sd * 0.09, 0.17, 0), Vector3(0, 0, -sd * 0.5))
		cone(head, 0.03, 0.14, horn, Vector3(sd * 0.15, 0.0, 0.0), Vector3(0, 0, -sd * 1.57))
	box(head, Vector3(0.12, 0.025, 0.03), M(Color(0.1, 0.0, 0.0), 0.5), Vector3(0, -0.07, 0.13))
	# tail
	var tail := Node3D.new()
	p.hip.add_child(tail)
	for i in 4:
		sph(tail, 0.035 - i * 0.006, M(Color(0.45, 0.08, 0.06), 0.6), Vector3(0, -0.05 + i * 0.03, -0.12 - i * 0.1))
	cone(tail, 0.05, 0.12, horn, Vector3(0, 0.07, -0.55), Vector3(-1.4, 0, 0))
	for sd2 in [-1, 1]:
		var h: Node3D = p["hand_l" if sd2 < 0 else "hand_r"]
		for k in 3:
			cone(h, 0.012, 0.1, horn, Vector3((k - 1) * 0.03, -0.08, 0.02))
	rig.scale = Vector3.ONE * 1.1
	return rig

static func brute() -> Node3D:
	var rig := humanoid({"skin": Color(0.33, 0.12, 0.1), "cloth": Color(0.2, 0.08, 0.06), "bare": true, "shoulder": 0.38, "limb": 0.12, "torso": 0.75, "legs": 0.75, "head": 0.17, "face": false, "abs": true})
	var p: Dictionary = rig.get_meta("parts")
	var head: Node3D = p.head
	var horn := M(Color(0.8, 0.75, 0.6), 0.5)
	var lava := glow(Color(1.0, 0.4, 0.05), 3.0)
	var iron := M(Color(0.15, 0.15, 0.17), 0.4, 0.9)
	for sd in [-1, 1]:
		sph(head, 0.035, lava, Vector3(sd * 0.07, 0.04, 0.16), Vector3(1.4, 0.7, 0.6))
		cone(head, 0.06, 0.35, horn, Vector3(sd * 0.13, 0.24, 0), Vector3(0, 0, -sd * 0.7))
		var arm: Node3D = p["arm_l" if sd < 0 else "arm_r"]
		for k in 3:
			cone(arm, 0.05, 0.22, iron, Vector3(sd * 0.06, 0.1 + k * 0.03, 0.05 - k * 0.06), Vector3(0, 0, -sd * (0.9 + k * 0.1)))
		tor(arm, 0.14, 0.2, iron, Vector3(0, -0.5, 0))
	box(head, Vector3(0.18, 0.05, 0.05), M(Color(0.05, 0, 0), 0.5), Vector3(0, -0.09, 0.16))
	# lava cracks
	for i in 5:
		box(p.torso, Vector3(0.015, 0.2, 0.01), lava, Vector3(-0.2 + i * 0.1, 0.35 + (i % 2) * 0.1, 0.2), Vector3(0, 0, 0.3 * (i - 2)))
	# club
	var hr: Node3D = p.hand_r
	cyl(hr, 0.07, 0.04, 1.2, M(Color(0.2, 0.14, 0.1), 0.8), Vector3(0, 0.3, 0.1))
	sph(hr, 0.18, iron, Vector3(0, 0.95, 0.1))
	for k in 6:
		var a := TAU * k / 6.0
		cone(hr, 0.03, 0.12, iron, Vector3(sin(a) * 0.18, 0.95, 0.1 + cos(a) * 0.18), Vector3(cos(a) * 1.5, 0, -sin(a) * 1.5))
	var l := light(rig, Color(1.0, 0.45, 0.1), 2.0, 8.0, Vector3(0, 1.2, 0.5))
	l.shadow_enabled = false
	rig.scale = Vector3.ONE * 1.45
	return rig

static func reaper() -> Node3D:
	var rig := humanoid({"skin": Color(0.12, 0.1, 0.16), "cloth": Color(0.06, 0.05, 0.09), "shoulder": 0.2, "limb": 0.05, "torso": 0.5, "legs": 0.9, "head": 0.12, "face": false})
	var p: Dictionary = rig.get_meta("parts")
	p.leg_l.visible = false
	p.leg_r.visible = false
	var black := M(Color(0.05, 0.04, 0.08), 0.9)
	var cy := glow(Color(0.3, 1.0, 0.95), 4.0)
	cyl(rig, 0.18, 0.55, 1.4, ghost(Color(0.08, 0.06, 0.14), 0.88, 0.3), Vector3(0, 0.7, 0), Vector3.ZERO, 16)
	var head: Node3D = p.head
	cyl(head, 0.05, 0.2, 0.34, black, Vector3(0, 0.05, -0.04), Vector3(-0.1, 0, 0), 12)
	for sd in [-1, 1]:
		sph(head, 0.028, cy, Vector3(sd * 0.05, 0.03, 0.11), Vector3(1.3, 0.8, 0.6))
		var h: Node3D = p["hand_l" if sd < 0 else "hand_r"]
		box(h, Vector3(0.05, 1.0, 0.02), glow(Color(0.35, 1.0, 0.95), 2.5), Vector3(0, 0.3, 0.1), Vector3(0.2, 0, 0))
	var l := light(rig, Color(0.3, 1.0, 0.95), 1.4, 6.0, Vector3(0, 1.3, 0.5))
	l.shadow_enabled = false
	fx(rig, Color(0.3, 1.0, 0.95), 14, 1.4, 0.4, 0.05, Vector3(0, 0.4, 0), Vector3(0, 0.6, 0))
	rig.position.y = 0.0
	rig.scale = Vector3.ONE * 1.25
	return rig

static func ferryman() -> Node3D:
	var rig := Node3D.new()
	var black := M(Color(0.04, 0.07, 0.08), 0.9)
	cyl(rig, 0.18, 0.5, 1.6, black, Vector3(0, 0.8, 0), Vector3.ZERO, 14)
	sph(rig, 0.2, black, Vector3(0, 1.7, 0), Vector3(1.0, 1.2, 1.0))
	sph(rig, 0.14, M(Color(0.85, 0.85, 0.78), 0.5), Vector3(0, 1.66, 0.06))
	for sd in [-1, 1]:
		sph(rig, 0.03, glow(Color(0.4, 1.0, 0.8), 4.0), Vector3(sd * 0.05, 1.68, 0.17))
	# arm + bony hand held out
	var arm := Node3D.new()
	arm.position = Vector3(0.18, 1.3, 0.1)
	rig.add_child(arm)
	cap(arm, 0.04, 0.6, black, Vector3(0.0, 0.0, 0.3), Vector3(PI / 2.0, 0, 0))
	for k in 4:
		cap(arm, 0.012, 0.14, M(Color(0.85, 0.85, 0.78), 0.5), Vector3(-0.04 + k * 0.027, 0, 0.66), Vector3(PI / 2.0, 0, 0))
	rig.set_meta("parts", {"hand": arm})
	return rig

static func robe_on_hero() -> Node3D:
	# the angel as an ancient robe: cape, mantle, golden trim, and her face on the back
	var r := Node3D.new()
	r.name = "AngelRobe"
	var ivory := M(Color(0.93, 0.9, 0.82), 0.7)
	var gold := glow(Color(1.0, 0.78, 0.28), 1.8)
	box(r, Vector3(0.72, 1.15, 0.03), ivory, Vector3(0, -0.1, -0.2), Vector3(0.08, 0, 0))
	box(r, Vector3(0.74, 0.03, 0.05), gold, Vector3(0, -0.68, -0.23), Vector3(0.08, 0, 0))
	for sd in [-1, 1]:
		box(r, Vector3(0.025, 1.15, 0.05), gold, Vector3(sd * 0.36, -0.1, -0.2), Vector3(0.08, 0, 0))
		box(r, Vector3(0.18, 0.7, 0.025), ivory, Vector3(sd * 0.41, -0.08, -0.14), Vector3(0.04, 0, sd * -0.12))
	sph(r, 0.5, ivory, Vector3(0, 0.38, -0.02), Vector3(0.62, 0.17, 0.38))
	tor(r, 0.3, 0.34, gold, Vector3(0, 0.46, 0.0), Vector3(0.0, 0, 0))
	# face on the back
	var face := Node3D.new()
	face.position = Vector3(0, 0.08, -0.25)
	face.rotation = Vector3(0.08, PI, 0)
	r.add_child(face)
	sph(face, 0.16, M(Color(0.95, 0.86, 0.78), 0.5), Vector3.ZERO, Vector3(1.0, 1.15, 0.4))
	for sd2 in [-1, 1]:
		box(face, Vector3(0.07, 0.012, 0.02), M(Color(0.3, 0.2, 0.15), 0.6), Vector3(sd2 * 0.06, 0.035, 0.065), Vector3(0, 0, sd2 * 0.1))
		box(face, Vector3(0.06, 0.012, 0.02), M(Color(0.25, 0.15, 0.1), 0.6), Vector3(sd2 * 0.06, 0.06, 0.066), Vector3(0, 0, -sd2 * 0.15))
	box(face, Vector3(0.05, 0.012, 0.02), M(Color(0.7, 0.3, 0.3), 0.6), Vector3(0, -0.06, 0.07))
	tor(face, 0.2, 0.235, gold, Vector3(0, 0.0, 0.01), Vector3(PI / 2.0, 0, 0))
	for k in 5:
		var a := -0.9 + k * 0.45
		box(face, Vector3(0.025, 0.14, 0.01), gold, Vector3(sin(a) * 0.3, 0.12 + cos(a) * 0.05, 0.0), Vector3(0, 0, -a))
	var l := light(r, Color(1.0, 0.92, 0.7), 0.35, 4.0, Vector3(0, 0.3, -0.6))
	l.shadow_enabled = false
	return r

# ---------------- vehicles / misc ----------------
static func boat() -> Node3D:
	var b := Node3D.new()
	var wood := tex_mat(Color(0.14, 0.1, 0.07), Color(0.24, 0.17, 0.11), 0.05, 0.8, 4.0, 0.4)
	box(b, Vector3(2.0, 0.5, 5.0), wood, Vector3(0, 0.15, 0))
	box(b, Vector3(2.2, 0.12, 5.0), wood, Vector3(0, 0.45, 0))
	var bow := box(b, Vector3(1.6, 0.5, 1.8), wood, Vector3(0, 0.15, 3.1), Vector3(0, 0.78, 0))
	bow.scale = Vector3(0.7, 1.0, 1.0)
	for sd in [-1, 1]:
		box(b, Vector3(0.12, 0.6, 5.0), wood, Vector3(sd * 1.05, 0.55, 0))
		for k in 5:
			box(b, Vector3(0.08, 0.85, 0.08), wood, Vector3(sd * 1.05, 0.6, -2.0 + k), Vector3(0, 0, sd * 0.1))
	cyl(b, 0.05, 0.05, 3.0, wood, Vector3(0, 1.9, 3.3))
	box(b, Vector3(0.5, 0.05, 0.05), wood, Vector3(0.25, 3.2, 3.3))
	sph(b, 0.14, glow(Color(0.4, 1.0, 0.85), 4.0), Vector3(0.5, 3.0, 3.3))
	var l := light(b, Color(0.4, 1.0, 0.85), 3.5, 18.0, Vector3(0.5, 3.0, 3.3))
	l.shadow_enabled = false
	return b

# ---------------- new models ----------------
static func hound() -> Node3D:
	var rig := Node3D.new()
	var skin := M(Color(0.13, 0.07, 0.08), 0.7)
	var bone := M(Color(0.85, 0.82, 0.72), 0.5)
	var eye := glow(Color(1.0, 0.5, 0.1), 4.0)
	var body := Node3D.new()
	body.position = Vector3(0, 0.72, 0)
	rig.add_child(body)
	cap(body, 0.28, 1.3, skin, Vector3.ZERO, Vector3(PI / 2.0, 0, 0))
	for k in 5:
		box(body, Vector3(0.36, 0.03, 0.05), bone, Vector3(0, 0.27, -0.45 + k * 0.22))
	var head := Node3D.new()
	head.position = Vector3(0, 0.22, 0.82)
	body.add_child(head)
	sph(head, 0.22, skin, Vector3.ZERO, Vector3(1.0, 0.9, 1.15))
	box(head, Vector3(0.2, 0.14, 0.3), bone, Vector3(0, -0.08, 0.25))
	for sd in [-1, 1]:
		sph(head, 0.035, eye, Vector3(sd * 0.1, 0.06, 0.18), Vector3(1.3, 0.8, 0.6))
		cone(head, 0.05, 0.22, bone, Vector3(sd * 0.13, 0.25, -0.05), Vector3(0, 0, -sd * 0.4))
	for k in 5:
		cone(head, 0.015, 0.06, M(Color(0.95, 0.95, 0.9), 0.5), Vector3(-0.07 + k * 0.035, -0.17, 0.38), Vector3(PI, 0, 0))
	var tail := cone(body, 0.06, 0.5, skin, Vector3(0, 0.15, -0.9), Vector3(-1.2, 0, 0))
	var legs := {}
	for kx in [-1, 1]:
		for kz in [-1, 1]:
			var leg := Node3D.new()
			leg.position = Vector3(kx * 0.2, 0.0, kz * 0.45)
			body.add_child(leg)
			cap(leg, 0.07, 0.75, skin, Vector3(0, -0.3, 0))
			box(leg, Vector3(0.12, 0.06, 0.2), bone, Vector3(0, -0.66, 0.05))
			legs["%d_%d" % [kx, kz]] = leg
	rig.set_meta("parts", {"torso": body, "head": head, "leg_l": legs["-1_1"], "leg_r": legs["1_1"], "arm_l": legs["-1_-1"], "arm_r": legs["1_-1"]})
	var l := light(rig, Color(1.0, 0.5, 0.1), 0.8, 4.0, Vector3(0, 1.0, 0.6))
	l.shadow_enabled = false
	return rig

static func archer() -> Node3D:
	var rig := humanoid({"skin": Color(0.82, 0.8, 0.7), "cloth": Color(0.1, 0.08, 0.12), "shoulder": 0.2, "limb": 0.035, "torso": 0.45, "legs": 0.85, "head": 0.115, "face": false})
	var p: Dictionary = rig.get_meta("parts")
	var bone := M(Color(0.85, 0.82, 0.72), 0.5)
	var head: Node3D = p.head
	for sd in [-1, 1]:
		sph(head, 0.03, glow(Color(0.5, 1.0, 0.4), 4.0), Vector3(sd * 0.05, 0.03, 0.1), Vector3(1.3, 1, 0.6))
	cyl(head, 0.04, 0.17, 0.3, M(Color(0.08, 0.06, 0.1), 0.9), Vector3(0, 0.05, -0.04), Vector3(-0.15, 0, 0), 12)
	var hl: Node3D = p.hand_l
	cap(hl, 0.02, 1.1, M(Color(0.3, 0.2, 0.12), 0.8), Vector3(0, 0.1, 0.3), Vector3(0.0, 0.0, 0.0))
	box(hl, Vector3(0.008, 1.05, 0.008), bone, Vector3(0, 0.1, 0.18))
	var l := light(rig, Color(0.5, 1.0, 0.4), 0.8, 4.0, Vector3(0, 1.4, 0.4))
	l.shadow_enabled = false
	return rig

static func bone_king() -> Node3D:
	var rig := humanoid({"skin": Color(0.82, 0.79, 0.7), "cloth": Color(0.12, 0.1, 0.14), "bare": true, "shoulder": 0.34, "limb": 0.09, "torso": 0.7, "legs": 0.8, "head": 0.16, "face": false})
	var p: Dictionary = rig.get_meta("parts")
	var bone := M(Color(0.86, 0.83, 0.74), 0.5)
	var gold := M(Color(0.75, 0.6, 0.2), 0.35, 0.9)
	var green := glow(Color(0.4, 1.0, 0.45), 4.0)
	var head: Node3D = p.head
	for sd in [-1, 1]:
		sph(head, 0.045, green, Vector3(sd * 0.07, 0.03, 0.15), Vector3(1.3, 1, 0.6))
	tor(head, 0.15, 0.2, gold, Vector3(0, 0.15, 0))
	for k in 6:
		var a := TAU * k / 6.0
		cone(head, 0.03, 0.18, gold, Vector3(sin(a) * 0.17, 0.26, cos(a) * 0.17))
	for k in 5:
		box(p.torso, Vector3(0.6 - k * 0.04, 0.03, 0.05), bone, Vector3(0, 0.2 + k * 0.1, 0.2))
	cloak_back(p.torso)
	var hr: Node3D = p.hand_r
	box(hr, Vector3(0.14, 2.0, 0.03), M(Color(0.7, 0.74, 0.8), 0.3, 1.0), Vector3(0, 1.1, 0.1))
	box(hr, Vector3(0.5, 0.08, 0.08), gold, Vector3(0, 0.1, 0.1))
	box(hr, Vector3(0.05, 1.9, 0.04), glow(Color(0.4, 1.0, 0.45), 2.0), Vector3(0, 1.1, 0.1))
	var l := light(rig, Color(0.4, 1.0, 0.45), 2.0, 8.0, Vector3(0, 1.4, 0.6))
	l.shadow_enabled = false
	rig.scale = Vector3.ONE * 1.5
	return rig

static func cloak_back(torso: Node3D) -> void:
	box(torso, Vector3(0.8, 1.2, 0.03), M(Color(0.35, 0.05, 0.08), 0.9), Vector3(0, 0.1, -0.2), Vector3(0.12, 0, 0))

static func captain() -> Node3D:
	var rig := guard()
	var p: Dictionary = rig.get_meta("parts")
	var gold := glow(Color(1.0, 0.75, 0.2), 1.5)
	for sd in [-1, 1]:
		cone(p.head, 0.04, 0.35, gold, Vector3(sd * 0.15, 0.2, 0), Vector3(0, 0, -sd * 0.6))
	cloak_back(p.torso)
	rig.scale = Vector3.ONE * 1.4
	return rig

static func famine_god() -> Node3D:
	var rig := humanoid({"skin": Color(0.55, 0.58, 0.45), "cloth": Color(0.35, 0.28, 0.15), "pants": Color(0.3, 0.24, 0.12), "bare": true, "shoulder": 0.26, "limb": 0.05, "torso": 0.62, "legs": 0.95, "head": 0.14, "face": false})
	var p: Dictionary = rig.get_meta("parts")
	p.leg_l.visible = false
	p.leg_r.visible = false
	var burlap := M(Color(0.38, 0.3, 0.16), 0.95)
	var wheat := glow(Color(1.0, 0.8, 0.25), 1.6)
	var bone := M(Color(0.8, 0.78, 0.65), 0.6)
	cyl(rig, 0.28, 0.7, 1.3, burlap, Vector3(0, 0.75, 0), Vector3.ZERO, 20)
	for i in 12:
		var a := TAU * i / 12.0
		box(rig, Vector3(0.2, 0.4, 0.03), burlap, Vector3(sin(a) * 0.68, 0.08, cos(a) * 0.68), Vector3(0, a, 0))
	for k in 6:
		box(p.torso, Vector3(0.5 - k * 0.03, 0.03, 0.05), bone, Vector3(0, 0.12 + k * 0.08, 0.17))
	var head: Node3D = p.head
	sph(head, 0.15, M(Color(0.6, 0.62, 0.5), 0.6), Vector3(0, 0.0, 0), Vector3(0.9, 1.25, 1.0))
	for sd in [-1, 1]:
		sph(head, 0.05, M(Color(0.02, 0.02, 0.0), 0.3), Vector3(sd * 0.06, 0.04, 0.12), Vector3(1.0, 1.3, 0.6))
		sph(head, 0.02, glow(Color(1.0, 0.9, 0.2), 4.0), Vector3(sd * 0.06, 0.04, 0.14))
	box(head, Vector3(0.1, 0.02, 0.03), M(Color(0.05, 0.0, 0.0), 0.5), Vector3(0, -0.1, 0.13))
	for k in 18:
		var a2 := TAU * k / 18.0
		box(head, Vector3(0.015, 0.4, 0.015), wheat, Vector3(sin(a2) * 0.2, 0.34, cos(a2) * 0.2), Vector3(cos(a2) * 0.35, 0, -sin(a2) * 0.35))
	var hr: Node3D = p.hand_r
	var staff := Node3D.new()
	hr.add_child(staff)
	p["scythe"] = staff
	cyl(staff, 0.03, 0.03, 3.0, M(Color(0.3, 0.2, 0.1), 0.8), Vector3(0, 0.6, 0))
	var blade := M(Color(0.8, 0.7, 0.3), 0.25, 1.0)
	box(staff, Vector3(1.0, 0.08, 0.02), blade, Vector3(0.45, 2.05, 0), Vector3(0, 0, -0.15))
	box(staff, Vector3(0.5, 0.07, 0.02), blade, Vector3(1.05, 1.88, 0), Vector3(0, 0, -0.7))
	var l := light(rig, Color(1.0, 0.85, 0.2), 3.0, 14.0, Vector3(0, 1.8, 1.0))
	l.shadow_enabled = false
	fx(rig, Color(1.0, 0.85, 0.2), 40, 2.4, 1.2, 0.07, Vector3(0, 0.3, 0), Vector3(0, 1.4, 0))
	return rig

static func brazier() -> Node3D:
	var n := Node3D.new()
	var iron := M(Color(0.12, 0.11, 0.13), 0.4, 0.9)
	cyl(n, 0.1, 0.18, 1.2, iron, Vector3(0, 0.6, 0))
	cyl(n, 0.6, 0.3, 0.45, iron, Vector3(0, 1.35, 0))
	var fl := Node3D.new()
	fl.visible = false
	n.add_child(fl)
	sph(fl, 0.35, glow(Color(0.5, 1.0, 0.85), 4.0), Vector3(0, 1.8, 0), Vector3(0.9, 1.5, 0.9))
	var l := light(fl, Color(0.5, 1.0, 0.85), 3.0, 14.0, Vector3(0, 2.2, 0))
	l.shadow_enabled = false
	fx(fl, Color(0.5, 1.0, 0.85), 12, 1.0, 0.6, 0.08, Vector3(0, 1.5, 0), Vector3(0, 1.8, 0), 30.0)
	n.set_meta("flame", fl)
	return n

static func cast_all(n: Node) -> void:
	if n is GeometryInstance3D:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for c in n.get_children():
		cast_all(c)

static func blob(parent: Node, r := 0.7) -> void:
	var d := CylinderMesh.new()
	d.top_radius = r
	d.bottom_radius = r
	d.height = 0.02
	d.radial_segments = 20
	d.rings = 1
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0, 0, 0, 0.45)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi(parent, d, m, Vector3(0, 0.03, 0))
