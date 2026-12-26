extends Control

const BirthdayCalc = preload("res://scripts/birthday_calc.gd")
const RingCanvasScript = preload("res://scripts/ring_canvas.gd")
const ConfettiScript = preload("res://scripts/confetti_layer.gd")

const SAVE_PATH := "user://birthday_pulse_settings.cfg"
const TAB_COUNTDOWN := 0
const TAB_INSIGHTS := 1
const TAB_SETTINGS := 2

const ACCENT_PRESETS: Array[Dictionary] = [
	{"name": "Indigo", "color": Color(0.36, 0.55, 1.0, 1.0)},
	{"name": "Rose", "color": Color(0.96, 0.36, 0.52, 1.0)},
	{"name": "Emerald", "color": Color(0.18, 0.80, 0.56, 1.0)},
	{"name": "Amber", "color": Color(0.98, 0.66, 0.20, 1.0)},
	{"name": "Violet", "color": Color(0.68, 0.44, 0.98, 1.0)}
]

const APPEARANCE_PRESETS: Array[Dictionary] = [
	{
		"name": "Midnight",
		"bg": Color(0.043, 0.055, 0.090, 1.0),
		"card": Color(0.088, 0.106, 0.158, 1.0),
		"card_alt": Color(0.118, 0.142, 0.208, 1.0),
		"border": Color(1.0, 1.0, 1.0, 0.09),
		"text": Color(0.95, 0.97, 1.0, 1.0),
		"muted": Color(0.60, 0.66, 0.78, 1.0),
		"track": Color(1.0, 1.0, 1.0, 0.10),
		"nav": Color(0.064, 0.078, 0.122, 0.98)
	},
	{
		"name": "Slate",
		"bg": Color(0.095, 0.115, 0.145, 1.0),
		"card": Color(0.145, 0.172, 0.215, 1.0),
		"card_alt": Color(0.180, 0.212, 0.262, 1.0),
		"border": Color(1.0, 1.0, 1.0, 0.11),
		"text": Color(0.96, 0.98, 1.0, 1.0),
		"muted": Color(0.68, 0.74, 0.83, 1.0),
		"track": Color(1.0, 1.0, 1.0, 0.12),
		"nav": Color(0.112, 0.134, 0.170, 0.98)
	},
	{
		"name": "Light",
		"bg": Color(0.945, 0.958, 0.980, 1.0),
		"card": Color(1.0, 1.0, 1.0, 1.0),
		"card_alt": Color(0.925, 0.942, 0.972, 1.0),
		"border": Color(0.08, 0.12, 0.22, 0.08),
		"text": Color(0.08, 0.11, 0.18, 1.0),
		"muted": Color(0.40, 0.46, 0.56, 1.0),
		"track": Color(0.08, 0.12, 0.22, 0.10),
		"nav": Color(0.99, 0.99, 1.0, 0.98)
	}
]

const DEFAULT_SETTINGS := {
	"configured": false,
	"name": "Friend",
	"birth_year": 1998,
	"birth_month": 6,
	"birth_day": 15,
	"birth_hour": 9,
	"birth_minute": 0,
	"leap_mode": 0,
	"show_seconds": true,
	"use_24h": false,
	"show_confetti": true,
	"show_body_stats": true,
	"show_planets": true,
	"greeting": "Wishing you an unforgettable year ahead!",
	"accent_index": 0,
	"appearance_index": 0
}

var settings: Dictionary = {}
var current_tab: int = TAB_COUNTDOWN
var last_second_tick: int = -1
var birthday_confetti_fired: bool = false
var toast_timer: float = 0.0

# Layout roots
var bg_rect: ColorRect
var root_margin: MarginContainer
var main_vbox: VBoxContainer
var header_title: Label
var header_subtitle: Label
var header_action_btn: Button
var content_scroll: ScrollContainer
var content_host: VBoxContainer
var nav_panel: PanelContainer
var nav_buttons: Array[Button] = []
var confetti_layer: Control
var toast_panel: PanelContainer
var toast_label: Label
var onboarding_overlay: PanelContainer

# Live countdown refs
var ring_canvas: Control
var ring_center_title: Label
var ring_center_sub: Label
var ring_center_pct: Label
var cd_day_val: Label
var cd_hour_val: Label
var cd_min_val: Label
var cd_sec_val: Label
var cd_sec_box: PanelContainer
var next_bday_date_lbl: Label
var next_bday_meta_lbl: Label
var greeting_lbl: Label
var elapsed_val_lbl: Label
var half_bday_val_lbl: Label
var landmark_title_lbl: Label
var landmark_val_lbl: Label
var total_hours_cd_lbl: Label
var total_mins_cd_lbl: Label

# Onboarding refs
var ob_name_edit: LineEdit
var ob_month_opt: OptionButton
var ob_day_opt: OptionButton
var ob_year_opt: OptionButton

# Settings refs
var st_name_edit: LineEdit
var st_month_opt: OptionButton
var st_day_opt: OptionButton
var st_year_opt: OptionButton
var st_hour_opt: OptionButton
var st_min_opt: OptionButton
var st_leap_opt: OptionButton
var st_greeting_edit: LineEdit
var st_seconds_chk: CheckButton
var st_24h_chk: CheckButton
var st_confetti_chk: CheckButton
var st_body_chk: CheckButton
var st_planets_chk: CheckButton

# Dynamic insights value labels (kept minimal; rebuilt when tab opened or date changes)
var insights_age_val: Label
var insights_days_val: Label
var insights_hours_val: Label
var insights_mins_val: Label
var insights_weeks_val: Label
var insights_hb_val: Label
var insights_breath_val: Label
var insights_sleep_val: Label

func _ready() -> void:
	randomize()
	_load_settings()
	_build_shell()
	_apply_safe_area()
	_render_current_tab()
	if not bool(settings.get("configured", false)):
		_show_onboarding()
	else:
		_check_birthday_celebration()
	_update_live_values()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and root_margin != null:
		_apply_safe_area()

func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0 and toast_panel != null:
			toast_panel.visible = false

	var now_dt: Dictionary = Time.get_datetime_dict_from_system(false)
	var sec: int = int(now_dt.second)
	if sec != last_second_tick:
		last_second_tick = sec
		_update_live_values()

func _get_theme_palette() -> Dictionary:
	var app_idx: int = clampi(int(settings.get("appearance_index", 0)), 0, APPEARANCE_PRESETS.size() - 1)
	var acc_idx: int = clampi(int(settings.get("accent_index", 0)), 0, ACCENT_PRESETS.size() - 1)
	var p: Dictionary = APPEARANCE_PRESETS[app_idx].duplicate()
	p["accent"] = ACCENT_PRESETS[acc_idx]["color"]
	p["accent_soft"] = Color(p["accent"].r, p["accent"].g, p["accent"].b, 0.16 if app_idx != 2 else 0.12)
	return p

