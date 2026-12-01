class_name ElementFx
extends Control

# Pure geometry and a seekable, UID-anchored replay overlay. No RNG, engine or save.
const HERO_ELEMENTS := {"drone":"udara", "bot":"tanah", "sniper":"petir", "blade":"cahaya", "guard":"logam", "artillery":"air", "titan":"es", "bomber":"api"}
const PALETTE := {"udara":Color("5fd0a8"), "tanah":Color("a9753f"), "petir":Color("ffe066"), "cahaya":Color("fff1a8"), "logam":Color("b6bac6"), "air":Color("398cff"), "es":Color("70d8ff"), "api":Color("ff6248")}
const SILHOUETTES := {"udara":"swirl", "tanah":"shards", "petir":"bolt", "cahaya":"star", "logam":"hex", "air":"wave", "es":"crystal", "api":"flame"}
const LIFE := 0.72
const IMPACT_PHASE := 0.38
const REMNANT_LIFE := 0.36
const MAX_ACTIVE_CASTS := 1
var host
var casts: Array = []
var elapsed := 0.0
var automatic := true

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	z_index = 1000

static func element_geometry(element: String, source: Vector2, target: Vector2, bounds: Rect2, phase: float) -> Dictionary:
	if not PALETTE.has(element):
		return {}
	var from := source.clamp(bounds.position, bounds.end)
	var to := target.clamp(bounds.position, bounds.end)
	var t := clampf(phase, 0.0, 1.0)
	var paths: Array = []
	match element:
		"udara": paths = _wind(from, to, t)
		"tanah": paths = _earth(from, to, t)
		"petir": paths = _lightning(from, to, t)
		"cahaya": paths = _light(from, to, t)
		"logam": paths = _metal(from, to, t)
		"air": paths = _water(from, to, t)
		"es": paths = _ice(from, to, t)
		"api": paths = _fire(from, to, t)
	for path in paths:
		for i in range(path.size()):
			path[i] = path[i].clamp(bounds.position, bounds.end)
	var impact_paths: Array = _impact_paths(element, to, t)
	for path in impact_paths:
		for i in range(path.size()):
			path[i] = path[i].clamp(bounds.position, bounds.end)
	return {"element":element, "source":from, "target":to, "impact":to, "impact_style":_impact_style(element), "impact_paths":impact_paths, "direction":(to-from).normalized(), "signature":element, "silhouette":SILHOUETTES[element], "paths":paths, "phase":t, "weight":1.0, "dominant":true}

static func _impact_style(element: String) -> String:
	return {"petir":"flash_fork", "air":"splash", "udara":"wind_burst", "tanah":"crack", "logam":"spark", "es":"shatter", "cahaya":"bloom", "api":"fire_burst"}.get(element, "burst")

static func _impact_paths(element: String, target: Vector2, t: float) -> Array:
	var r: float = 20.0 + 20.0 * t
	match element:
		"petir": return [PackedVector2Array([target + Vector2(-r,-r), target, target + Vector2(r,r)]), PackedVector2Array([target + Vector2(r,-r), target, target + Vector2(-r,r)])]
		"air": return [_ring(target + Vector2(0,8), Vector2(r, r * 0.35)), _ring(target + Vector2(0,-5), Vector2(r * 0.5, r * 0.2), 0.2, PI)]
		"udara": return [_ring(target, Vector2(r, r * 0.55), t * 5.0, PI * 1.55), _ring(target, Vector2(r * 0.55, r * 0.3), t * -5.0, PI * 1.45)]
		"tanah": return [PackedVector2Array([target+Vector2(-r,8),target,target+Vector2(r,8)]), PackedVector2Array([target+Vector2(0,-r*0.3),target,target+Vector2(-r*0.65,r*0.7)])]
		"logam": return [PackedVector2Array([target+Vector2(-r,-r),target+Vector2(r,r)]), PackedVector2Array([target+Vector2(r,-r),target+Vector2(-r,r)])]
		"es": return [PackedVector2Array([target+Vector2(0,-r),target+Vector2(r*0.55,r),target+Vector2(-r*0.55,r),target+Vector2(0,-r)]), PackedVector2Array([target+Vector2(-r,0),target,target+Vector2(r,0)])]
		"cahaya": return [_ring(target, Vector2.ONE*r), PackedVector2Array([target+Vector2(-r,0),target+Vector2(r,0),target,target+Vector2(0,-r),target+Vector2(0,r)])]
		_: return [PackedVector2Array([target+Vector2(-r,r),target+Vector2(0,-r),target+Vector2(r,r)]), _ring(target+Vector2(0,4),Vector2(r,r*0.45))]

