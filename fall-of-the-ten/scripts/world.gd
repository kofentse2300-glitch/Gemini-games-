class_name World
extends RefCounted
## Environment + scenery builders.

static var torch_n := 0

static func environment(parent: Node, c: Dictionary) -> WorldEnvironment:
	torch_n = 0
	var we := WorldEnvironment.new()
	var env := Environment.new()
	if c.get("sky", true):
		var sky := Sky.new()
		var sm := ProceduralSkyMaterial.new()
		sm.sky_top_color = c.get("sky_top", Color(0.2, 0.3, 0.5))
		sm.sky_horizon_color = c.get("sky_horizon", Color(0.8, 0.5, 0.3))
		sm.ground_horizon_color = c.get("sky_horizon", Color(0.8, 0.5, 0.3))
		sm.ground_bottom_color = c.get("ground", Color(0.2, 0.15, 0.1))
		sm.sun_angle_max = 25.0
		sky.sky_material = sm
		env.background_mode = Environment.BG_SKY
		env.sky = sky
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = c.get("bg", Color(0.03, 0.01, 0.02))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = c.get("ambient", Color(0.4, 0.4, 0.5))
	env.ambient_light_energy = c.get("ambient_e", 0.6)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = c.get("exposure", 1.0)
	env.fog_enabled = true
	env.fog_light_color = c.get("fog", Color(0.7, 0.5, 0.4))
	env.fog_density = c.get("fog_d", 0.006)
	env.glow_enabled = c.get("glow_on", false)
	env.glow_intensity = c.get("glow", 0.6)
	env.glow_bloom = 0.15
	env.glow_hdr_threshold = 0.9
	env.adjustment_enabled = true
	env.adjustment_saturation = c.get("sat", 1.1)
	env.adjustment_contrast = c.get("contrast", 1.08)
	we.environment = env
	we.name = "WorldEnv"
	parent.add_child(we)
	if c.has("sun"):
		var sun := DirectionalLight3D.new()
		sun.name = "Sun"
		sun.light_color = c.get("sun", Color(1, 0.8, 0.6))
		sun.light_energy = c.get("sun_e", 1.3)
		sun.rotation_degrees = c.get("sun_rot", Vector3(-30, 40, 0))
		sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 32.0
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		parent.add_child(sun)
	return we

static func ground(parent: Node, size: Vector2, mat: Material, pos := Vector3.ZERO) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(size.x, 2.0, size.y)
	cs.shape = bs
	cs.position.y = -1.0
	sb.add_child(cs)
	var pm := PlaneMesh.new()
	pm.size = size
	Build.mi(sb, pm, mat)
	parent.add_child(sb)
	return sb