func _make_box(bg: Color, radius: int = 28, border_col: Color = Color(0, 0, 0, 0), border_w: int = 0, pad_x: float = 28.0, pad_y: float = 24.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.border_color = border_col
	sb.set_border_width_all(border_w)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb

func _make_label(txt: String, font_sz: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.horizontal_alignment = align
	if wrap:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return lbl

func _make_button(txt: String, bg: Color, fg: Color, font_sz: int = 32, min_h: float = 84.0, radius: int = 22) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(0, min_h)
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_stylebox_override("normal", _make_box(bg, radius, Color(0, 0, 0, 0), 0, 26, 16))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.08), radius, Color(0, 0, 0, 0), 0, 26, 16))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.10), radius, Color(0, 0, 0, 0), 0, 26, 16))
	btn.add_theme_stylebox_override("focus", _make_box(bg, radius, Color(0, 0, 0, 0), 0, 26, 16))
	return btn

func _make_option_button(p: Dictionary, min_h: float = 76.0) -> OptionButton:
	var opt := OptionButton.new()
	opt.custom_minimum_size = Vector2(0, min_h)
	opt.add_theme_font_size_override("font_size", 30)
	opt.add_theme_color_override("font_color", p.text)
	opt.add_theme_color_override("font_hover_color", p.text)
	opt.add_theme_color_override("font_pressed_color", p.text)
	opt.add_theme_stylebox_override("normal", _make_box(p.card_alt, 18, p.border, 2, 20, 14))
	opt.add_theme_stylebox_override("hover", _make_box(p.card_alt, 18, p.accent, 2, 20, 14))
	opt.add_theme_stylebox_override("pressed", _make_box(p.card_alt, 18, p.accent, 2, 20, 14))
	var pop := opt.get_popup()
	pop.add_theme_font_size_override("font_size", 30)
	return opt

func _make_line_edit(p: Dictionary, placeholder: String, initial: String) -> LineEdit:
	var le := LineEdit.new()
	le.text = initial
	le.placeholder_text = placeholder
	le.custom_minimum_size = Vector2(0, 80)
	le.add_theme_font_size_override("font_size", 32)
	le.add_theme_color_override("font_color", p.text)
	le.add_theme_color_override("font_placeholder_color", p.muted)
	le.add_theme_color_override("caret_color", p.accent)
	le.add_theme_stylebox_override("normal", _make_box(p.card_alt, 18, p.border, 2, 22, 16))
	le.add_theme_stylebox_override("focus", _make_box(p.card_alt, 18, p.accent, 3, 22, 16))
	return le

