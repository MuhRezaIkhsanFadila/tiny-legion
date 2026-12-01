extends SubViewportContainer
## Potret 3D satu hero untuk slot battle 5v5 (PRD 4.7-E): SubViewport kecil
## ber-world sendiri + kamera 3/4 setinggi dada. Animasi digerakkan event
## battle lewat play_state / expect_hit / receive_hit / sync_alive.
## Unit dibuat saat configure() supaya logika bisa diuji tanpa pohon; viewport
## dan kamera baru dibangun saat masuk pohon di layar sungguhan.

const UnitScript = preload("res://scripts/hero3d_unit.gd")
## 2x area art (100x50) supaya tajam setelah diperkecil.
const RENDER_SIZE := Vector2i(200, 100)
const YAW := 38.0
const FOV := 26.0
## Bingkai dada-ke-atas: robot 50 px tetap terbaca.
const FRAME_TOP := 2.66
const FRAME_BOTTOM := 0.98
const HIT_FALLBACK := 0.6
const FX_REACH := 0.45

var unit: Node3D
var viewport: SubViewport
var camera: Camera3D
var team := "player"
var reduced_motion := false
var _awaiting_hit := false
var _incoming := Color(0, 0, 0, 0)
## Getar kamera saat terkena (detik tersisa).
var _shake := 0.0
const SHAKE_TIME := 0.16
const SHAKE_AMP := 0.07
var _pending_death := false


func configure(card: Dictionary, p_team: String, reduce_motion := false) -> void:
	team = p_team
	reduced_motion = reduce_motion
	unit = UnitScript.for_card(card)
	unit.name = "Hero3D"
	unit.reduced_motion = reduced_motion
	# Slot battle sempit: sinar/peluru/bom dipendekkan supaya tetap di bingkai.
	unit.fx_reach = FX_REACH
	# Pemain menghadap kanan (+X), lawan menghadap kiri; keduanya 3/4 ke kamera.
	unit.rotation_degrees.y = YAW if team == "player" else -YAW


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if unit == null or DisplayServer.get_name() == "headless":
		return
	viewport = SubViewport.new()
	viewport.name = "Hero3DViewport"
	viewport.size = RENDER_SIZE
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_2X
	var stage := Node3D.new()
	stage.name = "Hero3DStage"
	viewport.add_child(stage)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dceffd")
	env.ambient_light_energy = 0.8
	world.environment = env
	stage.add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, -28, 0)
	key.light_energy = 1.3
	stage.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-12, 150, 0)
	fill.light_energy = 0.5
	stage.add_child(fill)
	camera = Camera3D.new()
	camera.fov = FOV
	camera.current = true
	stage.add_child(camera)
	if unit.get_parent() != null:
		unit.get_parent().remove_child(unit)
	stage.add_child(unit)
	_frame()
	add_child(viewport)


func _frame() -> void:
	var visible_h := (FRAME_TOP - FRAME_BOTTOM) * float(unit.height()) / float(UnitScript.BASE_HEIGHT)
	var center_y := (FRAME_TOP + FRAME_BOTTOM) * 0.5 * float(unit.height()) / float(UnitScript.BASE_HEIGHT)
	var distance := (visible_h * 0.5) / tan(deg_to_rad(FOV * 0.5))
	camera.position = Vector3(0, center_y, distance)
	camera.rotation = Vector3.ZERO


func play_state(state_name: String) -> void:
	if unit != null:
		unit.play_state(state_name)


func play_skill(skill_name := "") -> void:
	if unit != null:
		unit.play_skill(skill_name)


## Serangan aktor akan mengenai potret ini pada hit_frame berikutnya.
func expect_hit(lethal := false, attacker_color := Color(0, 0, 0, 0)) -> void:
	_awaiting_hit = true
	_pending_death = lethal
	_incoming = attacker_color
	if is_inside_tree():
		get_tree().create_timer(HIT_FALLBACK).timeout.connect(_on_hit_timeout)


func receive_hit() -> void:
	if not _awaiting_hit:
		return
	_awaiting_hit = false
	_shake = SHAKE_TIME
	if _pending_death:
		_pending_death = false
		play_state("death")
	elif unit != null and not unit.is_dead():
		unit.play_hit(_incoming)


func set_time_scale(value: float) -> void:
	if unit != null:
		unit.time_scale = value


func _process(delta: float) -> void:
	if camera == null:
		return
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta)
		var amp := SHAKE_AMP * (_shake / SHAKE_TIME)
		camera.h_offset = randf_range(-amp, amp)
		camera.v_offset = randf_range(-amp, amp)
	elif camera.h_offset != 0.0 or camera.v_offset != 0.0:
		camera.h_offset = 0.0
		camera.v_offset = 0.0


## Disamakan dengan state replay. Kematian ditahan sampai pukulan mendarat.
func sync_alive(alive: bool) -> void:
	if unit == null:
		return
	if not alive and not unit.is_dead():
		if _awaiting_hit:
			_pending_death = true
		else:
			play_state("death")
	elif alive and unit.is_dead():
		_awaiting_hit = false
		_pending_death = false
		play_state("idle")


func _on_hit_timeout() -> void:
	if _awaiting_hit:
		receive_hit()


func _notification(what: int) -> void:
	# Unit yang belum masuk viewport (headless/tes) tidak ikut ter-free otomatis.
	if what == NOTIFICATION_PREDELETE and unit != null and is_instance_valid(unit) and unit.get_parent() == null:
		unit.free()
		unit = null