static func wall_box(parent: Node, size: Vector3, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation = rot
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	Build.box(sb, size, mat)
	parent.add_child(sb)
	return sb

static func rock(parent: Node, pos: Vector3, r: float, mat: Material) -> void:
	var s := Build.sph(parent, r, mat, pos + Vector3(0, r * 0.3, 0), Vector3(1.0, 0.7, 0.9))
	s.rotation.y = randf() * TAU

static func dune(parent: Node, pos: Vector3, r: float, mat: Material) -> void:
	Build.sph(parent, r, mat, pos + Vector3(0, -r * 0.55, 0), Vector3(1.8, 0.7, 1.3))

static func cactus(parent: Node, pos: Vector3, h := 2.0) -> void:
	var g := M_green()
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	Build.cap(n, 0.22, h, g, Vector3(0, h * 0.5, 0))
	Build.cap(n, 0.14, h * 0.4, g, Vector3(0.5, h * 0.6, 0))
	Build.cap(n, 0.14, h * 0.3, g, Vector3(0.28, h * 0.45, 0), Vector3(0, 0, PI / 2.0), Vector3(1, 0.5, 1))
	Build.cap(n, 0.13, h * 0.35, g, Vector3(-0.45, h * 0.7, 0))

static func M_green() -> StandardMaterial3D:
	return Build.M(Color(0.22, 0.38, 0.2), 0.8)

static func dead_tree(parent: Node, pos: Vector3, h := 3.0) -> void:
	var wood := Build.M(Color(0.2, 0.15, 0.1), 0.95)
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	Build.cyl(n, 0.1, 0.2, h, wood, Vector3(0, h * 0.5, 0))
	for k in 4:
		var a := TAU * k / 4.0 + randf()
		Build.cyl(n, 0.03, 0.08, h * 0.5, wood, Vector3(sin(a) * 0.4, h * 0.8, cos(a) * 0.4), Vector3(cos(a) * 0.9, 0, -sin(a) * 0.9))

static func bones(parent: Node, pos: Vector3) -> void:
	var b := Build.M(Color(0.85, 0.82, 0.72), 0.7)
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = randf() * TAU
	parent.add_child(n)
	Build.sph(n, 0.2, b, Vector3(0, 0.15, 0), Vector3(1.0, 0.9, 1.1))
	Build.box(n, Vector3(0.12, 0.1, 0.1), b, Vector3(0, 0.07, 0.2))
	for k in 3:
		Build.cap(n, 0.035, 0.7, b, Vector3(-0.4 + k * 0.4, 0.05, -0.3), Vector3(0, randf() * 3, PI / 2.0))
	for k in 4:
		Build.tor(n, 0.2 + k * 0.03, 0.23 + k * 0.03, b, Vector3(0.6, 0.4, -0.2 + k * 0.12), Vector3(PI / 2.0, 0, 0.5))

static func torch(parent: Node, pos: Vector3, col := Color(1.0, 0.55, 0.2), e := 2.0) -> void:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	Build.cyl(n, 0.05, 0.07, 1.6, Build.M(Color(0.2, 0.14, 0.1), 0.9), Vector3(0, 0.8, 0))
	Build.cyl(n, 0.14, 0.07, 0.2, Build.M(Color(0.1, 0.1, 0.1), 0.5, 0.8), Vector3(0, 1.65, 0))
	Build.sph(n, 0.12, Build.glow(col, 4.0), Vector3(0, 1.8, 0), Vector3(0.8, 1.4, 0.8))
	torch_n += 1
	if torch_n <= 5:
		var l := Build.light(n, col, e, 9.0, Vector3(0, 2.0, 0))
		l.shadow_enabled = false
		Build.fx(n, col, 6, 0.9, 0.5, 0.06, Vector3(0, 1.5, 0), Vector3(0, 1.8, 0), 25.0)

static func pillar(parent: Node, pos: Vector3, h := 7.0, mat: Material = null) -> void:
	var m: Material = mat if mat != null else Build.tex_mat(Color(0.1, 0.08, 0.1), Color(0.25, 0.2, 0.22), 0.03, 0.8, 4.0, 0.2)
	var sb := StaticBody3D.new()
	sb.position = pos
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 0.9
	cy.height = h
	cs.shape = cy
	cs.position.y = h * 0.5
	sb.add_child(cs)
	Build.cyl(sb, 0.8, 0.95, h, m, Vector3(0, h * 0.5, 0), Vector3.ZERO, 10)
	Build.box(sb, Vector3(2.2, 0.5, 2.2), m, Vector3(0, h, 0))
	Build.box(sb, Vector3(2.0, 0.4, 2.0), m, Vector3(0, 0.2, 0))
	parent.add_child(sb)

static func fence(parent: Node, a: Vector3, b: Vector3) -> void:
	var wood := Build.tex_mat(Color(0.25, 0.17, 0.1), Color(0.4, 0.28, 0.17), 0.06, 0.9, 4.0, 0.5)
	var d := b - a
	var len := d.length()
	var yaw := atan2(d.x, d.z)
	var n := int(len / 2.5)
	for i in n + 1:
		var p := a + d * (float(i) / maxf(n, 1))
		Build.box(parent, Vector3(0.18, 2.4, 0.18), wood, p + Vector3(0, 1.2, 0))
	for h in [0.8, 1.7]:
		Build.box(parent, Vector3(0.1, 0.12, len), wood, a + d * 0.5 + Vector3(0, h, 0), Vector3(0, yaw, 0))

static func hut(parent: Node, pos: Vector3, yaw := 0.0) -> void:
	var wall := Build.tex_mat(Color(0.5, 0.38, 0.26), Color(0.62, 0.5, 0.36), 0.04, 0.95, 3.0, 0.3)
	var roof := Build.tex_mat(Color(0.25, 0.17, 0.1), Color(0.35, 0.25, 0.15), 0.08, 0.95, 4.0, 0.5)
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	parent.add_child(n)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(4.2, 2.6, 3.8)
	cs.shape = bs
	cs.position.y = 1.3
	sb.add_child(cs)
	n.add_child(sb)
	Build.box(n, Vector3(4.2, 2.6, 3.8), wall, Vector3(0, 1.3, 0))
	var pm := PrismMesh.new()
	pm.size = Vector3(4.8, 1.4, 4.4)
	Build.mi(n, pm, roof, Vector3(0, 3.3, 0))
	Build.box(n, Vector3(0.9, 1.7, 0.1), Build.M(Color(0.1, 0.07, 0.05), 0.9), Vector3(0, 0.85, 1.9))
	Build.cast_all(n)

static func tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cb := Color(0.3, 0.26, 0.1)
	var ct := Color(1.0, 0.88, 0.45)
	for a in [0.0, PI / 2.0, PI / 4.0]:
		var d := Vector3(cos(a), 0, sin(a)) * 0.11
		var pts := [-d, d, d + Vector3(0, 1, 0) * 1.0 + d * 0.2, -d + Vector3(0, 1, 0) * 1.0 - d * 0.2]
		var cols := [cb, cb, ct, ct]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_color(cols[k])
			st.add_vertex(pts[k])
	st.generate_normals()
	return st.commit()

static func crops(parent: Node, area: Rect2, count: int, tint := Color(1, 1, 1)) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = tuft_mesh()
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in count:
		var h := rng.randf_range(0.5, 1.1)
		var x := area.position.x + rng.randf() * area.size.x
		var z := area.position.y + rng.randf() * area.size.y
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rng.randf_range(0.8, 1.4), h, 1.0))
		mm.set_instance_transform(i, Transform3D(b, Vector3(x, 0, z)))
		var v := rng.randf_range(0.7, 1.15)
		mm.set_instance_color(i, Color(v * tint.r, v * tint.g, v * tint.b))
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 70.0
	parent.add_child(mmi)