func _build_shell() -> void:
	var p: Dictionary = _get_theme_palette()

	bg_rect = ColorRect.new()
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.color = p.bg
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_rect)

	root_margin = MarginContainer.new()
	root_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root_margin)

	main_vbox = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 20)
	root_margin.add_child(main_vbox)

	# Header bar
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 16)
	main_vbox.add_child(header_row)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 4)
	header_row.add_child(title_col)

	header_title = _make_label("Birthday Pulse", 54, p.text)
	title_col.add_child(header_title)

	header_subtitle = _make_label("", 28, p.muted)
	title_col.add_child(header_subtitle)

	header_action_btn = _make_button("Celebrate", p.accent_soft, p.accent, 26, 68.0, 34)
	header_action_btn.custom_minimum_size = Vector2(180, 68)
	header_action_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header_action_btn.pressed.connect(_on_header_action)
	header_row.add_child(header_action_btn)

	# Scrollable content
	content_scroll = ScrollContainer.new()
	content_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_vbox.add_child(content_scroll)

	content_host = VBoxContainer.new()
	content_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_host.add_theme_constant_override("separation", 24)
	content_scroll.add_child(content_host)

	# Bottom navigation bar
	nav_panel = PanelContainer.new()
	nav_panel.add_theme_stylebox_override("panel", _make_box(p.nav, 36, p.border, 2, 18, 14))
	main_vbox.add_child(nav_panel)

	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 12)
	nav_panel.add_child(nav_row)

	nav_buttons.clear()
	var tab_names: Array[String] = ["Countdown", "Insights", "Settings"]
	for i in range(tab_names.size()):
		var btn := Button.new()
		btn.text = tab_names[i]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 86)
		btn.add_theme_font_size_override("font_size", 30)
		btn.pressed.connect(_switch_tab.bind(i))
		nav_row.add_child(btn)
		nav_buttons.append(btn)

	# Toast banner
	toast_panel = PanelContainer.new()
	toast_panel.visible = false
	toast_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast_panel.offset_left = 100
	toast_panel.offset_right = -100
	toast_panel.offset_top = 120
	toast_panel.offset_bottom = 200
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.add_theme_stylebox_override("panel", _make_box(p.accent, 28, Color(0, 0, 0, 0), 0, 28, 16))
	add_child(toast_panel)
	toast_label = _make_label("Saved!", 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	toast_panel.add_child(toast_label)

	# Confetti overlay on top
	confetti_layer = Control.new()
	confetti_layer.set_script(ConfettiScript)
	confetti_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	confetti_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(confetti_layer)

func _apply_safe_area() -> void:
	var top_pad: int = 86
	var bot_pad: int = 44
	var side_pad: int = 40
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var win_sz: Vector2i = DisplayServer.window_get_size()
	var vp_sz: Vector2 = get_viewport_rect().size
	if win_sz.y > 0 and safe.size.y > 0:
		var scale_y: float = vp_sz.y / float(win_sz.y)
		var safe_top: int = int(float(safe.position.y) * scale_y)
		var safe_bot: int = int(float(win_sz.y - (safe.position.y + safe.size.y)) * scale_y)
		top_pad = clampi(maxi(safe_top + 20, 64), 64, 150)
		bot_pad = clampi(maxi(safe_bot + 16, 36), 36, 100)
	root_margin.add_theme_constant_override("margin_left", side_pad)
	root_margin.add_theme_constant_override("margin_right", side_pad)
	root_margin.add_theme_constant_override("margin_top", top_pad)
	root_margin.add_theme_constant_override("margin_bottom", bot_pad)

func _restyle_shell() -> void:
	var p: Dictionary = _get_theme_palette()
	bg_rect.color = p.bg
	RenderingServer.set_default_clear_color(p.bg)
	header_title.add_theme_color_override("font_color", p.text)
	header_subtitle.add_theme_color_override("font_color", p.muted)
	header_action_btn.add_theme_color_override("font_color", p.accent)
	header_action_btn.add_theme_color_override("font_hover_color", p.accent)
	header_action_btn.add_theme_color_override("font_pressed_color", p.accent)
	header_action_btn.add_theme_stylebox_override("normal", _make_box(p.accent_soft, 34, Color(0, 0, 0, 0), 0, 22, 12))
	header_action_btn.add_theme_stylebox_override("hover", _make_box(p.accent_soft, 34, p.accent, 2, 22, 12))
	header_action_btn.add_theme_stylebox_override("pressed", _make_box(p.accent_soft, 34, p.accent, 2, 22, 12))
	nav_panel.add_theme_stylebox_override("panel", _make_box(p.nav, 36, p.border, 2, 18, 14))
	toast_panel.add_theme_stylebox_override("panel", _make_box(p.accent, 28, Color(0, 0, 0, 0), 0, 28, 16))
	for i in range(nav_buttons.size()):
		var active: bool = (i == current_tab)
		var btn: Button = nav_buttons[i]
		var bg_col: Color = p.accent if active else Color(0, 0, 0, 0)
		var fg_col: Color = Color.WHITE if active else p.muted
		btn.add_theme_color_override("font_color", fg_col)
		btn.add_theme_color_override("font_hover_color", fg_col)
		btn.add_theme_color_override("font_pressed_color", fg_col)
		btn.add_theme_stylebox_override("normal", _make_box(bg_col, 26, Color(0, 0, 0, 0), 0, 12, 10))
		btn.add_theme_stylebox_override("hover", _make_box(bg_col, 26, Color(0, 0, 0, 0), 0, 12, 10))
		btn.add_theme_stylebox_override("pressed", _make_box(bg_col, 26, Color(0, 0, 0, 0), 0, 12, 10))
		btn.add_theme_stylebox_override("focus", _make_box(bg_col, 26, Color(0, 0, 0, 0), 0, 12, 10))

func _clear_content() -> void:
	ring_canvas = null
	ring_center_title = null
	ring_center_sub = null
	ring_center_pct = null
	cd_day_val = null
	cd_hour_val = null
	cd_min_val = null
	cd_sec_val = null
	cd_sec_box = null
	next_bday_date_lbl = null
	next_bday_meta_lbl = null
	greeting_lbl = null
	elapsed_val_lbl = null
	half_bday_val_lbl = null
	landmark_title_lbl = null
	landmark_val_lbl = null
	total_hours_cd_lbl = null
	total_mins_cd_lbl = null
	insights_age_val = null
	insights_days_val = null
	insights_hours_val = null
	insights_mins_val = null
	insights_weeks_val = null
	insights_hb_val = null
	insights_breath_val = null
	insights_sleep_val = null
	for child in content_host.get_children():
		child.queue_free()

func _switch_tab(tab_index: int) -> void:
	if current_tab == tab_index:
		return
	current_tab = tab_index
	content_scroll.scroll_vertical = 0
	_render_current_tab()
	_update_live_values()

func _on_header_action() -> void:
	if current_tab == TAB_SETTINGS:
		_save_settings_from_ui()
		_show_toast("Settings saved")
		_switch_tab(TAB_COUNTDOWN)
	else:
		if confetti_layer != null:
			confetti_layer.burst(95)
		_show_toast("Happy early celebrations!")

func _render_current_tab() -> void:
	_restyle_shell()
	_clear_content()
	var user_name: String = str(settings.get("name", "Friend")).strip_edges()
	if user_name.is_empty():
		user_name = "Friend"

	match current_tab:
		TAB_COUNTDOWN:
			header_title.text = "Birthday Pulse"
			header_subtitle.text = "Countdown for %s" % user_name
			header_action_btn.text = "Celebrate"
			_build_countdown_tab()
		TAB_INSIGHTS:
			header_title.text = "Life Insights"
			header_subtitle.text = "Everything about your birthday"
			header_action_btn.text = "Celebrate"
			_build_insights_tab()
		TAB_SETTINGS:
			header_title.text = "Settings"
			header_subtitle.text = "Personalize your birthday & app"
			header_action_btn.text = "Done"
			_build_settings_tab()

func _build_countdown_tab() -> void:
	var p: Dictionary = _get_theme_palette()
	var show_sec: bool = bool(settings.get("show_seconds", true))

	# Hero Ring Card
	var hero_card := PanelContainer.new()
	hero_card.add_theme_stylebox_override("panel", _make_box(p.card, 40, p.border, 2, 32, 36))
	content_host.add_child(hero_card)

	var hero_vbox := VBoxContainer.new()
	hero_vbox.add_theme_constant_override("separation", 24)
	hero_card.add_child(hero_vbox)

	# Ring holder with centered labels
	var ring_wrap := Control.new()
	ring_wrap.custom_minimum_size = Vector2(0, 560)
	hero_vbox.add_child(ring_wrap)

	ring_canvas = Control.new()
	ring_canvas.set_script(RingCanvasScript)
	ring_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring_wrap.add_child(ring_canvas)

	var ring_center := VBoxContainer.new()
	ring_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring_center.alignment = BoxContainer.ALIGNMENT_CENTER
	ring_center.add_theme_constant_override("separation", 6)
	ring_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring_wrap.add_child(ring_center)

	ring_center_sub = _make_label("DAYS TO GO", 26, p.muted, HORIZONTAL_ALIGNMENT_CENTER)
	ring_center.add_child(ring_center_sub)

	ring_center_title = _make_label("0", 132, p.text, HORIZONTAL_ALIGNMENT_CENTER)
	ring_center.add_child(ring_center_title)

	ring_center_pct = _make_label("0.0% of year", 28, p.accent, HORIZONTAL_ALIGNMENT_CENTER)
	ring_center.add_child(ring_center_pct)

	# Next birthday info strip
	next_bday_date_lbl = _make_label("", 38, p.text, HORIZONTAL_ALIGNMENT_CENTER, true)
	hero_vbox.add_child(next_bday_date_lbl)

	next_bday_meta_lbl = _make_label("", 28, p.muted, HORIZONTAL_ALIGNMENT_CENTER, true)
	hero_vbox.add_child(next_bday_meta_lbl)

	# Countdown boxes (Days, Hours, Minutes, Seconds)
	var cd_grid := HBoxContainer.new()
	cd_grid.add_theme_constant_override("separation", 16)
	content_host.add_child(cd_grid)

	var day_pair := _make_counter_tile(p, "DAYS")
	cd_grid.add_child(day_pair.panel)
	cd_day_val = day_pair.val

	var hr_pair := _make_counter_tile(p, "HOURS")
	cd_grid.add_child(hr_pair.panel)
	cd_hour_val = hr_pair.val

	var min_pair := _make_counter_tile(p, "MINUTES")
	cd_grid.add_child(min_pair.panel)
	cd_min_val = min_pair.val

	var sec_pair := _make_counter_tile(p, "SECONDS")
	cd_sec_box = sec_pair.panel
	cd_sec_box.visible = show_sec
	cd_grid.add_child(cd_sec_box)
	cd_sec_val = sec_pair.val

	# Alternate total time remaining pill card
	var alt_card := PanelContainer.new()
	alt_card.add_theme_stylebox_override("panel", _make_box(p.card, 28, p.border, 2, 28, 22))
	content_host.add_child(alt_card)

	var alt_row := HBoxContainer.new()
	alt_row.add_theme_constant_override("separation", 20)
	alt_card.add_child(alt_row)

	var th_col := VBoxContainer.new()
	th_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th_col.add_theme_constant_override("separation", 4)
	alt_row.add_child(th_col)
	th_col.add_child(_make_label("TOTAL HOURS LEFT", 22, p.muted, HORIZONTAL_ALIGNMENT_CENTER))
	total_hours_cd_lbl = _make_label("0", 40, p.text, HORIZONTAL_ALIGNMENT_CENTER)
	th_col.add_child(total_hours_cd_lbl)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(2, 68)
	divider.color = p.border
	alt_row.add_child(divider)

	var tm_col := VBoxContainer.new()
	tm_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tm_col.add_theme_constant_override("separation", 4)
	alt_row.add_child(tm_col)
	tm_col.add_child(_make_label("TOTAL MINUTES LEFT", 22, p.muted, HORIZONTAL_ALIGNMENT_CENTER))
	total_mins_cd_lbl = _make_label("0", 40, p.text, HORIZONTAL_ALIGNMENT_CENTER)
	tm_col.add_child(total_mins_cd_lbl)

	# Quick highlights grid
	var quick_grid := GridContainer.new()
	quick_grid.columns = 2
	quick_grid.add_theme_constant_override("h_separation", 18)
	quick_grid.add_theme_constant_override("v_separation", 18)
	content_host.add_child(quick_grid)

	var q1 := _make_stat_tile(p, "DAYS SINCE LAST", "0")
	quick_grid.add_child(q1.panel)
	elapsed_val_lbl = q1.val

	var q2 := _make_stat_tile(p, "HALF-BIRTHDAY", "-")
	quick_grid.add_child(q2.panel)
	half_bday_val_lbl = q2.val

	var q3 := _make_stat_tile(p, "NEXT MILESTONE", "-")
	quick_grid.add_child(q3.panel)
	landmark_title_lbl = q3.title
	landmark_val_lbl = q3.val

	var snap: Dictionary = BirthdayCalc.compute_snapshot(settings)
	var z: Dictionary = snap.zodiac
	var q4 := _make_stat_tile(p, "ZODIAC SIGN", "%s %s" % [str(z.symbol), str(z.name)])
	quick_grid.add_child(q4.panel)

	# Personal message card
	var greet_card := PanelContainer.new()
	greet_card.add_theme_stylebox_override("panel", _make_box(p.accent_soft, 28, p.accent, 2, 28, 24))
	content_host.add_child(greet_card)
	var greet_vbox := VBoxContainer.new()
	greet_vbox.add_theme_constant_override("separation", 8)
	greet_card.add_child(greet_vbox)
	greet_vbox.add_child(_make_label("BIRTHDAY NOTE", 22, p.accent))
	greeting_lbl = _make_label(str(settings.get("greeting", "")), 32, p.text, HORIZONTAL_ALIGNMENT_LEFT, true)
	greet_vbox.add_child(greeting_lbl)

	# Quick edit button
	var edit_btn := _make_button("Edit Birthday & Settings", p.card, p.text, 30, 82.0, 24)
	edit_btn.add_theme_stylebox_override("normal", _make_box(p.card, 24, p.border, 2, 24, 16))
	edit_btn.pressed.connect(_switch_tab.bind(TAB_SETTINGS))
	content_host.add_child(edit_btn)

func _make_counter_tile(p: Dictionary, label_txt: String) -> Dictionary:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _make_box(p.card, 28, p.border, 2, 16, 26))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	var val := _make_label("00", 56, p.text, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(val)
	vb.add_child(_make_label(label_txt, 20, p.muted, HORIZONTAL_ALIGNMENT_CENTER))
	return {"panel": panel, "val": val}

func _make_stat_tile(p: Dictionary, title_txt: String, value_txt: String) -> Dictionary:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _make_box(p.card, 28, p.border, 2, 24, 24))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	var t_lbl := _make_label(title_txt, 21, p.muted)
	vb.add_child(t_lbl)
	var v_lbl := _make_label(value_txt, 34, p.text, HORIZONTAL_ALIGNMENT_LEFT, true)
	vb.add_child(v_lbl)
	return {"panel": panel, "title": t_lbl, "val": v_lbl}

