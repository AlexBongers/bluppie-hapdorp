extends CanvasLayer
class_name TouchControls

# Kid-friendly Multi-Touch Kirby Controls for Samsung Galaxy Tablets & Android!
# - Left half of screen: smooth floating Virtual Thumbstick (touch anywhere left to steer 360 deg!)
# - Bottom-right: 4 big colorful Kirby candy buttons (A Springen, B Opzuigen, X Ster/Kracht, Y Rol-Boost)
# - Upper/middle right area: smooth touch-drag to rotate camera around Bluppie
# - Top-left: compact Pause button ('||') so kids can easily pause or switch worlds
# Automatically shows on touchscreen devices (or when touch input is used), and hides cleanly
# when a Bluetooth Xbox/PlayStation controller is active!

signal pause_pressed()

var move_vector: Vector2 = Vector2.ZERO
var jump_pressed: bool = false
var inhale_pressed: bool = false
var ability_pressed: bool = false
var dash_pressed: bool = false
var camera_drag_delta: Vector2 = Vector2.ZERO

var _root: Control
var _stick_base: Panel
var _stick_knob: Panel
var _stick_touch_id: int = -1
var _stick_origin: Vector2 = Vector2.ZERO
var _stick_radius: float = 68.0
var _stick_home: Vector2 = Vector2(148.0, -148.0)

var _cam_touch_id: int = -1
var _cam_last_pos: Vector2 = Vector2.ZERO

var _btn_rects: Dictionary = {}   # name -> Control
var _btn_touches: Dictionary = {} # touch_id -> button_name
var _btn_panels: Dictionary = {}
var _btn_base_colors: Dictionary = {}
var _pause_btn: Button
var _x_sub_lbl: Label

var _enabled_for_gameplay: bool = false
var _force_visible_preview: bool = false


func _ready() -> void:
	layer = 12
	_build_ui()
	set_gameplay_visible(false)


func _make_circle_style(bg: Color, border: Color, border_w: int = 4, radius: int = 48) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.06, 0.14, 0.30, 0.28)
	sb.shadow_size = 0 if GameSettings.is_mobile_device() else 10
	sb.shadow_offset = Vector2(0, 4)
	return sb


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# --- TOP LEFT: Minimal Clean Pause Circle ('II') — zero extra text! ---
	_pause_btn = Button.new()
	_pause_btn.text = "II"
	_pause_btn.position = Vector2(20, 20)
	_pause_btn.custom_minimum_size = Vector2(56, 56)
	_pause_btn.focus_mode = Control.FOCUS_NONE
	_pause_btn.add_theme_font_size_override("font_size", 20)
	_pause_btn.add_theme_color_override("font_color", Color(0.11, 0.21, 0.38))
	var psb := _make_circle_style(Color(1.0, 0.98, 0.94, 0.88), Color(0.16, 0.68, 0.98), 3, 28)
	_pause_btn.add_theme_stylebox_override("normal", psb)
	_pause_btn.add_theme_stylebox_override("hover", psb)
	_pause_btn.add_theme_stylebox_override("pressed", psb)
	_pause_btn.pressed.connect(func(): pause_pressed.emit())
	_root.add_child(_pause_btn)

	# --- BOTTOM LEFT: Smooth Virtual Thumbstick ---
	_stick_base = Panel.new()
	_stick_base.size = Vector2(152, 152)
	_stick_base.anchor_left = 0.0
	_stick_base.anchor_top = 1.0
	_stick_base.anchor_right = 0.0
	_stick_base.anchor_bottom = 1.0
	_stick_base.offset_left = 54
	_stick_base.offset_top = -210
	_stick_base.offset_right = 206
	_stick_base.offset_bottom = -58
	_stick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick_base.add_theme_stylebox_override(
		"panel",
		_make_circle_style(Color(1.0, 1.0, 1.0, 0.26), Color(1.0, 1.0, 1.0, 0.72), 4, 76)
	)
	_root.add_child(_stick_base)

	_stick_knob = Panel.new()
	_stick_knob.size = Vector2(72, 72)
	_stick_knob.position = Vector2(40, 40)
	_stick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick_knob.add_theme_stylebox_override(
		"panel",
		_make_circle_style(Color(0.24, 0.78, 1.0, 0.88), Color.WHITE, 4, 36)
	)
	_stick_base.add_child(_stick_knob)

	# --- BOTTOM RIGHT: 4 Big Colorful Candy Kirby Buttons (Diamond Xbox Layout!) ---
	var pad_anchor := Control.new()
	pad_anchor.anchor_left = 1.0
	pad_anchor.anchor_top = 1.0
	pad_anchor.anchor_right = 1.0
	pad_anchor.anchor_bottom = 1.0
	pad_anchor.offset_left = -310
	pad_anchor.offset_top = -275
	pad_anchor.offset_right = -18
	pad_anchor.offset_bottom = -18
	pad_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(pad_anchor)

	# Classic Xbox diamond spacing tailored for kids' thumbs on a Samsung tablet!
	_make_action_pad(pad_anchor, "inhale", "B", "Zuig!", Vector2(184, 86), 92, Color(0.96, 0.34, 0.52, 0.88))
	_make_action_pad(pad_anchor, "jump", "A", "Spring", Vector2(96, 158), 92, Color(0.18, 0.78, 0.54, 0.88))
	_make_action_pad(pad_anchor, "ability", "X", "Ster", Vector2(14, 86), 86, Color(0.16, 0.68, 0.98, 0.88))
	_make_action_pad(pad_anchor, "dash", "Y", "Rol!", Vector2(102, 12), 82, Color(1.0, 0.72, 0.14, 0.88))


