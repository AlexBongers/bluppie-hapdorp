extends CanvasLayer
class_name GameHUD

# Ultra-Clean, Kid-Friendly Minimal-Text HUD for Samsung Tab A9+ & Desktop!
# - ZERO popups, ZERO toast ribbons, ZERO bottom text control strips during gameplay!
# - Top-right compact iconic pill: Score, 5 Hearts, 3 Secret Star slots, compact remaining counter, optional 2:00 timer,
#   and a tappable colored Ability Drop pill when wearing a Copy Ability crown!
# - Start menu features 4 live glossy Bluppie color dots + clean buttons!
# - World Select shows 3 crisp 3D postcards with saved Star ratings & Best Scores!

signal world_selected(world_id: int, free_eat: bool)
signal next_world_requested()
signal resume_requested()
signal restart_requested()
signal return_to_menu_requested()
signal quit_requested()
signal preview_world_music(music_key: String)
signal bluppie_color_changed(color_idx: int)
signal drop_ability_requested()

var settings: GameSettings
var audio: AudioManager

# Minimal Gameplay HUD
var _hud_root: Control
var _score_label: Label
var _hearts_label: Label
var _stars_label: Label
var _remaining_label: Label
var _timer_panel: PanelContainer
var _timer_label: Label
var _ability_btn: Button
var _hole_display_name: String = "Het Grote Gat"

# Menus & overlays
var _menu_backdrop: ColorRect
var _start_panel: Control
var _title_box: VBoxContainer
var _start_play_btn: Button
var _color_btns: Array[Button] = []
var _anim_buttons: Array[Control] = []

# World Select Screen
var _world_select_panel: Control
var _world_card_btns: Array[Button] = []
var _world_star_lbls: Array[Label] = []
var _world_score_lbls: Array[Label] = []
var _world_mode_btn: Button
var _world_back_btn: Button

var _pause_card: PanelContainer
var _pause_resume_btn: Button
var _pause_fps: Label
var _play_start_ms: int
var _play_start_frame: int
var _last_party_second := -1
var _last_remaining := -1

var _settings_card: PanelContainer
var _settings_first_ctrl: Control
var _free_eat_chk: CheckButton
var _music_slider: HSlider
var _music_val_lbl: Label
var _sfx_slider: HSlider
var _sfx_val_lbl: Label
var _sens_slider: HSlider
var _sens_val_lbl: Label
var _invert_chk: CheckButton
var _rumble_chk: CheckButton
var _fullscreen_chk: CheckButton
var _quality_chk: CheckButton

var _victory_card: PanelContainer
var _victory_stars_lbl: Label
var _victory_summary: Label
var _victory_replay_btn: Button

var _current_screen: String = "start"
var _subscreen_return: String = "start"
var _menu_time: float = 0.0
var _syncing_sliders: bool = false

const COL_CREAM := Color(1.0, 0.985, 0.94, 0.96)
const COL_CREAM_SOFT := Color(1.0, 0.98, 0.92, 0.90)
const COL_INK := Color(0.11, 0.21, 0.38)
const COL_INK_SOFT := Color(0.24, 0.35, 0.52)
const COL_SKY := Color(0.16, 0.68, 0.98)
const COL_SKY_LIGHT := Color(0.28, 0.80, 1.0)
const COL_GOLD := Color(1.0, 0.72, 0.16)
const COL_GOLD_LIGHT := Color(1.0, 0.82, 0.28)
const COL_MINT := Color(0.18, 0.76, 0.58)
const COL_MINT_LIGHT := Color(0.26, 0.86, 0.68)
const COL_BERRY := Color(0.96, 0.38, 0.58)
const COL_BERRY_LIGHT := Color(1.0, 0.48, 0.68)
const COL_LILAC := Color(0.56, 0.42, 0.94)
const COL_LILAC_LIGHT := Color(0.66, 0.52, 1.0)


func _ready() -> void:
	layer = 10
	_build_gameplay_hud()
	_build_menus()


func _make_card_style(
	bg: Color,
	border: Color,
	radius: int = 24,
	border_w: int = 4,
	pad_x: int = 20,
	pad_y: int = 12,
	shadow_col: Color = Color(0.08, 0.20, 0.42, 0.20)
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.shadow_color = shadow_col
	sb.shadow_size = 0 if GameSettings.is_mobile_device() else 12
	sb.shadow_offset = Vector2(0, 5)
	return sb


func _make_candy_button(text: String, bg: Color, hover: Color, min_w: float = 240.0, font_sz: int = 20) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 54)
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color(1.0, 0.99, 0.82))
	b.add_theme_color_override("font_outline_color", bg.darkened(0.45))
	b.add_theme_constant_override("outline_size", 4)

	var normal_sb := _make_card_style(bg, Color.WHITE, 26, 4, 22, 10, bg.darkened(0.45) * Color(1, 1, 1, 0.42))
	normal_sb.border_width_bottom = 6
	var hover_sb := _make_card_style(hover, Color(1.0, 0.95, 0.55), 26, 5, 22, 10, bg.darkened(0.35) * Color(1, 1, 1, 0.50))
	hover_sb.border_width_bottom = 6
	var focus_sb := _make_card_style(hover, Color(1.0, 0.85, 0.22), 26, 5, 22, 10, Color(1.0, 0.72, 0.12, 0.48))
	focus_sb.border_width_bottom = 6
	var press_sb := _make_card_style(bg.darkened(0.14), Color.WHITE, 26, 4, 22, 10, Color(0, 0, 0, 0.2))

	b.add_theme_stylebox_override("normal", normal_sb)
	b.add_theme_stylebox_override("hover", hover_sb)
	b.add_theme_stylebox_override("focus", focus_sb)
	b.add_theme_stylebox_override("pressed", press_sb)
	b.focus_entered.connect(func():
		if audio:
			audio.play_ui_click(1.18)
	)
	b.pressed.connect(func():
		if audio:
			audio.play_ui_click(0.96)
	)
	_anim_buttons.append(b)
	return b