func _make_section_title(p: Dictionary, txt: String) -> Label:
	return _make_label(txt, 24, p.accent)

func _make_info_row(p: Dictionary, left: String, right: String, sub: String = "") -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	vb.add_child(row)
	var l_lbl := _make_label(left, 30, p.muted)
	l_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l_lbl)
	var r_lbl := _make_label(right, 32, p.text, HORIZONTAL_ALIGNMENT_RIGHT)
	row.add_child(r_lbl)
	if not sub.is_empty():
		vb.add_child(_make_label(sub, 24, p.muted, HORIZONTAL_ALIGNMENT_RIGHT, true))
	return vb

func _build_insights_tab() -> void:
	var p: Dictionary = _get_theme_palette()
	var snap: Dictionary = BirthdayCalc.compute_snapshot(settings)
	var use_24h: bool = bool(settings.get("use_24h", false))

	# Exact Age Hero
	var age_card := PanelContainer.new()
	age_card.add_theme_stylebox_override("panel", _make_box(p.card, 34, p.border, 2, 30, 30))
	content_host.add_child(age_card)
	var age_vb := VBoxContainer.new()
	age_vb.add_theme_constant_override("separation", 12)
	age_card.add_child(age_vb)
	age_vb.add_child(_make_section_title(p, "YOUR EXACT AGE"))
	insights_age_val = _make_label("", 46, p.text, HORIZONTAL_ALIGNMENT_LEFT, true)
	age_vb.add_child(insights_age_val)
	var birth_time_str: String = BirthdayCalc.format_time(int(snap.birth_hour), int(snap.birth_minute), use_24h)
	age_vb.add_child(_make_label("Born %s on a %s at %s" % [str(snap.birth_date_text), str(snap.birth_weekday), birth_time_str], 26, p.muted, HORIZONTAL_ALIGNMENT_LEFT, true))

	# Time Lived Grid
	content_host.add_child(_make_section_title(p, "TIME LIVED"))
	var lived_grid := GridContainer.new()
	lived_grid.columns = 2
	lived_grid.add_theme_constant_override("h_separation", 18)
	lived_grid.add_theme_constant_override("v_separation", 18)
	content_host.add_child(lived_grid)

	var t_days := _make_stat_tile(p, "TOTAL DAYS", "0")
	lived_grid.add_child(t_days.panel)
	insights_days_val = t_days.val

	var t_weeks := _make_stat_tile(p, "TOTAL WEEKS", "0")
	lived_grid.add_child(t_weeks.panel)
	insights_weeks_val = t_weeks.val

	var t_hours := _make_stat_tile(p, "TOTAL HOURS", "0")
	lived_grid.add_child(t_hours.panel)
	insights_hours_val = t_hours.val

	var t_mins := _make_stat_tile(p, "TOTAL MINUTES", "0")
	lived_grid.add_child(t_mins.panel)
	insights_mins_val = t_mins.val

	# Birth Profile Card
	content_host.add_child(_make_section_title(p, "BIRTH PROFILE"))
	var prof_card := PanelContainer.new()
	prof_card.add_theme_stylebox_override("panel", _make_box(p.card, 32, p.border, 2, 28, 26))
	content_host.add_child(prof_card)
	var prof_vb := VBoxContainer.new()
	prof_vb.add_theme_constant_override("separation", 20)
	prof_card.add_child(prof_vb)

	var z: Dictionary = snap.zodiac
	var cz: Dictionary = snap.chinese_zodiac
	var bs: Dictionary = snap.birthstone
	prof_vb.add_child(_make_info_row(p, "Western Zodiac", "%s %s" % [str(z.symbol), str(z.name)], "%s element · %s" % [str(z.element), str(z.range)]))
	prof_vb.add_child(_make_info_row(p, "Chinese Zodiac", "%s %s" % [str(cz.element), str(cz.name)], "%s · %s" % [str(cz.polarity), str(cz.trait)]))
	prof_vb.add_child(_make_info_row(p, "Birthstone", str(bs.name), str(bs.meaning)))
	prof_vb.add_child(_make_info_row(p, "Day You Were Born", str(snap.birth_weekday)))
	prof_vb.add_child(_make_info_row(p, "Generation", str(snap.generation)))
	prof_vb.add_child(_make_info_row(p, "Birth Season", str(snap.season)))
	if bool(snap.is_leap_baby):
		var rule_txt: String = "Feb 28" if int(settings.get("leap_mode", 0)) == 0 else "Mar 1"
		prof_vb.add_child(_make_info_row(p, "Leap Year Birthday", "Feb 29 Baby!", "Observed on %s in non-leap years" % rule_txt))

	# Milestones Card
	content_host.add_child(_make_section_title(p, "UPCOMING MILESTONES"))
	var ms_card := PanelContainer.new()
	ms_card.add_theme_stylebox_override("panel", _make_box(p.card, 32, p.border, 2, 28, 26))
	content_host.add_child(ms_card)
	var ms_vb := VBoxContainer.new()
	ms_vb.add_theme_constant_override("separation", 20)
	ms_card.add_child(ms_vb)
	ms_vb.add_child(_make_info_row(p, "Turning %d" % int(snap.turning_age), "%d days" % int(snap.cd_days), str(snap.next_bday_text)))
	ms_vb.add_child(_make_info_row(p, "Half-Birthday", "%d days" % int(snap.days_to_half), str(snap.half_bday_text)))
	ms_vb.add_child(_make_info_row(p, "%dth Landmark Birthday" % int(snap.next_landmark), "%s days" % BirthdayCalc.format_number(int(snap.days_to_landmark)), str(snap.landmark_text)))
	ms_vb.add_child(_make_info_row(p, "%s Days Lived" % BirthdayCalc.format_number(int(snap.next_1k_days)), "%s days" % BirthdayCalc.format_number(int(snap.days_to_1k)), str(snap.date_1k_text)))
	ms_vb.add_child(_make_info_row(p, "%s Days Lived" % BirthdayCalc.format_number(int(snap.next_10k_days)), "%s days" % BirthdayCalc.format_number(int(snap.days_to_10k)), str(snap.date_10k_text)))

	# Fun Body Estimates
	if bool(settings.get("show_body_stats", true)):
		content_host.add_child(_make_section_title(p, "LIFETIME ESTIMATES"))
		var body_card := PanelContainer.new()
		body_card.add_theme_stylebox_override("panel", _make_box(p.card, 32, p.border, 2, 28, 26))
		content_host.add_child(body_card)
		var body_vb := VBoxContainer.new()
		body_vb.add_theme_constant_override("separation", 20)
		body_card.add_child(body_vb)
		var hb_row := _make_info_row_with_ref(p, "Heartbeats (~72/min)", "0")
		body_vb.add_child(hb_row.row)
		insights_hb_val = hb_row.val
		var br_row := _make_info_row_with_ref(p, "Breaths Taken (~16/min)", "0")
		body_vb.add_child(br_row.row)
		insights_breath_val = br_row.val
		var sl_row := _make_info_row_with_ref(p, "Days Spent Sleeping", "0")
		body_vb.add_child(sl_row.row)
		insights_sleep_val = sl_row.val

	# Planetary Ages
	if bool(settings.get("show_planets", true)):
		content_host.add_child(_make_section_title(p, "YOUR AGE ON OTHER PLANETS"))
		var pl_card := PanelContainer.new()
		pl_card.add_theme_stylebox_override("panel", _make_box(p.card, 32, p.border, 2, 28, 26))
		content_host.add_child(pl_card)
		var pl_vb := VBoxContainer.new()
		pl_vb.add_theme_constant_override("separation", 18)
		pl_card.add_child(pl_vb)
		pl_vb.add_child(_make_info_row(p, "Mercury", "%.2f yrs" % float(snap.mercury_age), "88 Earth days per orbit"))
		pl_vb.add_child(_make_info_row(p, "Venus", "%.2f yrs" % float(snap.venus_age), "225 Earth days per orbit"))
		pl_vb.add_child(_make_info_row(p, "Mars", "%.2f yrs" % float(snap.mars_age), "687 Earth days per orbit"))
		pl_vb.add_child(_make_info_row(p, "Jupiter", "%.2f yrs" % float(snap.jupiter_age), "11.86 Earth years per orbit"))
		pl_vb.add_child(_make_info_row(p, "Saturn", "%.2f yrs" % float(snap.saturn_age), "29.45 Earth years per orbit"))