static func gate(parent: Node, pos: Vector3) -> Dictionary:
	var stone := Build.tex_mat(Color(0.3, 0.27, 0.24), Color(0.5, 0.45, 0.4), 0.03, 0.85, 4.0, 0.15)
	var wood := Build.tex_mat(Color(0.2, 0.13, 0.08), Color(0.32, 0.22, 0.13), 0.07, 0.8, 4.0, 0.4)
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	for sd in [-1, 1]:
		var t := StaticBody3D.new()
		t.position = Vector3(sd * 7.0, 0, 0)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(4.0, 9.0, 4.0)
		cs.shape = bs
		cs.position.y = 4.5
		t.add_child(cs)
		Build.box(t, Vector3(4.0, 9.0, 4.0), stone, Vector3(0, 4.5, 0))
		Build.box(t, Vector3(4.6, 0.8, 4.6), stone, Vector3(0, 9.3, 0))
		for k in 4:
			Build.box(t, Vector3(0.9, 0.9, 0.9), stone, Vector3(-1.7 + k * 1.15, 10.1, 1.9))
		Build.box(t, Vector3(0.8, 1.2, 0.1), Build.glow(Color(1.0, 0.8, 0.3), 1.5), Vector3(0, 6.0, 2.05))
		n.add_child(t)
		Build.light(n, Color(1.0, 0.6, 0.25), 1.6, 10.0, Vector3(sd * 4.2, 5.0, -2.5))
	Build.box(n, Vector3(10.0, 1.4, 3.4), stone, Vector3(0, 8.6, 0))
	var doors := {}
	for sd2 in [-1, 1]:
		var piv := Node3D.new()
		piv.position = Vector3(sd2 * 4.7, 0, 0)
		n.add_child(piv)
		var d := StaticBody3D.new()
		d.position = Vector3(-sd2 * 2.35, 0, 0)
		var cs2 := CollisionShape3D.new()
		var bs2 := BoxShape3D.new()
		bs2.size = Vector3(4.7, 7.0, 0.6)
		cs2.shape = bs2
		cs2.position.y = 3.5
		d.add_child(cs2)
		Build.box(d, Vector3(4.7, 7.0, 0.6), wood, Vector3(0, 3.5, 0))
		for k in 3:
			Build.box(d, Vector3(4.7, 0.25, 0.7), Build.M(Color(0.15, 0.15, 0.17), 0.4, 0.9), Vector3(0, 1.2 + k * 2.4, 0))
		piv.add_child(d)
		doors["l" if sd2 < 0 else "r"] = piv
	Build.cast_all(n)
	return doors