func _build_gameplay_hud() -> void:
	_hud_root = Control.new()
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_root)

	# --- TOP CENTER (ONLY visible in 2:00 Party Mode): Ultra-compact Timer Pill ---
	var timer_wrap := CenterContainer.new()
	timer_wrap.anchor_left = 0.0
	timer_wrap.anchor_right = 1.0
	timer_wrap.offset_top = 18
	timer_wrap.offset_bottom = 72
	timer_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(timer_wrap)

	_timer_panel = PanelContainer.new()
	_timer_panel.visible = false
	_timer_panel.add_theme_stylebox_override("panel", _make_card_style(COL_CREAM_SOFT, COL_BERRY, 22, 4, 22, 8))
	timer_wrap.add_child(_timer_panel)

	_timer_label = Label.new()
	_timer_label.text = "2:00"
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.add_theme_font_size_override("font_size", 24)
	_timer_label.add_theme_color_override("font_color", COL_BERRY)
	_timer_panel.add_child(_timer_label)

	# --- TOP RIGHT: Ultra-Clean Iconic Pill (Score, Hearts, 3 Secret Stars, Remaining, Tappable Ability Badge) ---
	var right_box := VBoxContainer.new()
	right_box.anchor_left = 1.0
	right_box.anchor_right = 1.0
	right_box.offset_left = -215
	right_box.offset_right = -18
	right_box.offset_top = 18
	right_box.add_theme_constant_override("separation", 8)
	right_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(right_box)

	var score_card := PanelContainer.new()
	score_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_card.add_theme_stylebox_override(
		"panel",
		_make_card_style(COL_CREAM_SOFT, COL_GOLD, 22, 4, 16, 10)
	)
	right_box.add_child(score_card)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 2)
	sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_card.add_child(sv)

	_score_label = Label.new()
	_score_label.text = "★ 0"
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_score_label.add_theme_font_size_override("font_size", 24)
	_score_label.add_theme_color_override("font_color", Color(0.88, 0.48, 0.04))
	sv.add_child(_score_label)

	_hearts_label = Label.new()
	_hearts_label.text = "♥ ♥ ♥ ♥ ♥"
	_hearts_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hearts_label.add_theme_font_size_override("font_size", 18)
	_hearts_label.add_theme_color_override("font_color", COL_BERRY)
	sv.add_child(_hearts_label)

	var meta_row := HBoxContainer.new()
	meta_row.alignment = BoxContainer.ALIGNMENT_END
	meta_row.add_theme_constant_override("separation", 12)
	sv.add_child(meta_row)

	_stars_label = Label.new()
	_stars_label.text = "☆ ☆ ☆"
	_stars_label.add_theme_font_size_override("font_size", 16)
	_stars_label.add_theme_color_override("font_color", Color(0.92, 0.64, 0.04))
	meta_row.add_child(_stars_label)

	_remaining_label = Label.new()
	_remaining_label.text = "● 100"
	_remaining_label.add_theme_font_size_override("font_size", 15)
	_remaining_label.add_theme_color_override("font_color", COL_INK)
	meta_row.add_child(_remaining_label)

	# Tappable Copy Ability Drop Button (tap to remove crown & return to Star shots!)
	_ability_btn = Button.new()
	_ability_btn.visible = false
	_ability_btn.focus_mode = Control.FOCUS_NONE
	_ability_btn.custom_minimum_size = Vector2(0, 42)
	_ability_btn.add_theme_font_size_override("font_size", 16)
	_ability_btn.add_theme_color_override("font_color", Color.WHITE)
	_ability_btn.pressed.connect(func():
		if audio:
			audio.play_ui_click(0.92)
		drop_ability_requested.emit()
	)
	right_box.add_child(_ability_btn)