func _make_action_pad(parent: Control, key: String, letter: String, sub: String, pos: Vector2, sz: float, bg: Color) -> void:
	var p := PanelContainer.new()
	p.position = pos
	p.custom_minimum_size = Vector2(sz, sz)
	p.size = Vector2(sz, sz)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _make_circle_style(bg, Color.WHITE, 4, int(sz * 0.5)))
	parent.add_child(p)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", -4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(vb)

	var l1 := Label.new()
	l1.text = letter
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l1.add_theme_font_size_override("font_size", 28)
	l1.add_theme_color_override("font_color", Color.WHITE)
	l1.add_theme_color_override("font_outline_color", bg.darkened(0.45))
	l1.add_theme_constant_override("outline_size", 4)
	l1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(l1)

	var l2 := Label.new()
	l2.text = sub
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l2.add_theme_font_size_override("font_size", 13)
	l2.add_theme_color_override("font_color", Color(1.0, 0.99, 0.92))
	l2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(l2)

	if key == "ability":
		_x_sub_lbl = l2

	_btn_rects[key] = p
	_btn_panels[key] = p
	_btn_base_colors[key] = bg


func set_ability_label(ability_id: String) -> void:
	if not _x_sub_lbl:
		return
	match ability_id:
		"fire":
			_x_sub_lbl.text = "Vuur!"
		"ice":
			_x_sub_lbl.text = "IJs!"
		"spark":
			_x_sub_lbl.text = "Zap!"
		"car":
			_x_sub_lbl.text = "Turbo!"
		"cone":
			_x_sub_lbl.text = "Stamp!"
		_:
			_x_sub_lbl.text = "Ster"


func is_touch_platform() -> bool:
	return _force_visible_preview or OS.has_feature("android") or OS.has_feature("ios") or DisplayServer.is_touchscreen_available()


func set_force_preview(enabled: bool) -> void:
	_force_visible_preview = enabled
	_refresh_visibility()


func set_gameplay_visible(active: bool) -> void:
	_enabled_for_gameplay = active
	if not active:
		reset_inputs()
	_refresh_visibility()


func _refresh_visibility() -> void:
	if not _root:
		return
	var has_pad := Input.get_connected_joypads().size() > 0
	var show_touch := _enabled_for_gameplay and (_force_visible_preview or (is_touch_platform() and not has_pad))
	_root.visible = show_touch


func reset_inputs() -> void:
	move_vector = Vector2.ZERO
	jump_pressed = false
	inhale_pressed = false
	ability_pressed = false
	dash_pressed = false
	camera_drag_delta = Vector2.ZERO
	_stick_touch_id = -1
	_cam_touch_id = -1
	_btn_touches.clear()
	if _stick_knob:
		_stick_knob.position = Vector2(40, 40)
	for k in _btn_panels.keys():
		(_btn_panels[k] as Control).scale = Vector2.ONE


