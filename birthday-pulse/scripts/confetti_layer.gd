extends Control

var particles: Array[Dictionary] = []
var palette: Array[Color] = [
	Color(0.36, 0.58, 1.0, 1.0),
	Color(0.98, 0.40, 0.52, 1.0),
	Color(0.24, 0.85, 0.62, 1.0),
	Color(1.0, 0.78, 0.24, 1.0),
	Color(0.74, 0.46, 1.0, 1.0),
	Color(1.0, 1.0, 1.0, 0.95)
]
var active_burst: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)

func burst(count: int = 85) -> void:
	var w: float = maxf(size.x, 1080.0)
	for i in range(count):
		var angle: float = randf_range(-PI * 0.82, -PI * 0.18)
		var speed: float = randf_range(520.0, 1280.0)
		var start_x: float = randf_range(w * 0.12, w * 0.88)
		particles.append({
			"pos": Vector2(start_x, randf_range(-40.0, 180.0)),
			"vel": Vector2(cos(angle) * speed * 0.45, sin(angle) * speed * 0.28 + randf_range(80.0, 260.0)),
			"size": Vector2(randf_range(12.0, 24.0), randf_range(7.0, 13.0)),
			"rot": randf() * TAU,
			"rot_speed": randf_range(-7.0, 7.0),
			"color": palette[randi() % palette.size()],
			"life": 0.0,
			"max_life": randf_range(3.2, 5.4),
			"sway_phase": randf() * TAU
		})
	active_burst = true
	set_process(true)
	queue_redraw()

func clear_all() -> void:
	particles.clear()
	active_burst = false
	set_process(false)
	queue_redraw()

func _process(delta: float) -> void:
	if particles.is_empty():
		active_burst = false
		set_process(false)
		queue_redraw()
		return

	var h: float = maxf(size.y, 1920.0)
	var surviving: Array[Dictionary] = []
	for p in particles:
		var life: float = float(p.life) + delta
		var max_life: float = float(p.max_life)
		if life >= max_life:
			continue
		var vel: Vector2 = p.vel
		vel.y += 540.0 * delta
		vel.x += sin(life * 4.5 + float(p.sway_phase)) * 180.0 * delta
		vel *= (1.0 - 0.32 * delta)
		var pos: Vector2 = p.pos + vel * delta
		if pos.y > h + 80.0:
			continue
		p.life = life
		p.vel = vel
		p.pos = pos
		p.rot = float(p.rot) + float(p.rot_speed) * delta
		surviving.append(p)
	particles = surviving
	queue_redraw()

func _draw() -> void:
	for p in particles:
		var life: float = float(p.life)
		var max_life: float = float(p.max_life)
		var alpha: float = clampf(1.0 - pow(life / max_life, 2.2), 0.0, 1.0)
		var col: Color = p.color
		col.a = alpha
		var sz: Vector2 = p.size
		draw_set_transform(p.pos, float(p.rot), Vector2(1.0, 0.55 + 0.45 * absf(cos(life * 5.0))))
		draw_rect(Rect2(-sz * 0.5, sz), col, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