func _build_menus() -> void:
	_menu_backdrop = ColorRect.new()
	_menu_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_backdrop.color = Color(0.06, 0.14, 0.28, 0.0)
	add_child(_menu_backdrop)

	# === 1. ULTRA-CLEAN START MENU WITH LIVE BLUPPIE COLOR DOTS ===
	_start_panel = Control.new()
	_start_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_backdrop.add_child(_start_panel)

	var start_margin := MarginContainer.new()
	start_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	start_margin.add_theme_constant_override("margin_left", 42)
	start_margin.add_theme_constant_override("margin_top", 30)
	start_margin.add_theme_constant_override("margin_right", 42)
	start_margin.add_theme_constant_override("margin_bottom", 26)
	_start_panel.add_child(start_margin)

	var main_col := VBoxContainer.new()
	main_col.add_theme_constant_override("separation", 16)
	start_margin.add_child(main_col)

	_title_box = VBoxContainer.new()
	main_col.add_child(_title_box)

	var title_card := PanelContainer.new()
	title_card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var tc_style := _make_card_style(COL_CREAM, COL_GOLD, 30, 5, 28, 14, Color(0.06, 0.24, 0.52, 0.25))
	tc_style.border_width_bottom = 8
	title_card.add_theme_stylebox_override("panel", tc_style)
	_title_box.add_child(title_card)

	var title := Label.new()
	title.text = "BLUPPIE'S HAPDORP"
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", COL_SKY)
	title.add_theme_color_override("font_outline_color", Color(0.07, 0.26, 0.56))
	title.add_theme_constant_override("outline_size", 10)
	title_card.add_child(title)

	# 4 Cute Glossy Bluppie Color Picker Dots (zero text needed!)
	var color_pill := PanelContainer.new()
	color_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	color_pill.add_theme_stylebox_override("panel", _make_card_style(COL_CREAM, COL_SKY, 26, 4, 14, 10))
	main_col.add_child(color_pill)

	var color_row := HBoxContainer.new()
	color_row.add_theme_constant_override("separation", 12)
	color_pill.add_child(color_row)

	_color_btns.clear()
	for ci in range(GameSettings.BLUPPIE_COLORS.size()):
		var col_val: Color = GameSettings.BLUPPIE_COLORS[ci]
		var cb := Button.new()
		cb.custom_minimum_size = Vector2(46, 46)
		cb.focus_mode = Control.FOCUS_ALL
		cb.text = ""
		var idx := ci
		cb.pressed.connect(func():
			if settings:
				settings.bluppie_color_idx = idx
				settings.save_settings()
			_refresh_color_dots()
			if audio:
				audio.play_ui_click(1.15)
			bluppie_color_changed.emit(idx)
		)
		color_row.add_child(cb)
		_color_btns.append(cb)
	_refresh_color_dots()

	var btn_col := VBoxContainer.new()
	btn_col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn_col.add_theme_constant_override("separation", 12)
	main_col.add_child(btn_col)

	_start_play_btn = _make_candy_button("Spelen!", COL_SKY, COL_SKY_LIGHT, 280.0, 24)
	_start_play_btn.pressed.connect(func(): show_world_select("start"))
	btn_col.add_child(_start_play_btn)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 12)
	btn_col.add_child(row2)

	var opt_btn := _make_candy_button("Opties", COL_MINT, COL_MINT_LIGHT, 134.0, 18)
	opt_btn.pressed.connect(func(): show_settings("start"))
	row2.add_child(opt_btn)

	if not (OS.has_feature("android") or OS.has_feature("ios")):
		var quit_btn := _make_candy_button("Stop", COL_BERRY, COL_BERRY_LIGHT, 134.0, 18)
		quit_btn.pressed.connect(func(): quit_requested.emit())
		row2.add_child(quit_btn)

	# === 2. CLEAN VISUAL WORLD SELECT SCREEN ===
	_build_world_select_screen()

	# === CENTERED MODAL CONTAINER ===
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_backdrop.add_child(center)

	# === 3. PAUSE MENU ===
	_pause_card = PanelContainer.new()
	_pause_card.custom_minimum_size = Vector2(360, 0)
	_pause_card.add_theme_stylebox_override("panel", _make_card_style(COL_CREAM, COL_GOLD, 28, 5, 26, 22))
	_pause_card.visible = false
	center.add_child(_pause_card)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 11)
	_pause_card.add_child(pv)

	var ptitle := Label.new()
	ptitle.text = "Pauze"
	ptitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ptitle.add_theme_font_size_override("font_size", 34)
	ptitle.add_theme_color_override("font_color", COL_SKY)
	ptitle.add_theme_color_override("font_outline_color", Color(0.08, 0.25, 0.54))
	ptitle.add_theme_constant_override("outline_size", 6)
	pv.add_child(ptitle)

	_pause_resume_btn = _make_candy_button("Verder", COL_SKY, COL_SKY_LIGHT, 280.0, 21)
	_pause_resume_btn.pressed.connect(func(): resume_requested.emit())
	pv.add_child(_pause_resume_btn)

	var p_world := _make_candy_button("Werelden", COL_GOLD, COL_GOLD_LIGHT, 280.0, 19)
	p_world.pressed.connect(func(): show_world_select("pause"))
	pv.add_child(p_world)

	var p_restart := _make_candy_button("Opnieuw", COL_MINT, COL_MINT_LIGHT, 280.0, 19)
	p_restart.pressed.connect(func(): restart_requested.emit())
	pv.add_child(p_restart)

	var p_set := _make_candy_button("Opties", COL_LILAC, COL_LILAC_LIGHT, 280.0, 19)
	p_set.pressed.connect(func(): show_settings("pause"))
	pv.add_child(p_set)

	var p_menu := _make_candy_button("Startmenu", COL_BERRY, COL_BERRY_LIGHT, 280.0, 18)
	p_menu.pressed.connect(func(): return_to_menu_requested.emit())
	pv.add_child(p_menu)
	if GameSettings.is_mobile_device():
		_pause_fps = Label.new()
		_pause_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_pause_fps.add_theme_color_override("font_color", COL_INK_SOFT)
		pv.add_child(_pause_fps)

	# === 4. COMPACT SETTINGS PANEL ===
	_settings_card = PanelContainer.new()
	_settings_card.custom_minimum_size = Vector2(520, 0)
	_settings_card.add_theme_stylebox_override("panel", _make_card_style(COL_CREAM, COL_SKY, 28, 5, 26, 20))
	_settings_card.visible = false
	center.add_child(_settings_card)

	var sv2 := VBoxContainer.new()
	sv2.add_theme_constant_override("separation", 10)
	_settings_card.add_child(sv2)

	var stitle := Label.new()
	stitle.text = "Opties"
	stitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stitle.add_theme_font_size_override("font_size", 32)
	stitle.add_theme_color_override("font_color", COL_SKY)
	stitle.add_theme_color_override("font_outline_color", Color(0.08, 0.25, 0.54))
	stitle.add_theme_constant_override("outline_size", 6)
	sv2.add_child(stitle)

	_free_eat_chk = _make_toggle("Alles direct opeten")
	_free_eat_chk.toggled.connect(func(v):
		if not _syncing_sliders and settings:
			settings.free_eat_mode = v
			settings.save_settings()
	)
	sv2.add_child(_free_eat_chk)
	_settings_first_ctrl = _free_eat_chk

	var r_mus := _make_slider_row("Muziek", 0.0, 100.0, 5.0)
	_music_slider = r_mus["slider"]
	_music_val_lbl = r_mus["value"]
	_music_slider.value_changed.connect(_on_music_slider)
	sv2.add_child(r_mus["row"])

	var r_sfx := _make_slider_row("Geluid", 0.0, 100.0, 5.0)
	_sfx_slider = r_sfx["slider"]
	_sfx_val_lbl = r_sfx["value"]
	_sfx_slider.value_changed.connect(_on_sfx_slider)
	sv2.add_child(r_sfx["row"])

	var r_sens := _make_slider_row("Camera", 40.0, 220.0, 10.0)
	_sens_slider = r_sens["slider"]
	_sens_val_lbl = r_sens["value"]
	_sens_slider.value_changed.connect(_on_sens_slider)
	sv2.add_child(r_sens["row"])

	_invert_chk = _make_toggle("Camera omkeren")
	_invert_chk.toggled.connect(func(v):
		if not _syncing_sliders and settings:
			settings.invert_y = v
			settings.save_settings()
	)
	sv2.add_child(_invert_chk)

	_rumble_chk = _make_toggle("Trillen")
	_rumble_chk.toggled.connect(func(v):
		if not _syncing_sliders and settings:
			settings.rumble_enabled = v
			settings.save_settings()
	)
	sv2.add_child(_rumble_chk)

	_fullscreen_chk = _make_toggle("Volledig scherm")
	_fullscreen_chk.toggled.connect(func(v):
		if not _syncing_sliders and settings:
			settings.fullscreen = v
			settings.save_settings()
	)
	if OS.has_feature("android") or OS.has_feature("ios"):
		_fullscreen_chk.visible = false
	sv2.add_child(_fullscreen_chk)

	_quality_chk = _make_toggle("Extra glans")
	_quality_chk.toggled.connect(func(v):
		if not _syncing_sliders and settings:
			settings.high_quality = v
			settings.save_settings()
	)
	sv2.add_child(_quality_chk)

	var s_btns := HBoxContainer.new()
	s_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	s_btns.add_theme_constant_override("separation", 14)
	sv2.add_child(s_btns)

	var back_set_btn := _make_candy_button("Terug", COL_SKY, COL_SKY_LIGHT, 200.0, 20)
	back_set_btn.pressed.connect(func(): _close_subscreen())
	s_btns.add_child(back_set_btn)

	# === 5. CLEAN CELEBRATORY VICTORY PANEL ===
	_victory_card = PanelContainer.new()
	_victory_card.custom_minimum_size = Vector2(520, 0)
	_victory_card.add_theme_stylebox_override("panel", _make_card_style(COL_CREAM, COL_GOLD, 30, 6, 28, 24))
	_victory_card.visible = false
	center.add_child(_victory_card)

	var vv := VBoxContainer.new()
	vv.add_theme_constant_override("separation", 12)
	_victory_card.add_child(vv)

	_victory_stars_lbl = Label.new()
	_victory_stars_lbl.text = "★  ★  ★"
	_victory_stars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_stars_lbl.add_theme_font_size_override("font_size", 46)
	_victory_stars_lbl.add_theme_color_override("font_color", COL_GOLD)
	_victory_stars_lbl.add_theme_color_override("font_outline_color", Color(0.55, 0.25, 0.02))
	_victory_stars_lbl.add_theme_constant_override("outline_size", 8)
	vv.add_child(_victory_stars_lbl)

	_victory_summary = Label.new()
	_victory_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_summary.add_theme_font_size_override("font_size", 26)
	_victory_summary.add_theme_color_override("font_color", COL_INK)
	vv.add_child(_victory_summary)

	var v_row := HBoxContainer.new()
	v_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v_row.add_theme_constant_override("separation", 12)
	vv.add_child(v_row)

	_victory_replay_btn = _make_candy_button("Volgende", COL_MINT, COL_MINT_LIGHT, 165.0, 20)
	_victory_replay_btn.pressed.connect(func(): next_world_requested.emit())
	v_row.add_child(_victory_replay_btn)

	var v_worlds := _make_candy_button("Werelden", COL_SKY, COL_SKY_LIGHT, 155.0, 19)
	v_worlds.pressed.connect(func(): show_world_select("start"))
	v_row.add_child(v_worlds)

	var v_again := _make_candy_button("Opnieuw", COL_GOLD, COL_GOLD_LIGHT, 155.0, 19)
	v_again.pressed.connect(func(): restart_requested.emit())
	v_row.add_child(v_again)