func consume_camera_drag() -> Vector2:
	var d := camera_drag_delta
	camera_drag_delta = Vector2.ZERO
	return d


func _input(event: InputEvent) -> void:
	if not _enabled_for_gameplay:
		return

	# Auto-reveal touch controls if user touches screen even on hybrid tablet/convertible!
	if event is InputEventScreenTouch and not _root.visible:
		_root.visible = true

	if not _root.visible:
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_handle_touch_down(st.index, st.position)
		else:
			_handle_touch_up(st.index)
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_handle_touch_drag(sd.index, sd.position)


func _handle_touch_down(idx: int, pos: Vector2) -> void:
	# Skip if pressing top-left pause button (Button handles itself!)
	if _pause_btn and _pause_btn.get_global_rect().grow(8.0).has_point(pos):
		return

	# 1. Check the 4 candy action buttons (with generous kid-friendly touch padding!)
	for key in _btn_rects.keys():
		var ctrl: Control = _btn_rects[key]
		if ctrl.get_global_rect().grow(14.0).has_point(pos):
			_btn_touches[idx] = key
			_update_button_states()
			return

	var vp_size := get_viewport().get_visible_rect().size
	# 2. Left 46% of screen -> floating virtual thumbstick!
	if pos.x < vp_size.x * 0.46 and _stick_touch_id == -1:
		_stick_touch_id = idx
		var center_clamp := Vector2(
			clampf(pos.x, 96.0, vp_size.x * 0.40),
			clampf(pos.y, vp_size.y * 0.35, vp_size.y - 96.0)
		)
		_stick_origin = center_clamp
		_stick_base.global_position = center_clamp - _stick_base.size * 0.5
		_update_stick(pos)
		return

	# 3. Elsewhere on right/top -> smooth camera swipe!
	if _cam_touch_id == -1:
		_cam_touch_id = idx
		_cam_last_pos = pos


func _handle_touch_drag(idx: int, pos: Vector2) -> void:
	if idx == _stick_touch_id:
		_update_stick(pos)
	elif idx == _cam_touch_id:
		camera_drag_delta += (pos - _cam_last_pos)
		_cam_last_pos = pos


func _handle_touch_up(idx: int) -> void:
	if idx == _stick_touch_id:
		_stick_touch_id = -1
		move_vector = Vector2.ZERO
		if _stick_knob:
			_stick_knob.position = Vector2(40, 40)
	elif idx == _cam_touch_id:
		_cam_touch_id = -1
	elif _btn_touches.has(idx):
		_btn_touches.erase(idx)
		_update_button_states()


func _update_stick(pos: Vector2) -> void:
	var diff := pos - _stick_origin
	var len_d := diff.length()
	var clamped := diff.normalized() * minf(len_d, _stick_radius) if len_d > 0.001 else Vector2.ZERO
	if _stick_knob:
		_stick_knob.position = (_stick_base.size * 0.5) - (_stick_knob.size * 0.5) + clamped
	var norm := clamped / _stick_radius
	if norm.length() < 0.14:
		move_vector = Vector2.ZERO
	else:
		move_vector = norm


func _update_button_states() -> void:
	jump_pressed = false
	inhale_pressed = false
	ability_pressed = false
	dash_pressed = false
	for k in _btn_touches.values():
		match String(k):
			"jump":
				jump_pressed = true
			"inhale":
				inhale_pressed = true
			"ability":
				ability_pressed = true
			"dash":
				dash_pressed = true
	for key_v in _btn_panels.keys():
		var key: String = str(key_v)
		var p: Control = _btn_panels[key_v] as Control
		p.pivot_offset = p.size * 0.5
		var active: bool = (key == "jump" and jump_pressed) or (key == "inhale" and inhale_pressed) or (key == "ability" and ability_pressed) or (key == "dash" and dash_pressed)
		p.scale = Vector2(0.90, 0.90) if active else Vector2.ONE
