class_name Proj
extends Node3D
## Simple enemy projectile (soul skulls).

var vel := Vector3.ZERO
var life := 6.0
var dmg := 12.0
var color := Color(0.75, 0.35, 1.0)

func _ready() -> void:
	add_to_group("proj")
	Build.sph(self, 0.28, Build.glow(color, 4.0))
	Build.sph(self, 0.16, Build.M(Color(0.9, 0.88, 0.8), 0.5), Vector3(0, 0, 0.1), Vector3(1, 1.1, 1))
	var l := Build.light(self, color, 1.6, 5.0)
	l.shadow_enabled = false

func _physics_process(delta: float) -> void:
	global_position += vel * delta
	life -= delta
	var h = Game.player
	if h != null and is_instance_valid(h) and not h.dead:
		if global_position.distance_to(h.global_position + Vector3(0, 1.0, 0)) < 0.9:
			h.take_damage(dmg, global_position, false, null)
			queue_free()
			return
	if life <= 0.0:
		queue_free()