func _refresh_color_dots() -> void:
	var sel := settings.bluppie_color_idx if settings else 0
	for i in range(_color_btns.size()):
		var b := _color_btns[i]
		var col_val: Color = GameSettings.BLUPPIE_COLORS[i]
		var is_sel := (i == sel)
		var border := COL_GOLD if is_sel else Color.WHITE
		var bw := 5 if is_sel else 3
		var sb := _make_card_style(col_val, border, 23, bw, 4, 4, col_val.darkened(0.4) * Color(1, 1, 1, 0.45))
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("focus", sb)
		b.add_theme_stylebox_override("pressed", sb)
		b.text = "★" if is_sel else ""
		b.add_theme_font_size_override("font_size", 20)
		b.add_theme_color_override("font_color", Color.WHITE)


func _build_world_select_screen() -> void:
	_world_select_panel = Control.new()
	_world_select_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_world_select_panel.visible = false
	_menu_backdrop.add_child(_world_select_panel)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 26)
	_world_select_panel.add_child(margin)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 20)
	margin.add_child(col)

	var hdr_wrap := CenterContainer.new()
	col.add_child(hdr_wrap)
	var hdr_card := PanelContainer.new()
	var hstyle := _make_card_style(COL_CREAM, COL_GOLD, 28, 5, 34, 10)
	hstyle.border_width_bottom = 7
	hdr_card.add_theme_stylebox_override("panel", hstyle)
	hdr_wrap.add_child(hdr_card)

	var htitle := Label.new()
	htitle.text = "★  WERELDEN  ★"
	htitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	htitle.add_theme_font_size_override("font_size", 36)
	htitle.add_theme_color_override("font_color", COL_SKY)
	htitle.add_theme_color_override("font_outline_color", Color(0.07, 0.25, 0.56))
	htitle.add_theme_constant_override("outline_size", 8)
	hdr_card.add_child(htitle)

	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 20)
	col.add_child(cards_row)

	var worlds := [
		{"id": 0, "music": "village", "title": "Zonnig Hapdorp", "color": COL_SKY, "img": "res://assets/ui/world_0.png"},
		{"id": 1, "music": "candy", "title": "Snoepjeskermis", "color": COL_BERRY, "img": "res://assets/ui/world_1.png"},
		{"id": 2, "music": "tropical", "title": "Tropisch Zonnestrand", "color": COL_MINT, "img": "res://assets/ui/world_2.png"},
	]

	_world_card_btns.clear()
	_world_star_lbls.clear()
	_world_score_lbls.clear()

	for w in worlds:
		var wid: int = w["id"]
		var wcol: Color = w["color"]
		var wmusic: String = w["music"]

		var card_btn := Button.new()
		card_btn.custom_minimum_size = Vector2(280, 325)
		card_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_btn.focus_mode = Control.FOCUS_ALL
		card_btn.text = ""

		var norm_sb := _make_card_style(COL_CREAM, wcol, 26, 4, 14, 14)
		norm_sb.border_width_bottom = 7
		var hov_sb := _make_card_style(Color(1.0, 1.0, 0.97, 0.99), COL_GOLD, 26, 6, 14, 14, wcol * Color(1, 1, 1, 0.48))
		hov_sb.border_width_bottom = 8
		card_btn.add_theme_stylebox_override("normal", norm_sb)
		card_btn.add_theme_stylebox_override("hover", hov_sb)
		card_btn.add_theme_stylebox_override("focus", hov_sb)
		card_btn.add_theme_stylebox_override("pressed", norm_sb)

		var cv := VBoxContainer.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 14
		cv.offset_right = -14
		cv.offset_top = 14
		cv.offset_bottom = -14
		cv.add_theme_constant_override("separation", 8)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_btn.add_child(cv)

		var img_frame := PanelContainer.new()
		img_frame.custom_minimum_size = Vector2(0, 185)
		img_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
		img_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fsb := _make_card_style(wcol.lightened(0.6), wcol, 18, 3, 3, 3, Color(0, 0, 0, 0))
		img_frame.add_theme_stylebox_override("panel", fsb)
		cv.add_child(img_frame)

		var tex_rect := TextureRect.new()
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists(w["img"]):
			tex_rect.texture = load(w["img"])
		img_frame.add_child(tex_rect)

		var t_lbl := Label.new()
		t_lbl.text = w["title"]
		t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t_lbl.add_theme_font_size_override("font_size", 24)
		t_lbl.add_theme_color_override("font_color", COL_INK)
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(t_lbl)

		var rec_row := HBoxContainer.new()
		rec_row.alignment = BoxContainer.ALIGNMENT_CENTER
		rec_row.add_theme_constant_override("separation", 14)
		rec_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(rec_row)

		var st_lbl := Label.new()
		st_lbl.text = "☆ ☆ ☆"
		st_lbl.add_theme_font_size_override("font_size", 22)
		st_lbl.add_theme_color_override("font_color", COL_GOLD)
		st_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rec_row.add_child(st_lbl)
		_world_star_lbls.append(st_lbl)

		var sc_lbl := Label.new()
		sc_lbl.text = ""
		sc_lbl.add_theme_font_size_override("font_size", 17)
		sc_lbl.add_theme_color_override("font_color", COL_INK_SOFT)
		sc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rec_row.add_child(sc_lbl)
		_world_score_lbls.append(sc_lbl)

		card_btn.focus_entered.connect(func():
			if audio:
				audio.play_ui_click(1.14)
			preview_world_music.emit(wmusic)
		)
		card_btn.mouse_entered.connect(func():
			preview_world_music.emit(wmusic)
		)
		card_btn.pressed.connect(func():
			if audio:
				audio.play_ui_click(0.95)
			var fe := settings.free_eat_mode if settings else true
			world_selected.emit(wid, fe)
		)

		cards_row.add_child(card_btn)
		_world_card_btns.append(card_btn)
		_anim_buttons.append(card_btn)

	# Bottom Row: Clean Mode Toggle (Alles opeten vs 2:00 Feest!) + Back button
	var bot_row := HBoxContainer.new()
	bot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_row.add_theme_constant_override("separation", 16)
	col.add_child(bot_row)

	_world_mode_btn = _make_candy_button("Alles opeten", COL_GOLD, COL_GOLD_LIGHT, 240.0, 18)
	_world_mode_btn.pressed.connect(_toggle_party_mode)
	bot_row.add_child(_world_mode_btn)

	_world_back_btn = _make_candy_button("Terug", COL_BERRY, COL_BERRY_LIGHT, 160.0, 18)
	_world_back_btn.pressed.connect(func(): _close_subscreen())
	bot_row.add_child(_world_back_btn)

	_refresh_world_records()