func _make_info_row_with_ref(p: Dictionary, left: String, right: String) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var l_lbl := _make_label(left, 30, p.muted)
	l_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l_lbl)
	var r_lbl := _make_label(right, 32, p.text, HORIZONTAL_ALIGNMENT_RIGHT)
	row.add_child(r_lbl)
	return {"row": row, "val": r_lbl}

func _populate_date_selectors(m_opt: OptionButton, d_opt: OptionButton, y_opt: OptionButton, year_val: int, month_val: int, day_val: int) -> void:
	m_opt.clear()
	for i in range(12):
		m_opt.add_item(BirthdayCalc.MONTH_SHORT[i], i + 1)
	m_opt.select(clampi(month_val - 1, 0, 11))

	var now_year: int = int(Time.get_datetime_dict_from_system(false).year)
	y_opt.clear()
	var sel_y_idx: int = 0
	for idx in range(now_year - 1900 + 1):
		var yr: int = now_year - idx
		y_opt.add_item(str(yr), yr)
		if yr == year_val:
			sel_y_idx = idx
	y_opt.select(sel_y_idx)

	_refresh_day_options(d_opt, year_val, month_val, day_val)

func _refresh_day_options(d_opt: OptionButton, year_val: int, month_val: int, desired_day: int) -> void:
	var max_d: int = BirthdayCalc.days_in_month(year_val, month_val)
	var clamped: int = clampi(desired_day, 1, max_d)
	d_opt.clear()
	for d in range(1, max_d + 1):
		d_opt.add_item(str(d), d)
	d_opt.select(clamped - 1)