static func god_statue(parent: Node, pos: Vector3, s := 1.0) -> void:
	var stone := Build.tex_mat(Color(0.2, 0.18, 0.18), Color(0.4, 0.36, 0.34), 0.03, 0.8, 4.0, 0.08)
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * s
	parent.add_child(n)
	Build.box(n, Vector3(14, 3, 14), stone, Vector3(0, 1.5, 0))
	Build.cyl(n, 3.0, 4.5, 14, stone, Vector3(0, 10, 0), Vector3.ZERO, 12)
	Build.sph(n, 3.2, stone, Vector3(0, 20, 0))
	Build.cyl(n, 1.0, 1.0, 14, stone, Vector3(-4.8, 11, 0))
	Build.cyl(n, 1.0, 1.0, 14, stone, Vector3(4.8, 11, 0))
	Build.tor(n, 4.2, 4.8, Build.glow(Color(1.0, 0.7, 0.2), 2.0), Vector3(0, 23.5, -1.5), Vector3(PI / 2.0 - 0.1, 0, 0))

static func lava(parent: Node, center: Vector3, size: Vector2) -> void:
	var pm := PlaneMesh.new()
	pm.size = size
	var m := Build.tex_mat(Color(0.9, 0.2, 0.02), Color(1.0, 0.75, 0.1), 0.012, 0.5, 1.0, 0.06)
	var lm := m.duplicate() as StandardMaterial3D
	lm.emission_enabled = true
	lm.emission_texture = m.albedo_texture
	lm.emission_energy_multiplier = 1.8
	Build.mi(parent, pm, lm, center)

static func water(parent: Node, center: Vector3, size: Vector2) -> void:
	var pm := PlaneMesh.new()
	pm.size = size
	Build.mi(parent, pm, Build.ghost(Color(0.05, 0.25, 0.28), 0.85, 0.4), center)