func _toggle_party_mode() -> void:
	if settings:
		settings.party_time_mode = not settings.party_time_mode
		settings.save_settings()
	_refresh_world_records()


func _refresh_world_records() -> void:
	if _world_mode_btn and settings:
		_world_mode_btn.text = "2:00 Feest!" if settings.party_time_mode else "Alles opeten"
	if not settings:
		return
	for i in range(mini(3, _world_star_lbls.size())):
		var st: int = settings.world_best_stars[i]
		var s := ""
		for k in range(3):
			s += "★ " if k < st else "☆ "
		_world_star_lbls[i].text = s.strip_edges()
		var bs: int = settings.world_best_scores[i]
		_world_score_lbls[i].text = ("★ %d" % bs) if bs > 0 else ""


func _make_slider_row(label_text: String, min_v: float, max_v: float, step_v: float) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(120, 0)
	lbl.add_theme_font_size_override("font_size", 17)
	lbl.add_theme_color_override("font_color", COL_INK)
	row.add_child(lbl)

	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.custom_minimum_size = Vector2(210, 28)
	sl.focus_mode = Control.FOCUS_ALL
	row.add_child(sl)

	var vl := Label.new()
	vl.custom_minimum_size = Vector2(54, 0)
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vl.add_theme_font_size_override("font_size", 16)
	vl.add_theme_color_override("font_color", Color(0.86, 0.45, 0.04))
	row.add_child(vl)
	return {"row": row, "slider": sl, "value": vl}


