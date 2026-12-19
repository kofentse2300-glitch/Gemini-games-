extends Node3D

const CH := [
	"res://scripts/ch1_escape.gd",
	"res://scripts/ch2_desert.gd",
	"res://scripts/ch3_underworld.gd",
	"res://scripts/ch4_pit.gd",
	"res://scripts/ch5_styx.gd",
	"res://scripts/ch6_boss.gd",
	"res://scripts/ch7_robe.gd",
	"res://scripts/ch8_fields.gd",
	"res://scripts/ch9_famine.gd",
	"res://scripts/ch10_epilogue.gd",
]

var cur: Node = null
var sim_time := 0.0

func _ready() -> void:
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.far = 700.0
	cam.near = 0.1
	add_child(cam)
	cam.current = true
	Game.cam = cam
	Game.main = self
	var hud := Hud.new()
	add_child(hud)
	Game.hud = hud
	_enable_shots()
	if OS.has_feature("mobile"):
		get_viewport().scaling_3d_scale = 0.7
		Engine.max_fps = 60
	_start.call_deferred()

func _process(delta: float) -> void:
	if Game.bot:
		sim_time += delta
		if sim_time > 2400.0:
			print("[GAME] FAIL: bot timed out")
			get_tree().quit(2)

func _start() -> void:
	var hud: Hud = Game.hud
	await hud.fade(1.0, 0.0)
	if not Game.fast:
		var tl := CanvasLayer.new()
		tl.layer = 30
		add_child(tl)
		var btn := Button.new()
		btn.flat = true
		btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn.pressed.connect(func() -> void: hud.tap_advance.emit())
		tl.add_child(btn)
		await hud.show_card("FALL OF THE TEN\n\nTAP TO BEGIN", 600.0, 56)
		tl.queue_free()
	var i := Game.start_chapter
	while i < CH.size():
		Game.note("chapter %d start (retry=%s)" % [i + 1, str(Game.retry)])
		var lvl: Node = load(CH[i]).new()
		add_child(lvl)
		cur = lvl
		var r: String = await lvl.run()
		Game.note("chapter %d result: %s" % [i + 1, r])
		if r == "retry":
			Game.retry = true
			await hud.fade(1.0, 0.8)
			await hud.show_card("YOU DIED", 1.6, 64)
		else:
			Game.retry = false
			Game.checkpoint = 0
			i += 1
		Game.cine = true
		Game.vignette = 0.0
		Game.boss = null
		lvl.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	Game.note("FINISHED")
	if Game.bot:
		get_tree().quit(0)

# ---- debug screenshots: godot ... -- --shots /tmp/shots 3.0
var _shot_dir := ""
var _shot_every := 3.0
var _shot_acc := 0.0
var _shot_n := 0

func _enable_shots() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--shots")
	if i >= 0:
		_shot_dir = a[i + 1]
		_shot_every = float(a[i + 2])
		DirAccess.make_dir_recursive_absolute(_shot_dir)

func _physics_process(delta: float) -> void:
	if _shot_dir == "":
		return
	_shot_acc += delta
	if _shot_acc >= _shot_every:
		_shot_acc = 0.0
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/s%03d.png" % [_shot_dir, _shot_n])
		_shot_n += 1