static func stalactites(parent: Node, area: Rect2, n: int, y: float) -> void:
	var rock_m := Build.M(Color(0.12, 0.09, 0.1), 0.9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in n:
		var h := rng.randf_range(3.0, 9.0)
		Build.cyl(parent, 0.9, 0.0, h, rock_m, Vector3(area.position.x + rng.randf() * area.size.x, y - h * 0.5, area.position.y + rng.randf() * area.size.y), Vector3(PI, 0, 0), 7)

static func ribcage(parent: Node, pos: Vector3, s := 1.0) -> void:
	var b := Build.M(Color(0.8, 0.77, 0.68), 0.6)
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * s
	parent.add_child(n)
	Build.cap(n, 0.18, 9.0, b, Vector3(0, 0.5, 0), Vector3(PI / 2.0, 0, 0))
	for k in 8:
		for sd in [-1, 1]:
			Build.tor(n, 2.4 - k * 0.15, 2.55 - k * 0.15, b, Vector3(0, 0.4, -3.6 + k * 1.0), Vector3(0, 0, 0))
			break

static func arena(parent: Node, golden := false, tint := Color(0, 0, 0, 0)) -> Dictionary:
	var bg := Color(0.04, 0.02, 0.07)
	var key := Color(0.6, 0.35, 1.0)
	if golden:
		key = Color(1.0, 0.85, 0.55)
	if tint.a > 0.0:
		key = tint
	environment(parent, {"sky": false, "bg": bg, "ambient": Color(0.45, 0.35, 0.6), "ambient_e": 0.9, "fog": Color(0.12, 0.06, 0.2),
		"fog_d": 0.01, "contrast": 1.1})
	var stone := Build.tex_mat(Color(0.08, 0.06, 0.1), Color(0.26, 0.2, 0.3), 0.02, 0.7, 5.0, 0.1)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 26.0
	cyl.height = 2.0
	cs.shape = cyl
	cs.position.y = -1.0
	sb.add_child(cs)
	Build.cyl(sb, 26.0, 26.0, 2.0, stone, Vector3(0, -1.0, 0), Vector3.ZERO, 48)
	parent.add_child(sb)
	var rune := Build.glow(tint if tint.a > 0.0 else (Color(0.7, 0.3, 1.0) if not golden else Color(1.0, 0.8, 0.3)), 3.0)
	Build.tor(parent, 11.7, 12.0, rune, Vector3(0, 0.03, 0))
	Build.tor(parent, 21.7, 22.0, rune, Vector3(0, 0.03, 0))
	for k in 8:
		var a := TAU * k / 8.0
		Build.box(parent, Vector3(0.25, 0.04, 20.0), rune, Vector3(sin(a) * 6.0, 0.03, cos(a) * 6.0) * 0.0 + Vector3(0, 0.03, 0), Vector3(0, a, 0))
	# wall ring
	for i in 36:
		var a2 := TAU * i / 36.0
		wall_box(parent, Vector3(4.6, 3.0, 1.0), stone, Vector3(sin(a2) * 26.5, 1.0, cos(a2) * 26.5), Vector3(0, a2, 0))
	for k2 in 8:
		var a3 := TAU * (k2 + 0.5) / 8.0
		pillar(parent, Vector3(sin(a3) * 29.0, 0, cos(a3) * 29.0), 18.0, stone)
		torch(parent, Vector3(sin(a3) * 24.0, 0, cos(a3) * 24.0), tint if tint.a > 0.0 else (Color(0.7, 0.35, 1.0) if not golden else Color(1.0, 0.8, 0.4)), 1.6)
	# throne
	var dais := StaticBody3D.new()
	dais.position = Vector3(0, 0, 36)
	var dcs := CollisionShape3D.new()
	var dbs := BoxShape3D.new()
	dbs.size = Vector3(14, 2.2, 10)
	dcs.shape = dbs
	dcs.position.y = 1.1
	dais.add_child(dcs)
	Build.box(dais, Vector3(14, 2.2, 10), stone, Vector3(0, 1.1, 0))
	Build.box(dais, Vector3(5, 7, 1.2), stone, Vector3(0, 5.5, 3.5))
	Build.box(dais, Vector3(4, 0.6, 3), stone, Vector3(0, 2.5, 0.5))
	for sd in [-1, 1]:
		Build.box(dais, Vector3(0.8, 2.0, 3), stone, Vector3(sd * 2.2, 3.1, 0.5))
		Build.sph(dais, 0.8, Build.M(Color(0.85, 0.83, 0.74), 0.5), Vector3(sd * 3.2, 7.0, 3.5), Vector3(1, 1.1, 1))
	parent.add_child(dais)
	# abyss below
	var abyss := PlaneMesh.new()
	abyss.size = Vector2(300, 300)
	Build.mi(parent, abyss, Build.glow(Color(0.35, 0.08, 0.5), 0.6), Vector3(0, -6.0, 0))
	var kl := Build.light(parent, key, 3.0, 70.0, Vector3(0, 20, 0))
	kl.shadow_enabled = false
	return {"key": kl}