func _make_toggle(label_text: String) -> CheckButton:
	var cb := CheckButton.new()
	cb.text = label_text
	cb.focus_mode = Control.FOCUS_ALL
	cb.add_theme_font_size_override("font_size", 16)
	cb.add_theme_color_override("font_color", COL_INK)
	cb.add_theme_color_override("font_hover_color", COL_SKY)
	cb.add_theme_color_override("font_focus_color", COL_SKY)
	cb.toggled.connect(func(_v):
		if not _syncing_sliders and audio:
			audio.play_ui_click(1.08)
	)
	return cb


func _sync_settings_ui() -> void:
	if not settings:
		return
	_syncing_sliders = true
	_free_eat_chk.button_pressed = settings.free_eat_mode
	_music_slider.value = roundf(settings.music_volume * 100.0)
	_music_val_lbl.text = "%d%%" % int(_music_slider.value)
	_sfx_slider.value = roundf(settings.sfx_volume * 100.0)
	_sfx_val_lbl.text = "%d%%" % int(_sfx_slider.value)
	_sens_slider.value = roundf(settings.camera_sensitivity * 100.0)
	_sens_val_lbl.text = "%d%%" % int(_sens_slider.value)
	_invert_chk.button_pressed = settings.invert_y
	_rumble_chk.button_pressed = settings.rumble_enabled
	_fullscreen_chk.button_pressed = settings.fullscreen
	_quality_chk.button_pressed = settings.high_quality
	_syncing_sliders = false
	_refresh_world_records()
	_refresh_color_dots()