func _on_st_date_changed(_idx: int) -> void:
	if st_year_opt == null or st_month_opt == null or st_day_opt == null:
		return
	var y: int = st_year_opt.get_selected_id()
	var m: int = st_month_opt.get_selected_id()
	var d: int = st_day_opt.get_selected_id()
	_refresh_day_options(st_day_opt, y, m, d)
	_save_settings_from_ui()

func _on_ob_date_changed(_idx: int) -> void:
	if ob_year_opt == null or ob_month_opt == null or ob_day_opt == null:
		return
	var y: int = ob_year_opt.get_selected_id()
	var m: int = ob_month_opt.get_selected_id()
	var d: int = ob_day_opt.get_selected_id()
	_refresh_day_options(ob_day_opt, y, m, d)

func _make_toggle_row(p: Dictionary, title_txt: String, initial: bool) -> CheckButton:
	var chk := CheckButton.new()
	chk.text = title_txt
	chk.button_pressed = initial
	chk.custom_minimum_size = Vector2(0, 74)
	chk.add_theme_font_size_override("font_size", 30)
	chk.add_theme_color_override("font_color", p.text)
	chk.add_theme_color_override("font_hover_color", p.text)
	chk.add_theme_color_override("font_pressed_color", p.text)
	chk.toggled.connect(func(_v: bool) -> void: _save_settings_from_ui())
	return chk

func _build_settings_tab() -> void:
	var p: Dictionary = _get_theme_palette()

	# Profile & Date of Birth
	content_host.add_child(_make_section_title(p, "PROFILE & DATE OF BIRTH"))
	var dob_card := PanelContainer.new()
	dob_card.add_theme_stylebox_override("panel", _make_box(p.card, 32, p.border, 2, 28, 28))
	content_host.add_child(dob_card)
	var dob_vb := VBoxContainer.new()
	dob_vb.add_theme_constant_override("separation", 18)
	dob_card.add_child(dob_vb)

	dob_vb.add_child(_make_label("Your Name", 24, p.muted))
	st_name_edit = _make_line_edit(p, "Enter your name", str(settings.get("name", "Friend")))
	st_name_edit.text_submitted.connect(func(_t: String) -> void: _save_settings_from_ui())
	dob_vb.add_child(st_name_edit)

	dob_vb.add_child(_make_label("Date of Birth", 24, p.muted))
	var date_row := HBoxContainer.new()
	date_row.add_theme_constant_override("separation", 14)
	dob_vb.add_child(date_row)

	st_month_opt = _make_option_button(p)
	st_month_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	date_row.add_child(st_month_opt)

	st_day_opt = _make_option_button(p)
	st_day_opt.custom_minimum_size = Vector2(150, 76)
	date_row.add_child(st_day_opt)

	st_year_opt = _make_option_button(p)
	st_year_opt.custom_minimum_size = Vector2(210, 76)
	date_row.add_child(st_year_opt)

	_populate_date_selectors(
		st_month_opt, st_day_opt, st_year_opt,
		int(settings.get("birth_year", 1998)),
		int(settings.get("birth_month", 6)),
		int(settings.get("birth_day", 15))
	)
	st_month_opt.item_selected.connect(_on_st_date_changed)
	st_year_opt.item_selected.connect(_on_st_date_changed)
	st_day_opt.item_selected.connect(func(_i: int) -> void: _save_settings_from_ui())

	dob_vb.add_child(_make_label("Time of Birth (optional)", 24, p.muted))
	var time_row := HBoxContainer.new()
	time_row.add_theme_constant_override("separation", 14)
	dob_vb.add_child(time_row)

	st_hour_opt = _make_option_button(p)
	st_hour_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var use_24h: bool = bool(settings.get("use_24h", false))
	for h in range(24):
		if use_24h:
			st_hour_opt.add_item("%02d" % h, h)
		else:
			var suf: String = "AM" if h < 12 else "PM"
			var h12: int = h % 12
			if h12 == 0:
				h12 = 12
			st_hour_opt.add_item("%d %s" % [h12, suf], h)
	st_hour_opt.select(clampi(int(settings.get("birth_hour", 9)), 0, 23))
	st_hour_opt.item_selected.connect(func(_i: int) -> void: _save_settings_from_ui())
	time_row.add_child(st_hour_opt)

	st_min_opt = _make_option_button(p)
	st_min_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for m in range(60):
		st_min_opt.add_item("%02d min" % m, m)
	st_min_opt.select(clampi(int(settings.get("birth_minute", 0)), 0, 59))
	st_min_opt.item_selected.connect(func(_i: int) -> void: _save_settings_from_ui())
	time_row.add_child(st_min_opt)

	dob_vb.add_child(_make_label("Leap Year Birthday Rule (Feb 29)", 24, p.muted))
	st_leap_opt = _make_option_button(p)
	st_leap_opt.add_item("Celebrate on February 28", 0)
	st_leap_opt.add_item("Celebrate on March 1", 1)
	st_leap_opt.select(clampi(int(settings.get("leap_mode", 0)), 0, 1))
	st_leap_opt.item_selected.connect(func(_i: int) -> void: _save_settings_from_ui())
	dob_vb.add_child(st_leap_opt)

	dob_vb.add_child(_make_label("Custom Birthday Note", 24, p.muted))
	st_greeting_edit = _make_line_edit(p, "Write a wish or reminder", str(settings.get("greeting", "")))
	st_greeting_edit.text_submitted.connect(func(_t: String) -> void: _save_settings_from_ui())
	dob_vb.add_child(st_greeting_edit)

	# Display toggles
	content_host.add_child(_make_section_title(p, "DISPLAY & INSIGHTS"))
	var tog_card := PanelContainer.new()
	tog_card.add_theme_stylebox_override("panel", _make_box(p.card, 32, p.border, 2, 28, 18))
	content_host.add_child(tog_card)
	var tog_vb := VBoxContainer.new()
	tog_vb.add_theme_constant_override("separation", 4)
	tog_card.add_child(tog_vb)

	st_seconds_chk = _make_toggle_row(p, "Show Seconds in Countdown", bool(settings.get("show_seconds", true)))
	tog_vb.add_child(st_seconds_chk)
	st_24h_chk = _make_toggle_row(p, "Use 24-Hour Clock", bool(settings.get("use_24h", false)))
	tog_vb.add_child(st_24h_chk)
	st_confetti_chk = _make_toggle_row(p, "Birthday Confetti Celebration", bool(settings.get("show_confetti", true)))
	tog_vb.add_child(st_confetti_chk)
	st_body_chk = _make_toggle_row(p, "Show Lifetime Estimates", bool(settings.get("show_body_stats", true)))
	tog_vb.add_child(st_body_chk)
	st_planets_chk = _make_toggle_row(p, "Show Planetary Ages", bool(settings.get("show_planets", true)))
	tog_vb.add_child(st_planets_chk)

	# Theme & Appearance
	content_host.add_child(_make_section_title(p, "THEME & APPEARANCE"))
	var theme_card := PanelContainer.new()
	theme_card.add_theme_stylebox_override("panel", _make_box(p.card, 32, p.border, 2, 28, 26))
	content_host.add_child(theme_card)
	var theme_vb := VBoxContainer.new()
	theme_vb.add_theme_constant_override("separation", 18)
	theme_card.add_child(theme_vb)

	theme_vb.add_child(_make_label("Appearance Mode", 24, p.muted))
	var app_row := HBoxContainer.new()
	app_row.add_theme_constant_override("separation", 14)
	theme_vb.add_child(app_row)
	var cur_app: int = int(settings.get("appearance_index", 0))
	for i in range(APPEARANCE_PRESETS.size()):
		var active: bool = (i == cur_app)
		var b_bg: Color = p.accent if active else p.card_alt
		var b_fg: Color = Color.WHITE if active else p.text
		var b := _make_button(str(APPEARANCE_PRESETS[i].name), b_bg, b_fg, 28, 72.0, 20)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_on_appearance_selected.bind(i))
		app_row.add_child(b)

	theme_vb.add_child(_make_label("Accent Color", 24, p.muted))
	var acc_row := HBoxContainer.new()
	acc_row.add_theme_constant_override("separation", 12)
	theme_vb.add_child(acc_row)
	var cur_acc: int = int(settings.get("accent_index", 0))
	for i in range(ACCENT_PRESETS.size()):
		var col: Color = ACCENT_PRESETS[i].color
		var active_a: bool = (i == cur_acc)
		var ab := Button.new()
		ab.text = str(ACCENT_PRESETS[i].name) if active_a else ""
		ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ab.custom_minimum_size = Vector2(0, 74)
		ab.add_theme_font_size_override("font_size", 22)
		ab.add_theme_color_override("font_color", Color.WHITE)
		ab.add_theme_stylebox_override("normal", _make_box(col, 20, Color.WHITE if active_a else Color(0, 0, 0, 0), 4 if active_a else 0, 8, 8))
		ab.add_theme_stylebox_override("hover", _make_box(col.lightened(0.08), 20, Color.WHITE, 3, 8, 8))
		ab.add_theme_stylebox_override("pressed", _make_box(col.darkened(0.1), 20, Color.WHITE, 3, 8, 8))
		ab.pressed.connect(_on_accent_selected.bind(i))
		acc_row.add_child(ab)

	# Save & Reset Buttons
	var save_btn := _make_button("Save All Changes", p.accent, Color.WHITE, 32, 92.0, 24)
	save_btn.pressed.connect(func() -> void:
		_save_settings_from_ui()
		_show_toast("All settings saved!")
	)
	content_host.add_child(save_btn)

	var reset_btn := _make_button("Reset to Defaults", p.card, Color(0.96, 0.36, 0.36, 1.0), 28, 80.0, 22)
	reset_btn.add_theme_stylebox_override("normal", _make_box(p.card, 22, Color(0.96, 0.36, 0.36, 0.35), 2, 24, 14))
	reset_btn.pressed.connect(_on_reset_pressed)
	content_host.add_child(reset_btn)