static func _ring(center: Vector2, radius: Vector2, start: float = 0.0, length: float = TAU) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(33):
		var a := start + length * i / 32.0
		points.append(center + Vector2(cos(a), sin(a)) * radius)
	return points

static func _wind(a: Vector2, b: Vector2, t: float) -> Array:
	var c := a.lerp(b, minf(1.0, t * 2.6))
	return [_ring(c, Vector2(30 + t * 18, 13 + t * 7), t * 7.0, PI * 1.55)]

static func _earth(_a: Vector2, b: Vector2, t: float) -> Array:
	var paths: Array = [_ring(b + Vector2(0, 18), Vector2(25 + t * 28, 8 + t * 10))]
	for i in range(3):
		var c := b + Vector2((i - 1) * 22, 14 - sin(t * PI) * 22)
		paths.append(PackedVector2Array([c+Vector2(-7,5), c+Vector2(-3,-12), c+Vector2(8,-4), c+Vector2(-7,5)]))
	return paths

static func _lightning(a: Vector2, b: Vector2, t: float) -> Array:
	var bolt := PackedVector2Array([a])
	for i in range(1, 12):
		bolt.append(a.lerp(b, i/12.0) + Vector2(0, sin(i*17.0+floor(t*12))*22))
	bolt.append(b)
	return [bolt, PackedVector2Array([bolt[5], bolt[5]+Vector2(30,-32), bolt[5]+Vector2(62,-38)]), PackedVector2Array([bolt[9], bolt[9]+Vector2(-12,34), bolt[9]+Vector2(25,47)])]

static func _light(a: Vector2, b: Vector2, t: float) -> Array:
	var radius: float = 16.0 + t * 26.0
	return [PackedVector2Array([a,b]), _ring(b, Vector2.ONE * radius), PackedVector2Array([b-Vector2(0,radius),b+Vector2(0,radius)]), PackedVector2Array([b-Vector2(radius,0),b+Vector2(radius,0)])]

static func _metal(a: Vector2, _b: Vector2, t: float) -> Array:
	var paths: Array = []
	for i in range(3):
		var c := a + Vector2.from_angle(i * TAU / 3.0 + t) * (25 + t * 10)
		paths.append(PackedVector2Array([c+Vector2(-8,-13),c+Vector2(8,-13),c+Vector2(11,11),c+Vector2(-10,11),c+Vector2(-8,-13)]))
	return paths

static func _water(a: Vector2, b: Vector2, t: float) -> Array:
	var paths: Array = []
	var start := a.lerp(b, 0.52)
	for j in range(2):
		var wave := PackedVector2Array()
		for i in range(17):
			var p := i / 16.0
			wave.append(start.lerp(b, p) + Vector2(0, sin(p * TAU - t * 9 + j * 2) * 10 - sin(p * PI) * 20 + j * 9))
		paths.append(wave)
	paths.append(_ring(b + Vector2(0, 22), Vector2(22 + t * 30, 7 + t * 10)))
	return paths

static func _ice(_a: Vector2, b: Vector2, t: float) -> Array:
	var paths: Array = [_ring(b + Vector2(0, 24), Vector2(44, 12))]
	for i in range(3):
		var c := b + Vector2((i - 1) * 20, 18 + abs(i - 1) * 3)
		paths.append(PackedVector2Array([c-Vector2(8,0),c+Vector2(0,-26-sin(i*2.0+t)*16),c+Vector2(9,0),c-Vector2(8,0)]))
	return paths

static func _fire(a: Vector2, b: Vector2, t: float) -> Array:
	var paths: Array = []
	var c := a.lerp(b, minf(1.0, t * 2.4))
	for i in range(3):
		var p := c + Vector2((i - 1) * 15, sin(i * 2.4 + t * 3) * 6)
		paths.append(PackedVector2Array([p+Vector2(-8,16),p+Vector2(-10,-6),p+Vector2(sin(t*9+i)*7,-32-abs(sin(i*3.0))*16),p+Vector2(8,-2),p+Vector2(10,16)]))
	return paths