func _on_music_slider(v: float) -> void:
	_music_val_lbl.text = "%d%%" % int(v)
	if not _syncing_sliders and settings:
		settings.music_volume = v / 100.0
		settings.save_settings()


func _on_sfx_slider(v: float) -> void:
	_sfx_val_lbl.text = "%d%%" % int(v)
	if not _syncing_sliders and settings:
		settings.sfx_volume = v / 100.0
		settings.save_settings()
		if audio:
			audio.play_ui_click(1.05)


func _on_sens_slider(v: float) -> void:
	_sens_val_lbl.text = "%d%%" % int(v)
	if not _syncing_sliders and settings:
		settings.camera_sensitivity = v / 100.0
		settings.save_settings()


func _get_active_default_focus() -> Control:
	match _current_screen:
		"start":
			return _start_play_btn
		"world_select":
			return _world_card_btns[0] if _world_card_btns.size() > 0 else null
		"pause":
			return _pause_resume_btn
		"settings":
			return _settings_first_ctrl
		"victory":
			return _victory_replay_btn
	return null


func _input(event: InputEvent) -> void:
	if _current_screen == "playing":
		return
	var is_pad_input: bool = false
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		is_pad_input = true
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.45:
		is_pad_input = true
	if not is_pad_input:
		return

	if _current_screen == "world_select" and event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_X:
		if audio:
			audio.play_ui_click(1.08)
		_toggle_party_mode()
		get_viewport().set_input_as_handled()
		return

	var owner := get_viewport().gui_get_focus_owner()
	if owner == null or not owner.is_visible_in_tree():
		var fallback := _get_active_default_focus()
		if fallback:
			fallback.grab_focus()
			if event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_A and fallback is Button:
				(fallback as Button).pressed.emit()
				get_viewport().set_input_as_handled()
				return

	if _current_screen == "start" and event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START:
		if audio:
			audio.play_ui_click(0.96)
		show_world_select("start")
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if is_in_subscreen():
		var back_pressed: bool = false
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			back_pressed = true
		elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B:
			back_pressed = true
		if back_pressed:
			if audio:
				audio.play_ui_click(0.88)
			_close_subscreen()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _current_screen == "playing":
		return
	_menu_time += delta
	if _title_box and _start_panel.visible:
		_title_box.position.y = sin(_menu_time * 2.4) * 5.0

	for b in _anim_buttons:
		if not is_instance_valid(b) or not b.visible:
			continue
		b.pivot_offset = b.size * 0.5
		var target_s := 1.055 if (b.has_focus() or b.is_hovered()) else 1.0
		b.scale = b.scale.lerp(Vector2.ONE * target_s, minf(1.0, delta * 14.0))


func _hide_all_cards() -> void:
	_start_panel.visible = false
	_world_select_panel.visible = false
	_pause_card.visible = false
	_settings_card.visible = false
	_victory_card.visible = false


func show_start() -> void:
	_current_screen = "start"
	_hud_root.visible = false
	_menu_backdrop.visible = true
	_menu_backdrop.color = Color(0.06, 0.14, 0.28, 0.0)
	_hide_all_cards()
	_refresh_color_dots()
	_start_panel.visible = true
	_start_play_btn.call_deferred("grab_focus")


func show_world_select(return_to: String, initial_world_idx: int = 0) -> void:
	_subscreen_return = return_to
	_current_screen = "world_select"
	_hud_root.visible = false
	_menu_backdrop.visible = true
	_menu_backdrop.color = Color(0.06, 0.16, 0.34, 0.42)
	_hide_all_cards()
	_refresh_world_records()
	_world_select_panel.visible = true
	var idx := clampi(initial_world_idx, 0, _world_card_btns.size() - 1)
	if _world_card_btns.size() > 0:
		_world_card_btns[idx].call_deferred("grab_focus")


func _start_fps_sample() -> void:
	_play_start_ms = Time.get_ticks_msec()
	_play_start_frame = Engine.get_process_frames()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and _current_screen == "playing":
		_start_fps_sample()


func show_pause() -> void:
	# Returning from settings must keep the last result. Sample only during play.
	if _pause_fps and _current_screen == "playing":
		var seconds := (Time.get_ticks_msec() - _play_start_ms) * 0.001
		_pause_fps.visible = seconds >= 1.0
		if _pause_fps.visible:
			var fps := (Engine.get_process_frames() - _play_start_frame) / seconds
			_pause_fps.text = "Gemiddeld %.1f FPS in %.0f s" % [fps, seconds]
	_current_screen = "pause"
	_hud_root.visible = true
	_menu_backdrop.visible = true
	_menu_backdrop.color = Color(0.08, 0.18, 0.34, 0.36)
	_hide_all_cards()
	_pause_card.visible = true
	_pause_resume_btn.call_deferred("grab_focus")


func show_settings(return_to: String) -> void:
	_subscreen_return = return_to
	_current_screen = "settings"
	_menu_backdrop.visible = true
	_menu_backdrop.color = Color(0.08, 0.18, 0.34, 0.42)
	_hide_all_cards()
	_sync_settings_ui()
	_settings_card.visible = true
	_settings_first_ctrl.call_deferred("grab_focus")