func _on_appearance_selected(index: int) -> void:
	_save_settings_from_ui(false)
	settings["appearance_index"] = index
	_persist_settings()
	_render_current_tab()
	_show_toast("Theme updated")

func _on_accent_selected(index: int) -> void:
	_save_settings_from_ui(false)
	settings["accent_index"] = index
	_persist_settings()
	_render_current_tab()
	_show_toast("Accent updated")

func _on_reset_pressed() -> void:
	settings = DEFAULT_SETTINGS.duplicate(true)
	settings["configured"] = true
	_persist_settings()
	_render_current_tab()
	_update_live_values()
	_show_toast("Defaults restored")

func _save_settings_from_ui(persist: bool = true) -> void:
	if st_name_edit == null:
		return
	var old_24h: bool = bool(settings.get("use_24h", false))
	var clean_name: String = st_name_edit.text.strip_edges()
	settings["name"] = clean_name if not clean_name.is_empty() else "Friend"
	settings["birth_month"] = st_month_opt.get_selected_id()
	settings["birth_year"] = st_year_opt.get_selected_id()
	settings["birth_day"] = BirthdayCalc.clamp_day(int(settings["birth_year"]), int(settings["birth_month"]), st_day_opt.get_selected_id())
	settings["birth_hour"] = st_hour_opt.get_selected_id()
	settings["birth_minute"] = st_min_opt.get_selected_id()
	settings["leap_mode"] = st_leap_opt.get_selected_id()
	settings["greeting"] = st_greeting_edit.text.strip_edges()
	settings["show_seconds"] = st_seconds_chk.button_pressed
	settings["use_24h"] = st_24h_chk.button_pressed
	settings["show_confetti"] = st_confetti_chk.button_pressed
	settings["show_body_stats"] = st_body_chk.button_pressed
	settings["show_planets"] = st_planets_chk.button_pressed
	settings["configured"] = true
	if persist:
		_persist_settings()
		birthday_confetti_fired = false
		_update_live_values()
		if old_24h != bool(settings["use_24h"]) and current_tab == TAB_SETTINGS:
			_render_current_tab()

