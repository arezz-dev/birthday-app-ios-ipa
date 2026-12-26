extends Control

var progress: float = 0.0
var display_progress: float = 0.0
var accent_color: Color = Color(0.38, 0.56, 1.0, 1.0)
var track_color: Color = Color(1.0, 1.0, 1.0, 0.10)
var glow_enabled: bool = true
var celebrate_mode: bool = false
var pulse_phase: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func configure(p_progress: float, p_accent: Color, p_track: Color, p_celebrate: bool) -> void:
	progress = clampf(p_progress, 0.0, 1.0)
	accent_color = p_accent
	track_color = p_track
	celebrate_mode = p_celebrate
	queue_redraw()

func _process(delta: float) -> void:
	pulse_phase += delta * (3.2 if celebrate_mode else 1.8)
	var target: float = progress
	if absf(display_progress - target) > 0.0005:
		display_progress = lerpf(display_progress, target, clampf(delta * 5.0, 0.0, 1.0))
	queue_redraw()

func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.43
	if r <= 12.0:
		return

	var thickness: float = maxf(18.0, r * 0.095)
	var start_angle: float = -PI * 0.5
	var end_angle: float = start_angle + TAU * display_progress

	# Subtle outer radial tick marks (12 months)
	for i in range(12):
		var a: float = start_angle + TAU * (float(i) / 12.0)
		var dir: Vector2 = Vector2(cos(a), sin(a))
		var is_quarter: bool = (i % 3 == 0)
		var inner: float = r + thickness * 0.72
		var outer: float = r + thickness * (1.28 if is_quarter else 1.05)
		var tick_col: Color = accent_color if (float(i) / 12.0) <= display_progress else track_color
		if not is_quarter:
			tick_col.a *= 0.6
		draw_line(c + dir * inner, c + dir * outer, tick_col, 4.0 if is_quarter else 2.5, true)

	# Background ring
	draw_arc(c, r, 0.0, TAU, 128, track_color, thickness, true)

	# Soft glow halo
	if glow_enabled and display_progress > 0.002:
		var glow_alpha: float = (0.16 + 0.06 * sin(pulse_phase)) if celebrate_mode else 0.14
		var glow_col := Color(accent_color.r, accent_color.g, accent_color.b, glow_alpha)
		draw_arc(c, r, start_angle, end_angle, 128, glow_col, thickness * 1.9, true)

	# Main progress arc
	if display_progress > 0.002:
		draw_arc(c, r, start_angle, end_angle, 128, accent_color, thickness, true)
		# Rounded caps
		var cap_start: Vector2 = c + Vector2(cos(start_angle), sin(start_angle)) * r
		var cap_end: Vector2 = c + Vector2(cos(end_angle), sin(end_angle)) * r
		draw_circle(cap_start, thickness * 0.5, accent_color)
		draw_circle(cap_end, thickness * 0.5, accent_color)
		# Bright leading dot
		var dot_radius: float = thickness * (0.34 + (0.08 * sin(pulse_phase) if celebrate_mode else 0.0))
		draw_circle(cap_end, dot_radius, Color(1.0, 1.0, 1.0, 0.96))
	else:
		var dot_start: Vector2 = c + Vector2(cos(start_angle), sin(start_angle)) * r
		draw_circle(dot_start, thickness * 0.45, accent_color)
