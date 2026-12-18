class_name Orb
extends Node3D
## Health (green) and rage (red) orbs dropped by enemies.

var kind := "hp"
var amount := 20.0
var life := 25.0
var t := 0.0

static func drop(parent: Node, pos: Vector3, k: String, amt: float) -> void:
	var o := Orb.new()
	o.kind = k
	o.amount = amt
	parent.add_child(o)
	o.global_position = pos + Vector3(randf_range(-0.8, 0.8), 0.9, randf_range(-0.8, 0.8))

func _ready() -> void:
	var col := Color(0.3, 1.0, 0.4) if kind == "hp" else Color(1.0, 0.3, 0.1)
	Build.sph(self, 0.22, Build.glow(col, 4.0))
	var l := Build.light(self, col, 1.0, 3.5)
	l.shadow_enabled = false
	Build.fx(self, col, 6, 0.8, 0.3, 0.05, Vector3(0, 0.3, 0), Vector3.ZERO, 180.0)

func _physics_process(delta: float) -> void:
	t += delta
	life -= delta
	position.y += sin(t * 3.0) * 0.004
	var h = Game.player
	if h != null and is_instance_valid(h) and not h.dead:
		var d: float = global_position.distance_to(h.global_position + Vector3(0, 0.9, 0))
		if d < 5.0:
			global_position = global_position.move_toward(h.global_position + Vector3(0, 0.9, 0), delta * (3.0 + (5.0 - d) * 2.5))
		if d < 0.8:
			if kind == "hp":
				h.hp = minf(h.max_hp, h.hp + amount)
			else:
				h.rage = minf(100.0, h.rage + amount)
			Game.sfx("ui", -4.0, 1.4)
			queue_free()
			return
	if life <= 0.0:
		queue_free()