func _update_live_values() -> void:
	var p: Dictionary = _get_theme_palette()
	var snap: Dictionary = BirthdayCalc.compute_snapshot(settings)
	var is_today: bool = bool(snap.is_birthday_today)
	var pct: float = float(snap.year_progress) * 100.0

	if is_today and not birthday_confetti_fired and bool(settings.get("show_confetti", true)):
		birthday_confetti_fired = true
		if confetti_layer != null:
			confetti_layer.burst(130)

	if current_tab == TAB_COUNTDOWN and ring_canvas != null:
		ring_canvas.configure(float(snap.year_progress), p.accent, p.track, is_today)
		if is_today:
			ring_center_sub.text = "TODAY IS THE DAY"
			ring_center_title.text = "%d" % int(snap.age_years)
			ring_center_pct.text = "Happy Birthday!"
			next_bday_date_lbl.text = "Happy %dth Birthday, %s!" % [int(snap.age_years), str(settings.get("name", "Friend"))]
			next_bday_meta_lbl.text = "Next birthday in %d days · %s" % [int(snap.cd_days), str(snap.next_bday_text)]
		else:
			ring_center_sub.text = "DAYS TO GO"
			ring_center_title.text = str(int(snap.cd_days))
			ring_center_pct.text = "%.1f%% of year passed" % pct
			next_bday_date_lbl.text = str(snap.next_bday_text)
			var time_str: String = BirthdayCalc.format_time(int(snap.birth_hour), int(snap.birth_minute), bool(settings.get("use_24h", false)))
			next_bday_meta_lbl.text = "Turning %d · Born on %s at %s" % [int(snap.turning_age), str(snap.birth_weekday), time_str]

		cd_day_val.text = "%02d" % int(snap.cd_days)
		cd_hour_val.text = "%02d" % int(snap.cd_hours)
		cd_min_val.text = "%02d" % int(snap.cd_minutes)
		cd_sec_val.text = "%02d" % int(snap.cd_seconds)
		cd_sec_box.visible = bool(settings.get("show_seconds", true))

		total_hours_cd_lbl.text = BirthdayCalc.format_number(int(snap.total_cd_hours))
		total_mins_cd_lbl.text = BirthdayCalc.format_number(int(snap.total_cd_minutes))
		elapsed_val_lbl.text = "%s days" % BirthdayCalc.format_number(int(snap.days_since_last))
		half_bday_val_lbl.text = "%s (%dd)" % [str(snap.half_bday_text).split(",")[0], int(snap.days_to_half)]
		landmark_title_lbl.text = "TURNING %d" % int(snap.next_landmark)
		landmark_val_lbl.text = "%s days" % BirthdayCalc.format_number(int(snap.days_to_landmark))

	elif current_tab == TAB_INSIGHTS and insights_age_val != null:
		insights_age_val.text = "%d yrs, %d mo, %d days" % [int(snap.age_years), int(snap.age_months), int(snap.age_days)]
		insights_days_val.text = BirthdayCalc.format_number(int(snap.total_days_lived))
		insights_weeks_val.text = BirthdayCalc.format_number(int(snap.total_weeks_lived))
		insights_hours_val.text = BirthdayCalc.format_number(int(snap.total_hours_lived))
		insights_mins_val.text = BirthdayCalc.format_number(int(snap.total_minutes_lived))
		if insights_hb_val != null:
			insights_hb_val.text = BirthdayCalc.format_number(int(snap.heartbeats))
		if insights_breath_val != null:
			insights_breath_val.text = BirthdayCalc.format_number(int(snap.breaths))
		if insights_sleep_val != null:
			insights_sleep_val.text = "%s days" % BirthdayCalc.format_number(int(snap.sleep_days))

func _check_birthday_celebration() -> void:
	var snap: Dictionary = BirthdayCalc.compute_snapshot(settings)
	if bool(snap.is_birthday_today) and bool(settings.get("show_confetti", true)):
		birthday_confetti_fired = true
		confetti_layer.burst(130)

func _show_onboarding() -> void:
	var p: Dictionary = _get_theme_palette()
	onboarding_overlay = PanelContainer.new()
	onboarding_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	onboarding_overlay.add_theme_stylebox_override("panel", _make_box(Color(p.bg.r, p.bg.g, p.bg.b, 0.94), 0, Color(0, 0, 0, 0), 0, 56, 80))
	add_child(onboarding_overlay)

	var center := VBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 28)
	onboarding_overlay.add_child(center)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_box(p.card, 40, p.border, 2, 42, 46))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 22)
	card.add_child(vb)

	vb.add_child(_make_label("Welcome to Birthday Pulse", 48, p.text, HORIZONTAL_ALIGNMENT_CENTER, true))
	vb.add_child(_make_label("Enter your date of birth to start your live countdown and unlock personal insights. You can edit everything anytime in Settings.", 28, p.muted, HORIZONTAL_ALIGNMENT_CENTER, true))

	vb.add_child(_make_label("Your Name", 24, p.muted))
	ob_name_edit = _make_line_edit(p, "e.g. Alex", "")
	vb.add_child(ob_name_edit)

	vb.add_child(_make_label("Date of Birth", 24, p.muted))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)

	ob_month_opt = _make_option_button(p, 84.0)
	ob_month_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(ob_month_opt)

	ob_day_opt = _make_option_button(p, 84.0)
	ob_day_opt.custom_minimum_size = Vector2(150, 84)
	row.add_child(ob_day_opt)

	ob_year_opt = _make_option_button(p, 84.0)
	ob_year_opt.custom_minimum_size = Vector2(220, 84)
	row.add_child(ob_year_opt)

	_populate_date_selectors(
		ob_month_opt, ob_day_opt, ob_year_opt,
		int(settings.get("birth_year", 1998)),
		int(settings.get("birth_month", 6)),
		int(settings.get("birth_day", 15))
	)
	ob_month_opt.item_selected.connect(_on_ob_date_changed)
	ob_year_opt.item_selected.connect(_on_ob_date_changed)

	var start_btn := _make_button("Start Countdown", p.accent, Color.WHITE, 34, 96.0, 26)
	start_btn.pressed.connect(_on_onboarding_submit)
	vb.add_child(start_btn)

func _on_onboarding_submit() -> void:
	var nm: String = ob_name_edit.text.strip_edges()
	settings["name"] = nm if not nm.is_empty() else "Friend"
	settings["birth_year"] = ob_year_opt.get_selected_id()
	settings["birth_month"] = ob_month_opt.get_selected_id()
	settings["birth_day"] = BirthdayCalc.clamp_day(int(settings["birth_year"]), int(settings["birth_month"]), ob_day_opt.get_selected_id())
	settings["configured"] = true
	_persist_settings()
	if onboarding_overlay != null:
		onboarding_overlay.queue_free()
		onboarding_overlay = null
	current_tab = TAB_COUNTDOWN
	_render_current_tab()
	_update_live_values()
	if bool(settings.get("show_confetti", true)):
		confetti_layer.burst(80)

func _show_toast(msg: String) -> void:
	if toast_panel == null:
		return
	toast_label.text = msg
	toast_panel.visible = true
	toast_timer = 2.0

func _load_settings() -> void:
	settings = DEFAULT_SETTINGS.duplicate(true)
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		for key in DEFAULT_SETTINGS.keys():
			settings[key] = cfg.get_value("user", str(key), DEFAULT_SETTINGS[key])

func _persist_settings() -> void:
	var cfg := ConfigFile.new()
	for key in settings.keys():
		cfg.set_value("user", str(key), settings[key])
	cfg.save(SAVE_PATH)