func add_cast(event: Dictionary, element: String) -> void:
	var actor := str(event.get("actor", ""))
	var target := str(event.get("target", actor))
	if host == null or not host.states.has(actor) or not host.states.has(target) or not PALETTE.has(element):
		return
	# Keep current skill readable: prior cast becomes one brief, dim remnant.
	for prior in casts:
		prior.weight = 0.28
		prior.dominant = false
		prior.remnant_start = elapsed
		prior.fade_end = elapsed + REMNANT_LIFE
	casts.append({"actor":actor, "target":target, "element":element, "start":elapsed, "weight":1.0, "dominant":true, "fade_end":elapsed + LIFE})
	while casts.size() > MAX_ACTIVE_CASTS + 1:
		casts.pop_front()
	queue_redraw()

func seek(seconds: float) -> void:
	elapsed = maxf(0.0, seconds)
	queue_redraw()

# History stays intact for exact backward seeking; only living casts are drawn.
func active_casts() -> Array:
	var result: Array = []
	for cast in casts:
		if elapsed <= float(cast.get("fade_end", float(cast.start) + LIFE)):
			result.append(cast)
	return result

func clear_fx() -> void:
	casts.clear()
	elapsed = 0.0
	queue_redraw()

func geometries() -> Array:
	var result: Array = []
	if host == null:
		return result
	for cast in active_casts():
		var dominant: bool = bool(cast.get("dominant", true))
		# A demoted cast is measured from the moment it was demoted, so its ghost
		# is still on screen while the newer cast lands its impact.
		var age: float = elapsed - float(cast.get("start" if dominant else "remnant_start", cast.start))
		var span: float = LIFE if dominant else REMNANT_LIFE
		if age < 0.0 or age >= span:
			continue
		var source: Vector2 = host.unit_center(cast.actor) - position
		var target: Vector2 = host.unit_center(cast.target) - position
		var geometry := element_geometry(cast.element, source, target, Rect2(Vector2.ZERO,size), age/span)
		geometry.weight = float(cast.get("weight", 1.0))
		geometry.dominant = dominant
		if not dominant:
			# Ghost keeps only the impact cluster on the anchor it hit.
			geometry.paths = []
		result.append(geometry)
	return result

func _process(delta: float) -> void:
	if automatic and host != null and not host.paused:
		seek(elapsed + delta * host.speed)
		# Retain recent history for deterministic backward seeking, bounded per match.
		if casts.size() > 128:
			casts.pop_front()

func _draw() -> void:
	for g in geometries():
		var color: Color = PALETTE[g.element]
		var weight: float = clampf(float(g.get("weight", 1.0)), 0.0, 1.0)
		var alpha: float = minf(1.0, (1.0 - float(g.phase)) * 2.0) * weight
		var dominant: bool = bool(g.get("dominant", true))
		var glow: float = 7.0 if dominant else 2.0
		var stroke: float = 3.0 if dominant else 1.0
		for path in g.paths:
			if path.size() < 2:
				continue
			draw_polyline(path, Color(color, 0.18 * alpha), glow, true)
			draw_polyline(path, Color(color, 0.96 * alpha), stroke, true)
			if dominant and (g.element == "petir" or g.element == "cahaya"):
				draw_polyline(path, Color(1, 1, 0.92, 0.82 * alpha), 1.0, true)
		# Impact moment: only after the cast reaches the target, fading out.
		if dominant and float(g.phase) >= IMPACT_PHASE:
			var hit: float = clampf((float(g.phase) - IMPACT_PHASE) / (1.0 - IMPACT_PHASE), 0.0, 1.0)
			var hit_alpha: float = (1.0 - hit) * alpha
			for impact_path in g.impact_paths:
				draw_polyline(impact_path, Color(color, 0.20 * hit_alpha), 9.0, true)
				draw_polyline(impact_path, Color(color, 0.98 * hit_alpha), 2.0, true)
			draw_circle(g.impact, 5.0 + 15.0 * hit, Color(color, 0.30 * hit_alpha))
			draw_circle(g.impact, 2.0 + 6.0 * hit, Color(1, 1, 1, 0.80 * hit_alpha))