func _close_subscreen() -> void:
	if _subscreen_return == "pause":
		show_pause()
	else:
		preview_world_music.emit("menu")
		show_start()


func show_victory(score: int, stars_earned: int, secret_found: int, _is_new_record: bool = false) -> void:
	_current_screen = "victory"
	_hud_root.visible = true
	_menu_backdrop.visible = true
	_menu_backdrop.color = Color(0.08, 0.18, 0.34, 0.48)
	_hide_all_cards()
	_victory_card.visible = true
	var s := ""
	for k in range(3):
		s += "★  " if k < stars_earned else "☆  "
	_victory_stars_lbl.text = s.strip_edges()
	_victory_summary.text = "★ %d   •   ☆ %d/3" % [score, secret_found]
	_victory_card.pivot_offset = _victory_card.size * 0.5
	_victory_card.scale = Vector2(0.84, 0.84)
	var tw := create_tween()
	tw.tween_property(_victory_card, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_victory_replay_btn.call_deferred("grab_focus")


func hide_overlays() -> void:
	_current_screen = "playing"
	_start_fps_sample()
	_hud_root.visible = true
	_menu_backdrop.visible = false
	_hide_all_cards()


func hide_everything_for_postcard() -> void:
	_hud_root.visible = false
	_menu_backdrop.visible = false
	_hide_all_cards()


func is_in_subscreen() -> bool:
	return _current_screen == "settings" or _current_screen == "world_select"


func set_world_hole_name(hname: String) -> void:
	_hole_display_name = hname


func set_touch_ui_active(_active: bool) -> void:
	pass


func set_input_prompts(_gamepad: bool) -> void:
	pass


func update_stats(_tier: int, _progress: Dictionary, score: int, _eaten: int, _holed: int, _total_items: int, _free_eat: bool = true) -> void:
	if _score_label:
		_score_label.text = "★ %d" % score


func update_hearts(hearts: int, max_hearts: int) -> void:
	if not _hearts_label:
		return
	var s := ""
	for i in range(max_hearts):
		s += "♥ " if i < hearts else "♡ "
	_hearts_label.text = s.strip_edges()


func update_secret_stars(found: int, total: int = 3) -> void:
	if not _stars_label:
		return
	var s := ""
	for i in range(total):
		s += "★ " if i < found else "☆ "
	_stars_label.text = s.strip_edges()


func update_remaining(remaining: int, _total: int) -> void:
	if not _remaining_label or remaining == _last_remaining:
		return
	_last_remaining = remaining
	if remaining <= 0:
		_remaining_label.text = "★ 0"
		_remaining_label.add_theme_color_override("font_color", Color(0.88, 0.50, 0.02))
	elif remaining <= 12:
		_remaining_label.text = "★ %d" % remaining
		_remaining_label.add_theme_color_override("font_color", Color(0.88, 0.45, 0.02))
	else:
		_remaining_label.text = "● %d" % remaining
		_remaining_label.add_theme_color_override("font_color", COL_INK)


func update_party_timer(visible_timer: bool, seconds_left: float) -> void:
	if not _timer_panel or not _timer_label:
		return
	_timer_panel.visible = visible_timer
	if visible_timer:
		var sec := maxi(0, int(ceil(seconds_left)))
		if sec == _last_party_second:
			return
		_last_party_second = sec
		_timer_label.text = "%d:%02d" % [sec / 60, sec % 60]
		_timer_label.add_theme_color_override("font_color", Color(0.95, 0.16, 0.24) if sec <= 15 else COL_BERRY)


func update_ability(ability_id: String, _ability_title: String) -> void:
	if not _ability_btn:
		return
	if ability_id == "":
		_ability_btn.visible = false
		return
	_ability_btn.visible = true
	var bg := Color(1.0, 0.42, 0.12, 0.94)
	var label_txt := "★ VUUR  ×"
	if ability_id == "ice":
		bg = Color(0.14, 0.72, 0.94, 0.94)
		label_txt = "★ IJS  ×"
	elif ability_id == "spark":
		bg = Color(0.56, 0.32, 0.92, 0.94)
		label_txt = "★ ZAP  ×"
	elif ability_id == "car":
		bg = Color(0.95, 0.28, 0.38, 0.94)
		label_txt = "★ AUTO  ×"
	elif ability_id == "cone":
		bg = Color(1.0, 0.54, 0.12, 0.94)
		label_txt = "★ PION  ×"
	var sb := _make_card_style(bg, Color.WHITE, 18, 3, 14, 6)
	_ability_btn.add_theme_stylebox_override("normal", sb)
	_ability_btn.add_theme_stylebox_override("hover", sb)
	_ability_btn.add_theme_stylebox_override("pressed", sb)
	_ability_btn.text = label_txt
	_ability_btn.pivot_offset = _ability_btn.size * 0.5
	_ability_btn.scale = Vector2(0.82, 0.82)
	var tw := create_tween()
	tw.tween_property(_ability_btn, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# Clean no-ops so ZERO popups / toast text banners EVER clutter the screen!
func update_hole_distance(_dist_m: int) -> void:
	pass


func register_combo() -> void:
	pass


func show_toast(_msg: String, _duration: float = 2.4, _border_col: Color = COL_GOLD) -> void:
	pass


func set_music_state(_is_on: bool) -> void:
	pass
