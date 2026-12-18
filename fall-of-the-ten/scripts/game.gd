extends Node
## Global state, cutscene camera, input state and audio helpers.

var main = null
var hud = null
var cam: Camera3D = null
var fast := false          # skip waits (used by the automated smoke test)
var bot := false           # a bot plays the hero (smoke test)
var godmode := false
var bot_dmg := 1.0
var immortal := false
var robe := false
var finished := false
var cine := false
var cam_pos := Vector3(0, 3, 8)
var cam_look := Vector3.ZERO
var shake := 0.0
var player = null
var boss = null
var retry := false
var checkpoint := 0
var start_chapter := 0
var vignette := 0.0
var objective_pos := Vector3.INF
var just := {}
var held := {}
var joy := Vector2.ZERO
var look_dx := 0.0
var _amb: AudioStreamPlayer = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		match args[i]:
			"--bot":
				bot = true
				fast = true
				godmode = true
				bot_dmg = 3.0
			"--nogod":
				godmode = false
			"--chapter":
				i += 1
				start_chapter = int(args[i])
		i += 1

func note(msg: String) -> void:
	print("[GAME] ", msg)

func pressed(n: String) -> bool:
	if just.get(n, false):
		just[n] = false
		return true
	return false

func move_vector() -> Vector2:
	var v := joy
	if Input.is_key_pressed(KEY_W): v.y -= 1.0
	if Input.is_key_pressed(KEY_S): v.y += 1.0
	if Input.is_key_pressed(KEY_A): v.x -= 1.0
	if Input.is_key_pressed(KEY_D): v.x += 1.0
	return v.limit_length(1.0)

func _process(delta: float) -> void:
	shake = maxf(0.0, shake - delta * 1.5)
	if cine and cam != null and is_instance_valid(cam) and cam.is_inside_tree():
		var off := Vector3.ZERO
		if shake > 0.0:
			off = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * shake * 0.6
		cam.global_position = cam_pos + off
		var d := cam_look - cam_pos
		if d.length() > 0.05 and absf(d.normalized().y) < 0.999:
			cam.look_at(cam_look, Vector3.UP)

func wait(t: float) -> void:
	await get_tree().create_timer(0.02 if fast else t).timeout

func cut(pos: Vector3, look: Vector3) -> void:
	cine = true
	cam_pos = pos
	cam_look = look

func shot(pos: Vector3, look: Vector3, dur := 0.0) -> void:
	cine = true
	if dur <= 0.0 or fast:
		cam_pos = pos
		cam_look = look
		return
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "cam_pos", pos, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "cam_look", look, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished

func sfx(n: String, db := 0.0, pitch := 1.0) -> void:
	if not is_inside_tree():
		return
	var p := AudioStreamPlayer.new()
	p.stream = Sfx.get_stream(n)
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	get_tree().create_timer(4.0).timeout.connect(p.queue_free)

func ambient(n: String, db := -12.0) -> void:
	if _amb == null:
		_amb = AudioStreamPlayer.new()
		add_child(_amb)
	if n == "":
		_amb.stop()
		return
	_amb.stream = Sfx.get_stream(n)
	_amb.volume_db = db
	_amb.play()
