extends Node3D
class_name VillageWorld

# Persisted across scene reloads when switching worlds!
static var current_world_id: int = 0   # 0 = Zonnig Hapdorp, 1 = Snoepjeskermis, 2 = Tropisch Zonnestrand
static var skip_start_menu: bool = false

const HOLE_POS := Vector2(18.0, 12.0)
const HOLE_RADIUS := 6.2
const HOLE_FUNNEL_OUTER := 9.6

var settings: GameSettings
var audio: AudioManager
var player: BluppiePlayer
var hud: GameHUD
var touch_controls: TouchControls

var _env: Environment
var _sun: DirectionalLight3D
var _sun_orb: Node3D
var _menu_cam: Camera3D
var _menu_cam_angle: float = 0.25

var _models: Dictionary = {}
var _clouds: Array[Dictionary] = []
var _balloons: Array[Dictionary] = []
var _butterflies: Array[Dictionary] = []
var _sky_birds: Array[Dictionary] = []
var _spring_pads: Array[Dictionary] = []
var _secret_stars: Array[Dictionary] = []
var _star_coins: Array[Dictionary] = []
var _coin_mesh: Mesh = null
var _coin_streak: int = 0
var _coin_streak_timer: float = 0.0
var _is_mobile: bool = false
var secret_stars_found: int = 0
var _party_time_left: float = 120.0
var _hole_burst: GPUParticles3D
var _abyss_mat: ShaderMaterial
var _hole_light: OmniLight3D

var score: int = 0
var eaten_count: int = 0
var enemies_cleared: int = 0
var holed_count: int = 0
var total_targets: int = 0
var _beacons_enabled: bool = false
var _victory_check_timer: float = 0.0
var _victory_triggered: bool = false
var _started: bool = false
var _paused: bool = false

var _capture_dir: String = ""
var _capture_mode: String = ""
var _capture_frame: int = 0
var _bench_start_usec: int = 0
var _bench_proc_sum: float = 0.0
var _bench_phys_sum: float = 0.0
var _bench_samples: int = 0


func _ready() -> void:
	_setup_controller_ui_bindings()

	var args := OS.get_cmdline_user_args()
	_is_mobile = GameSettings.is_mobile_device()
	for i in range(args.size()):
		if args[i] == "--capture-dir" and i + 1 < args.size():
			_capture_dir = args[i + 1]
		elif args[i] == "--capture-mode" and i + 1 < args.size():
			_capture_mode = args[i + 1]
		elif args[i] == "--world" and i + 1 < args.size():
			current_world_id = clampi(int(args[i + 1]), 0, 2)

	if _is_mobile:
		Engine.max_fps = 60
		get_viewport().scaling_3d_scale = 0.65

	# ONE single shared Lambert zero-specular vertex-color material for ALL 90+ baked GLB props & enemies!
	var prop_mat := ShaderMaterial.new()
	prop_mat.shader = load("res://shaders/world_prop.gdshader")
	EdibleItem.shared_prop_mat = prop_mat

	settings = GameSettings.new()
	settings.name = "GameSettings"
	add_child(settings)

	_setup_sky_and_lighting()
	_preload_models()
	_build_terrain_and_hole()
	_build_radiant_sky_scenery()
	_build_living_ambient_wildlife()

	audio = AudioManager.new()
	audio.name = "AudioManager"
	add_child(audio)

	player = BluppiePlayer.new()
	player.name = "BluppiePlayer"
	player.audio = audio
	player.settings = settings
	player.world_id = current_world_id
	player.terrain_height_fn = Callable(self, "terrain_height")
	var spawn_x := 0.0
	var spawn_z := 9.4
	player.position = Vector3(spawn_x, terrain_height(spawn_x, spawn_z) + 0.14, spawn_z)
	add_child(player)

	_menu_cam = Camera3D.new()
	_menu_cam.name = "StartMenuCamera"
	_menu_cam.fov = 52.0
	_menu_cam.near = 0.1
	_menu_cam.far = 360.0
	_menu_cam.current = true
	add_child(_menu_cam)
	_update_menu_camera(0.0)

	hud = GameHUD.new()
	hud.name = "GameHUD"
	hud.settings = settings
	hud.audio = audio
	add_child(hud)
	hud.set_world_hole_name(_get_hole_name())

	touch_controls = TouchControls.new()
	touch_controls.name = "TouchControls"
	add_child(touch_controls)
	player.touch_controls = touch_controls
	get_tree().set_auto_accept_quit(false)

	_populate_active_world()
	_connect_signals()
	_apply_settings()

	hud.update_hearts(player.hearts, player.max_hearts)
	hud.update_ability("", "")
	_refresh_progress_hud()

	if _capture_mode == "postcard":
		hud.hide_everything_for_postcard()
	elif skip_start_menu:
		skip_start_menu = false
		_start_game(true)
	else:
		hud.show_start()


func _setup_controller_ui_bindings() -> void:
	var add_joy_btn := func(action_name: String, btn: JoyButton) -> void:
		if not InputMap.has_action(action_name):
			return
		for ev in InputMap.action_get_events(action_name):
			if ev is InputEventJoypadButton and ev.button_index == btn:
				return
		var je := InputEventJoypadButton.new()
		je.button_index = btn
		je.device = -1
		InputMap.action_add_event(action_name, je)

	add_joy_btn.call("ui_accept", JOY_BUTTON_A)
	add_joy_btn.call("ui_select", JOY_BUTTON_A)
	add_joy_btn.call("ui_cancel", JOY_BUTTON_B)


func _get_world_slug() -> String:
	match current_world_id:
		1:
			return "candy"
		2:
			return "tropical"
		_:
			return "village"


func _get_hole_name() -> String:
	match current_world_id:
		1:
			return "De Chocolade-Kolk"
		2:
			return "De Grote Draaikolk"
		_:
			return "Het Grote Gat"


func _get_world_display_name() -> String:
	match current_world_id:
		1:
			return "Snoepjeskermis"
		2:
			return "Tropisch Zonnestrand"
		_:
			return "Zonnig Hapdorp"


func terrain_height(gx: float, gz: float) -> float:
	# Exact 1:1 mathematical mirror of blender/build_terrains_v2.py (x = gx, y = -gz)!
	var x := gx
	var y := -gz
	var r_center := Vector2(x, y).length()
	var r_hole := Vector2(x - 18.0, y - (-12.0)).length()
	var h := 0.0

	if current_world_id == 0:
		if r_center > 54.0:
			var st := smoothstep(54.0, 84.0, r_center)
			var ang := atan2(y, x)
			var wave := 1.0 + 0.26 * sin(ang * 5.0 + 0.7) + 0.16 * cos(ang * 3.0)
			h += st * 11.5 * wave
		if r_center > 18.0 and r_hole > 12.0:
			var m := smoothstep(18.0, 28.0, r_center) * smoothstep(12.0, 17.0, r_hole)
			h += m * (0.28 * sin(x * 0.11) * cos(y * 0.11))
		var r_hill := Vector2(x - 24.0, y - 23.0).length()
		if r_hill < 22.0:
			h += (1.0 - smoothstep(9.5, 22.0, r_hill)) * 3.2
		if y > -42.0 and y < 42.0:
			var xc := -24.0 + 4.2 * sin(y * 0.085)
			var dist_canal := absf(x - xc)
			var end_fade := smoothstep(-42.0, -34.0, y) * (1.0 - smoothstep(34.0, 42.0, y))
			if dist_canal < 6.4:
				h -= 1.25 * (1.0 - smoothstep(2.2, 6.4, dist_canal)) * end_fade
		var r_pond := Vector2((x - (-24.0)) * 0.78, (y - 10.0) * 0.92).length()
		if r_pond < 8.5:
			h = minf(h, -1.25 * (1.0 - smoothstep(2.5, 8.5, r_pond)))
	elif current_world_id == 1:
		if r_center > 52.0:
			var st := smoothstep(52.0, 82.0, r_center)
			var ang := atan2(y, x)
			var wave := 1.0 + 0.30 * sin(ang * 6.0 + 0.4) + 0.14 * cos(ang * 3.0)
			h += st * 10.5 * wave
		if r_center < 14.5:
			h += (1.0 - smoothstep(10.2, 14.5, r_center)) * 0.55
		var r_plat := Vector2(x * 0.85, (y - 23.0) * 1.05).length()
		if r_plat < 21.5:
			h = maxf(h, (1.0 - smoothstep(11.0, 21.5, r_plat)) * 2.85)
		var r_knoll := Vector2(x - 32.0, y - 14.0).length()
		if r_knoll < 14.0:
			h = maxf(h, (1.0 - smoothstep(5.5, 14.0, r_knoll)) * 1.9)
		if r_center > 20.0 and r_hole > 12.0:
			var m := smoothstep(20.0, 30.0, r_center) * smoothstep(12.0, 17.0, r_hole)
			h += m * (0.24 * sin(x * 0.12 + 0.6) * cos(y * 0.12))
		var r_milk := Vector2((x - (-25.0)) * 0.72, (y - (-4.0)) * 0.88).length()
		if r_milk < 10.5:
			h -= 1.30 * (1.0 - smoothstep(3.5, 10.5, r_milk))
	else:
		var ang := atan2(y, x)
		var shore_r := 46.5 + 4.0 * sin(ang * 3.0 + 0.6) + 2.6 * cos(ang * 2.0 - 0.5)
		var island_mask := 1.0 - smoothstep(shore_r - 9.5, shore_r + 7.5, r_center)
		h = -1.75 + 2.0 * island_mask
		if island_mask > 0.2 and r_hole > 11.0:
			h += island_mask * (0.26 * sin(x * 0.10) * cos(y * 0.10 + 0.5))
		var r_cliff := Vector2(x * 0.90, (y - 25.0) * 1.05).length()
		if r_cliff < 19.5:
			h += (1.0 - smoothstep(7.8, 19.5, r_cliff)) * 3.65
		var r_dune := Vector2(x - 31.0, y - 12.0).length()
		if r_dune < 14.5:
			h += (1.0 - smoothstep(5.0, 14.5, r_dune)) * 1.85
		var r_cove := Vector2((x - (-26.0)) * 0.72, (y - 6.0) * 0.85).length()
		if r_cove < 11.8:
			h -= 1.45 * (1.0 - smoothstep(4.2, 11.8, r_cove))

	if r_hole < HOLE_FUNNEL_OUTER:
		var ft := clampf((HOLE_FUNNEL_OUTER - r_hole) / (HOLE_FUNNEL_OUTER - HOLE_RADIUS), 0.0, 1.0)
		h = h * (1.0 - ft) - 0.95 * (ft * ft)
	return h


func _setup_sky_and_lighting() -> void:
	var world_env := WorldEnvironment.new()
	_env = Environment.new()

	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	if current_world_id == 1:
		sky_mat.sky_top_color = Color(0.46, 0.62, 0.98)
		sky_mat.sky_horizon_color = Color(1.0, 0.82, 0.92)
		sky_mat.ground_bottom_color = Color(0.85, 0.52, 0.70)
		sky_mat.ground_horizon_color = Color(1.0, 0.84, 0.90)
	elif current_world_id == 2:
		sky_mat.sky_top_color = Color(0.04, 0.50, 0.96)
		sky_mat.sky_horizon_color = Color(0.66, 0.95, 1.0)
		sky_mat.ground_bottom_color = Color(0.04, 0.46, 0.78)
		sky_mat.ground_horizon_color = Color(0.45, 0.90, 0.98)
	else:
		sky_mat.sky_top_color = Color(0.12, 0.56, 0.98)
		sky_mat.sky_horizon_color = Color(0.80, 0.94, 1.0)
		sky_mat.ground_bottom_color = Color(0.22, 0.54, 0.20)
		sky_mat.ground_horizon_color = Color(0.72, 0.90, 0.80)

	sky_mat.sun_angle_max = 32.0
	sky_mat.sun_curve = 0.09
	sky.sky_material = sky_mat
	if _is_mobile:
		sky.radiance_size = Sky.RADIANCE_SIZE_32

	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	if _is_mobile:
		# Flat sky-tinted ambient + zero reflection cubemap fetches + Linear tonemap -> massive Adreno 619 bandwidth savings!
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env.ambient_light_color = Color(0.95, 0.86, 0.94) if current_world_id == 1 else (Color(0.84, 0.95, 1.0) if current_world_id == 2 else Color(0.88, 0.94, 1.0))
		_env.ambient_light_energy = 0.62
		_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		_env.tonemap_exposure = 1.02
		_env.fog_enabled = false
	else:
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		_env.ambient_light_sky_contribution = 0.62
		_env.ambient_light_energy = 0.64
		_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		_env.tonemap_exposure = 0.98
		_env.fog_enabled = true
		_env.fog_light_color = sky_mat.sky_horizon_color
		_env.fog_density = 0.0012
		_env.fog_sky_affect = 0.18
	_env.ssao_enabled = not _is_mobile
	_env.ssao_radius = 1.4
	_env.ssao_intensity = 1.45
	_env.glow_enabled = not _is_mobile
	_env.glow_intensity = 0.42
	_env.glow_bloom = 0.13
	_env.glow_hdr_threshold = 1.15
	_env.adjustment_enabled = not _is_mobile
	_env.adjustment_brightness = 1.01
	_env.adjustment_contrast = 1.06
	_env.adjustment_saturation = 1.16

	world_env.environment = _env
	add_child(world_env)

	_sun = DirectionalLight3D.new()
	_sun.name = "VillageSun"
	_sun.light_color = Color(1.0, 0.94, 0.82) if current_world_id != 1 else Color(1.0, 0.93, 0.96)
	_sun.light_energy = 1.12 if current_world_id == 0 else 1.08
	_sun.shadow_enabled = not _is_mobile or settings.high_quality
	if _is_mobile:
		# Extra glans uses a single shadow pass on mobile.
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		_sun.directional_shadow_max_distance = 36.0
		_sun.shadow_blur = 0.25
		_sun.shadow_bias = 0.12
		_sun.shadow_normal_bias = 2.0
		_sun.shadow_reverse_cull_face = false
	else:
		_sun.shadow_blur = 1.5
		_sun.directional_shadow_max_distance = 165.0
	_sun.rotation_degrees = Vector3(-44.0, 32.0, 0.0)
	add_child(_sun)

	if not _is_mobile:
		var fill := DirectionalLight3D.new()
		fill.name = "SkyBounceFill"
		fill.light_color = Color(0.70, 0.86, 1.0)
		fill.light_energy = 0.28
		fill.shadow_enabled = false
		fill.rotation_degrees = Vector3(-28.0, -148.0, 0.0)
		add_child(fill)


func _preload_models() -> void:
	var keys := [
		"apple", "pumpkin", "mushroom", "flower_patch", "crate", "barrel",
		"cone", "mailbox", "hay_bale", "chicken", "fence", "bench",
		"lamppost", "bush", "sheep", "well", "handcart", "signpost",
		"tree_apple", "tree_pine", "market_stall", "village_car", "tractor",
		"shed", "fountain", "cottage_red", "cottage_blue", "bakery",
		"windmill", "windmill_blades", "clock_tower", "cloud",
		"bunting_arch", "picnic_table", "duck", "pond_pier",
		"rock_mossy", "flower_cart", "butterfly",
		"sun_orb", "hot_air_balloon", "tree_blossom", "ice_cream_shop",
		"house_dutch", "barn", "gazebo", "wood_bridge", "cafe_table",
		"balloon_cart", "scarecrow", "pinwheel", "star_projectile",
		"giant_lollipop", "cupcake_house", "gingerbread_house", "donut_arch",
		"ferris_wheel", "ferris_wheel_ring", "carousel", "carousel_top",
		"candy_cane", "gummy_bear", "cake_slice", "donut_prop",
		"cotton_candy_tree", "ice_cream_cone_prop",
		"palm_tree", "tiki_hut", "lighthouse", "pirate_boat",
		"sandcastle", "beach_umbrella", "surfboard", "treasure_chest",
		"pineapple", "coconut", "beach_ball", "crab", "tiki_totem",
		# New Kirby Enemies & Boss!
		"enemy_wobbel", "enemy_vlammetje", "enemy_ijspopje", "enemy_vonkje", "boss_king"
	]
	for k in keys:
		var path := "res://assets/models/%s.glb" % k
		if ResourceLoader.exists(path):
			_models[k] = load(path)


func _build_terrain_and_hole() -> void:
	var slug := _get_world_slug()
	var terrain_path := "res://assets/models/terrain_%s.glb" % slug
	var water_path := "res://assets/models/water_%s.glb" % slug
	var terrain_scene: PackedScene = load(terrain_path)
	if terrain_scene:
		var terrain := terrain_scene.instantiate()
		terrain.name = "WorldTerrainRoot"
		add_child(terrain)

		var t_mat := ShaderMaterial.new()
		t_mat.shader = load("res://shaders/terrain.gdshader")
		t_mat.set_shader_parameter("world_theme", current_world_id)
		_apply_terrain_shader_and_collider(terrain, t_mat)

	var decor_scene: PackedScene = load(water_path)
	if decor_scene:
		var decor := decor_scene.instantiate()
		decor.name = "WorldWaterAbyss"
		add_child(decor)

		_abyss_mat = ShaderMaterial.new()
		_abyss_mat.shader = load("res://shaders/abyss_vortex.gdshader")
		_abyss_mat.set_shader_parameter("activity", 1.0)
		_abyss_mat.set_shader_parameter("world_theme", current_world_id)

		var water_mat := ShaderMaterial.new()
		water_mat.shader = load("res://shaders/pond_water_mobile.gdshader" if _is_mobile else "res://shaders/pond_water.gdshader")
		water_mat.set_shader_parameter("world_theme", current_world_id)
		_apply_decor_shaders(decor, _abyss_mat, water_mat)

	var hole_col := Color(0.55, 0.30, 1.0) if current_world_id == 0 else (Color(1.0, 0.56, 0.16) if current_world_id == 1 else Color(0.14, 0.90, 1.0))
	if not _is_mobile:
		_hole_light = OmniLight3D.new()
		_hole_light.light_color = hole_col
		_hole_light.light_energy = 7.5
		_hole_light.omni_range = 24.0
		_hole_light.position = Vector3(HOLE_POS.x, -4.5, HOLE_POS.y)
		add_child(_hole_light)

	_hole_burst = GPUParticles3D.new()
	_hole_burst.amount = 14 if _is_mobile else 36
	_hole_burst.lifetime = 1.15
	_hole_burst.one_shot = true
	_hole_burst.explosiveness = 0.88
	_hole_burst.emitting = false
	_hole_burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hole_burst.position = Vector3(HOLE_POS.x, -1.2, HOLE_POS.y)
	var bmat := ParticleProcessMaterial.new()
	bmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	bmat.emission_ring_radius = 4.6
	bmat.emission_ring_inner_radius = 1.0
	bmat.emission_ring_height = 0.8
	bmat.direction = Vector3.UP
	bmat.spread = 38.0
	bmat.initial_velocity_min = 6.5
	bmat.initial_velocity_max = 13.0
	bmat.gravity = Vector3(0.0, -7.5, 0.0)
	bmat.scale_min = 0.22
	bmat.scale_max = 0.50
	_hole_burst.process_material = bmat
	var sp := SphereMesh.new()
	sp.radius = 0.5
	sp.height = 1.0
	sp.radial_segments = 6
	sp.rings = 3
	var sm := StandardMaterial3D.new()
	sm.albedo_color = hole_col
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sp.material = sm
	_hole_burst.draw_pass_1 = sp
	add_child(_hole_burst)


func _apply_terrain_shader_and_collider(node: Node, mat: ShaderMaterial) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.material_override = mat
		# Terrain receives shadows — NEVER needs to cast shadows onto itself!
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.create_trimesh_collision()
	for c in node.get_children():
		_apply_terrain_shader_and_collider(c, mat)


func _apply_decor_shaders(node: Node, abyss_mat: ShaderMaterial, water_mat: ShaderMaterial) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if "Abyss" in mi.name:
			mi.material_override = abyss_mat
		elif "Water" in mi.name:
			mi.material_override = water_mat
	for c in node.get_children():
		_apply_decor_shaders(c, abyss_mat, water_mat)


func _disable_shadows(node: Node, use_shared_mat: bool = false) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if use_shared_mat and EdibleItem.shared_prop_mat != null:
			mi.material_override = EdibleItem.shared_prop_mat
	for c in node.get_children():
		_disable_shadows(c, use_shared_mat)


func _build_radiant_sky_scenery() -> void:
	if _models.has("sun_orb"):
		_sun_orb = _models["sun_orb"].instantiate()
		_sun_orb.position = Vector3(62.0, 56.0, -76.0)
		_sun_orb.scale = Vector3.ONE * 2.5
		_disable_shadows(_sun_orb, true)
		add_child(_sun_orb)

	if _models.has("cloud"):
		var cloud_sc: PackedScene = _models["cloud"]
		var cloud_n := 8 if _is_mobile else 20
		for i in range(cloud_n):
			var c := cloud_sc.instantiate()
			var cx := randf_range(-78.0, 78.0)
			var cy := randf_range(26.0, 44.0)
			var cz := randf_range(-76.0, 68.0)
			var sc := randf_range(1.6, 3.3)
			c.position = Vector3(cx, cy, cz)
			c.scale = Vector3(sc * 1.15, sc * 0.85, sc)
			c.rotation.y = randf() * TAU
			_disable_shadows(c, true)
			add_child(c)
			_clouds.append({"node": c, "speed": randf_range(0.45, 1.35), "base_y": cy, "phase": randf() * TAU})

	if _models.has("hot_air_balloon"):
		var bal_sc: PackedScene = _models["hot_air_balloon"]
		var bal_list := [[-32.0, -30.0, 24.0, 22.0, 0.08], [36.0, -24.0, 28.0, 18.0, -0.07]] if _is_mobile else [[-32.0, -30.0, 24.0, 22.0, 0.08], [36.0, -24.0, 28.0, 18.0, -0.07], [8.0, 32.0, 26.0, 20.0, 0.09]]
		for bdata in bal_list:
			var b := bal_sc.instantiate()
			b.scale = Vector3.ONE * 1.35
			b.position = Vector3(float(bdata[0]), float(bdata[2]), float(bdata[1]))
			_disable_shadows(b, true)
			add_child(b)
			_balloons.append({
				"node": b, "cx": float(bdata[0]), "cz": float(bdata[1]),
				"base_y": float(bdata[2]), "r": float(bdata[3]),
				"speed": float(bdata[4]), "phase": randf() * TAU
			})


func _build_living_ambient_wildlife() -> void:
	if _models.has("butterfly"):
		var bf_scene: PackedScene = _models["butterfly"]
		var bf_n := 6 if _is_mobile else 16
		for i in range(bf_n):
			var bf := bf_scene.instantiate()
			var ang := randf() * TAU
			var rad := randf_range(4.0, 32.0)
			var cx := cos(ang) * rad
			var cz := sin(ang) * rad
			var base_y := terrain_height(cx, cz) + randf_range(1.4, 3.0)
			bf.position = Vector3(cx, base_y, cz)
			bf.scale = Vector3.ONE * randf_range(0.85, 1.3)
			_disable_shadows(bf, true)
			add_child(bf)
			_butterflies.append({
				"node": bf, "center": Vector3(cx, base_y, cz),
				"rx": randf_range(2.2, 5.2), "rz": randf_range(2.2, 5.2),
				"speed": randf_range(0.9, 1.8), "phase": randf() * TAU
			})

	var bird_mat := StandardMaterial3D.new()
	bird_mat.albedo_color = Color(0.99, 0.99, 1.0)
	bird_mat.roughness = 0.5
	var bird_n := 4 if _is_mobile else 7
	for i in range(bird_n):
		var bird := Node3D.new()
		var wl := MeshInstance3D.new()
		var wr := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.75, 0.08, 0.30)
		bm.material = bird_mat
		wl.mesh = bm
		wr.mesh = bm
		wl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wl.position = Vector3(-0.36, 0.0, 0.0)
		wr.position = Vector3(0.36, 0.0, 0.0)
		bird.add_child(wl)
		bird.add_child(wr)
		add_child(bird)
		_sky_birds.append({
			"node": bird, "wl": wl, "wr": wr,
			"r": randf_range(20.0, 48.0), "h": randf_range(18.0, 30.0),
			"speed": randf_range(0.18, 0.34), "phase": randf() * TAU
		})


func _item_catalog() -> Dictionary:
	# _spawn_edible duplicates just the selected entry, including for boss drops.
	const CATALOG := {
		"apple":          {"name": "Appel", "tier": 1, "points": 10, "growth": 1, "radius": 0.34, "height": 0.62, "shape": "sphere", "mass": 0.7, "frozen": false, "scale": 1.25},
		"pumpkin":        {"name": "Pompoen", "tier": 1, "points": 15, "growth": 1, "radius": 0.52, "height": 0.82, "shape": "sphere", "mass": 1.5, "frozen": false, "scale": 1.15},
		"mushroom":       {"name": "Paddenstoel", "tier": 1, "points": 15, "growth": 1, "radius": 0.42, "height": 0.86, "shape": "cylinder", "mass": 0.9, "frozen": false, "scale": 1.2},
		"flower_patch":   {"name": "Bloemenperk", "tier": 1, "points": 15, "growth": 1, "radius": 0.56, "height": 0.65, "shape": "cylinder", "mass": 0.8, "frozen": true, "scale": 1.2, "sway": 0.055},
		"chicken":        {"name": "Kip", "tier": 1, "points": 30, "growth": 2, "radius": 0.40, "height": 0.75, "shape": "sphere", "mass": 1.0, "frozen": false, "critter": true, "scale": 1.15},
		"duck":           {"name": "Eendje", "tier": 1, "points": 35, "growth": 2, "radius": 0.42, "height": 0.72, "shape": "sphere", "mass": 1.0, "frozen": true, "swimmer": true, "scale": 1.2},
		"cone":           {"name": "Pion", "tier": 1, "points": 20, "growth": 1, "radius": 0.34, "height": 0.92, "shape": "cylinder", "mass": 0.9, "frozen": false, "scale": 1.1},
		"pinwheel":       {"name": "Regenboogmolentje", "tier": 1, "points": 25, "growth": 1, "radius": 0.36, "height": 1.35, "shape": "cylinder", "mass": 0.9, "frozen": true, "scale": 1.15},
		"crate":          {"name": "Houten Kist", "tier": 2, "points": 35, "growth": 2, "radius": 0.60, "width": 0.96, "depth": 0.96, "height": 0.96, "shape": "box", "mass": 2.6, "frozen": false, "scale": 1.05},
		"barrel":         {"name": "Houten Ton", "tier": 2, "points": 35, "growth": 2, "radius": 0.48, "height": 1.15, "shape": "cylinder", "mass": 2.8, "frozen": false, "scale": 1.05},
		"hay_bale":       {"name": "Hooibaal", "tier": 2, "points": 40, "growth": 2, "radius": 0.75, "width": 1.48, "depth": 0.94, "height": 0.88, "shape": "box", "mass": 3.4, "frozen": false, "scale": 1.05},
		"mailbox":        {"name": "Brievenbus", "tier": 2, "points": 40, "growth": 2, "radius": 0.45, "height": 1.45, "shape": "cylinder", "mass": 2.4, "frozen": true, "scale": 1.05},
		"sheep":          {"name": "Schaap", "tier": 2, "points": 60, "growth": 2, "radius": 0.62, "height": 1.12, "shape": "sphere", "mass": 2.4, "frozen": false, "critter": true, "scale": 1.12},
		"fence":          {"name": "Hekje", "tier": 2, "points": 30, "growth": 1, "radius": 0.85, "width": 2.1, "depth": 0.36, "height": 1.05, "shape": "box", "mass": 3.0, "frozen": true, "scale": 1.0},
		"bench":          {"name": "Dorpsbankje", "tier": 2, "points": 50, "growth": 2, "radius": 0.95, "width": 2.0, "depth": 0.9, "height": 1.05, "shape": "box", "mass": 4.2, "frozen": true, "scale": 1.05},
		"handcart":       {"name": "Kruiwagen", "tier": 2, "points": 50, "growth": 2, "radius": 0.78, "width": 1.25, "depth": 1.55, "height": 0.95, "shape": "box", "mass": 3.2, "frozen": false, "scale": 1.05},
		"flower_cart":    {"name": "Bloemenkar", "tier": 2, "points": 65, "growth": 2, "radius": 0.95, "width": 1.85, "depth": 1.15, "height": 1.45, "shape": "box", "mass": 4.2, "frozen": true, "scale": 1.05},
		"balloon_cart":   {"name": "Ballonnenkar", "tier": 2, "points": 75, "growth": 2, "radius": 0.95, "width": 1.5, "depth": 1.2, "height": 2.8, "shape": "box", "mass": 3.5, "frozen": true, "scale": 1.05, "sway": 0.04},
		"cafe_table":     {"name": "Terrastafel", "tier": 2, "points": 65, "growth": 2, "radius": 1.25, "height": 2.6, "shape": "cylinder", "mass": 4.5, "frozen": true, "scale": 1.05},
		"scarecrow":      {"name": "Vogelverschrikker", "tier": 2, "points": 55, "growth": 2, "radius": 0.65, "height": 2.35, "shape": "cylinder", "mass": 2.6, "frozen": true, "scale": 1.05, "sway": 0.04},
		"picnic_table":   {"name": "Picknicktafel", "tier": 2, "points": 65, "growth": 2, "radius": 1.10, "width": 2.1, "depth": 1.8, "height": 1.05, "shape": "box", "mass": 5.0, "frozen": true, "scale": 1.05},
		"signpost":       {"name": "Wegwijzer", "tier": 2, "points": 40, "growth": 1, "radius": 0.55, "height": 2.2, "shape": "cylinder", "mass": 3.0, "frozen": true, "scale": 1.05},
		"bush":           {"name": "Bessenstruik", "tier": 2, "points": 45, "growth": 2, "radius": 0.92, "height": 1.25, "shape": "sphere", "mass": 4.0, "frozen": true, "scale": 1.05, "sway": 0.04},
		"rock_mossy":     {"name": "Mossteen", "tier": 2, "points": 45, "growth": 2, "radius": 0.85, "height": 1.0, "shape": "sphere", "mass": 6.5, "frozen": true, "scale": 1.1},
		"lamppost":       {"name": "Lantaarnpaal", "tier": 3, "points": 75, "growth": 2, "radius": 0.55, "height": 3.9, "shape": "cylinder", "mass": 6.0, "frozen": true, "scale": 1.0},
		"well":           {"name": "Waterput", "tier": 3, "points": 95, "growth": 3, "radius": 1.15, "height": 2.9, "shape": "cylinder", "mass": 12.0, "frozen": true, "scale": 1.0},
		"pond_pier":      {"name": "Houten Steiger", "tier": 3, "points": 110, "growth": 3, "radius": 1.4, "width": 3.8, "depth": 2.2, "height": 0.32, "shape": "box", "mass": 12.0, "frozen": true, "scale": 1.05},
		"wood_bridge":    {"name": "Houten Brug", "tier": 3, "points": 150, "growth": 3, "radius": 2.2, "width": 6.4, "depth": 2.6, "height": 0.42, "shape": "box", "mass": 18.0, "frozen": true, "scale": 1.08},
		"bunting_arch":   {"name": "Vlaggetjesboog", "tier": 3, "points": 120, "growth": 3, "radius": 2.3, "width": 6.0, "depth": 0.8, "height": 3.7, "shape": "box", "mass": 14.0, "frozen": true, "scale": 1.0},
		"tree_apple":     {"name": "Appelboom", "tier": 3, "points": 100, "growth": 3, "radius": 1.55, "height": 4.7, "shape": "cylinder", "mass": 14.0, "frozen": true, "scale": 1.05, "sway": 0.028},
		"tree_blossom":   {"name": "Kersenbloesemboom", "tier": 3, "points": 125, "growth": 3, "radius": 1.65, "height": 4.9, "shape": "cylinder", "mass": 14.0, "frozen": true, "scale": 1.08, "sway": 0.032},
		"tree_pine":      {"name": "Dennenboom", "tier": 3, "points": 100, "growth": 3, "radius": 1.45, "height": 5.5, "shape": "cylinder", "mass": 14.0, "frozen": true, "scale": 1.05, "sway": 0.024},
		"market_stall":   {"name": "Marktkraam", "tier": 3, "points": 130, "growth": 3, "radius": 1.65, "width": 3.0, "depth": 1.9, "height": 2.9, "shape": "box", "mass": 14.0, "frozen": true, "scale": 1.0},
		"village_car":    {"name": "Dorpsauto", "tier": 3, "points": 160, "growth": 3, "radius": 1.55, "width": 1.9, "depth": 3.4, "height": 1.85, "shape": "box", "mass": 16.0, "frozen": true, "scale": 1.02},
		"tractor":        {"name": "Tractor", "tier": 3, "points": 175, "growth": 3, "radius": 1.65, "width": 2.1, "depth": 3.3, "height": 2.4, "shape": "box", "mass": 18.0, "frozen": true, "scale": 1.05},
		"shed":           {"name": "Schuurtje", "tier": 3, "points": 185, "growth": 3, "radius": 1.75, "width": 2.9, "depth": 2.6, "height": 3.3, "shape": "box", "mass": 20.0, "frozen": true, "scale": 1.0},
		"fountain":       {"name": "Dorpsfontein", "tier": 3, "points": 210, "growth": 4, "radius": 2.3, "height": 3.4, "shape": "cylinder", "mass": 26.0, "frozen": true, "scale": 1.0},
		"gazebo":         {"name": "Muziekkoepel", "tier": 4, "points": 320, "growth": 4, "radius": 2.5, "height": 4.9, "shape": "cylinder", "mass": 30.0, "frozen": true, "scale": 1.0},
		"cottage_red":    {"name": "Rood Huisje", "tier": 4, "points": 340, "growth": 4, "radius": 2.8, "width": 4.7, "depth": 4.2, "height": 5.5, "shape": "box", "mass": 36.0, "frozen": true, "scale": 1.0},
		"cottage_blue":   {"name": "Blauw Huisje", "tier": 4, "points": 340, "growth": 4, "radius": 2.8, "width": 4.7, "depth": 4.2, "height": 5.5, "shape": "box", "mass": 36.0, "frozen": true, "scale": 1.0},
		"house_dutch":    {"name": "Trapgevelhuis", "tier": 4, "points": 380, "growth": 4, "radius": 2.7, "width": 4.2, "depth": 4.0, "height": 6.4, "shape": "box", "mass": 38.0, "frozen": true, "scale": 1.0},
		"ice_cream_shop": {"name": "IJssalon", "tier": 4, "points": 380, "growth": 4, "radius": 2.9, "width": 4.7, "depth": 4.0, "height": 6.0, "shape": "box", "mass": 38.0, "frozen": true, "scale": 1.0},
		"bakery":         {"name": "Bakkerij", "tier": 4, "points": 390, "growth": 4, "radius": 3.1, "width": 5.6, "depth": 4.4, "height": 5.9, "shape": "box", "mass": 40.0, "frozen": true, "scale": 1.0},
		"barn":           {"name": "Rode Boerenschuur", "tier": 4, "points": 440, "growth": 5, "radius": 3.5, "width": 6.2, "depth": 5.6, "height": 6.6, "shape": "box", "mass": 46.0, "frozen": true, "scale": 1.0},
		"windmill":       {"name": "Hollandse Windmolen", "tier": 4, "points": 500, "growth": 5, "radius": 2.9, "height": 8.6, "shape": "cylinder", "mass": 48.0, "frozen": true, "scale": 1.0},
		"clock_tower":    {"name": "Klokkentoren", "tier": 4, "points": 550, "growth": 5, "radius": 2.5, "width": 3.4, "depth": 3.4, "height": 10.6, "shape": "box", "mass": 52.0, "frozen": true, "scale": 1.0},
		"donut_prop":          {"name": "Roze Donut", "tier": 1, "points": 15, "growth": 1, "radius": 0.45, "height": 0.42, "shape": "cylinder", "mass": 0.8, "frozen": false, "scale": 1.18},
		"cake_slice":          {"name": "Aardbeientaart", "tier": 1, "points": 20, "growth": 1, "radius": 0.48, "height": 0.85, "shape": "box", "width": 0.88, "depth": 0.88, "mass": 0.9, "frozen": false, "scale": 1.15},
		"gummy_bear":          {"name": "Gummibeertje", "tier": 1, "points": 35, "growth": 2, "radius": 0.48, "height": 1.15, "shape": "sphere", "mass": 1.1, "frozen": false, "critter": true, "scale": 1.12},
		"ice_cream_cone_prop": {"name": "Reuzenijsje", "tier": 2, "points": 45, "growth": 2, "radius": 0.52, "height": 2.1, "shape": "cylinder", "mass": 2.2, "frozen": true, "scale": 1.05},
		"candy_cane":          {"name": "Zuurstokpaal", "tier": 2, "points": 55, "growth": 2, "radius": 0.45, "height": 3.4, "shape": "cylinder", "mass": 3.4, "frozen": true, "scale": 1.05},
		"giant_lollipop":      {"name": "Reuzenlolly", "tier": 3, "points": 110, "growth": 3, "radius": 1.25, "height": 5.0, "shape": "cylinder", "mass": 9.0, "frozen": true, "scale": 1.05, "sway": 0.035},
		"cotton_candy_tree":   {"name": "Suikerspinboom", "tier": 3, "points": 120, "growth": 3, "radius": 1.55, "height": 5.0, "shape": "cylinder", "mass": 12.0, "frozen": true, "scale": 1.05, "sway": 0.03},
		"donut_arch":          {"name": "Donut-Poort", "tier": 3, "points": 150, "growth": 3, "radius": 2.4, "width": 6.4, "depth": 1.2, "height": 3.8, "shape": "box", "mass": 16.0, "frozen": true, "scale": 1.0},
		"cupcake_house":       {"name": "Cupcake-Huisje", "tier": 4, "points": 380, "growth": 4, "radius": 3.0, "height": 6.8, "shape": "cylinder", "mass": 36.0, "frozen": true, "scale": 1.0},
		"gingerbread_house":   {"name": "Peperkoekhuisje", "tier": 4, "points": 370, "growth": 4, "radius": 3.0, "width": 4.8, "depth": 4.4, "height": 5.8, "shape": "box", "mass": 36.0, "frozen": true, "scale": 1.0},
		"carousel":            {"name": "Draaimolen", "tier": 4, "points": 460, "growth": 5, "radius": 3.4, "height": 5.8, "shape": "cylinder", "mass": 42.0, "frozen": true, "scale": 1.0},
		"ferris_wheel":        {"name": "Reuzenrad", "tier": 4, "points": 560, "growth": 5, "radius": 4.0, "width": 5.8, "depth": 3.8, "height": 10.4, "shape": "box", "mass": 52.0, "frozen": true, "scale": 1.0},
		"pineapple":       {"name": "Ananas", "tier": 1, "points": 15, "growth": 1, "radius": 0.42, "height": 1.15, "shape": "cylinder", "mass": 1.0, "frozen": false, "scale": 1.18},
		"coconut":         {"name": "Kokosnoot-drankje", "tier": 1, "points": 15, "growth": 1, "radius": 0.36, "height": 0.85, "shape": "sphere", "mass": 0.8, "frozen": false, "scale": 1.22},
		"beach_ball":      {"name": "Strandbal", "tier": 1, "points": 20, "growth": 1, "radius": 0.52, "height": 1.04, "shape": "sphere", "mass": 0.6, "frozen": false, "scale": 1.15},
		"crab":            {"name": "Strandkrabbetje", "tier": 1, "points": 35, "growth": 2, "radius": 0.46, "height": 0.68, "shape": "sphere", "mass": 1.0, "frozen": false, "critter": true, "scale": 1.15},
		"surfboard":       {"name": "Surfplank", "tier": 2, "points": 45, "growth": 2, "radius": 0.55, "height": 2.25, "shape": "cylinder", "mass": 2.2, "frozen": true, "scale": 1.1},
		"treasure_chest":  {"name": "Piratenschatkist", "tier": 2, "points": 90, "growth": 2, "radius": 0.85, "width": 1.35, "depth": 0.95, "height": 1.05, "shape": "box", "mass": 4.5, "frozen": false, "scale": 1.1},
		"beach_umbrella":  {"name": "Strandparasol", "tier": 2, "points": 60, "growth": 2, "radius": 1.25, "height": 2.65, "shape": "cylinder", "mass": 3.5, "frozen": true, "scale": 1.05, "sway": 0.03},
		"tiki_totem":      {"name": "Tiki-Totem", "tier": 2, "points": 75, "growth": 2, "radius": 0.65, "height": 2.9, "shape": "cylinder", "mass": 6.5, "frozen": true, "scale": 1.1},
		"sandcastle":      {"name": "Zandkasteel", "tier": 3, "points": 135, "growth": 3, "radius": 1.75, "width": 2.6, "depth": 2.6, "height": 3.8, "shape": "box", "mass": 14.0, "frozen": true, "scale": 1.05},
		"palm_tree":       {"name": "Palmboom", "tier": 3, "points": 115, "growth": 3, "radius": 1.45, "height": 5.2, "shape": "cylinder", "mass": 13.0, "frozen": true, "scale": 1.05, "sway": 0.035},
		"pirate_boat":     {"name": "Piratenboot", "tier": 4, "points": 340, "growth": 4, "radius": 2.4, "width": 2.5, "depth": 4.8, "height": 5.4, "shape": "box", "mass": 26.0, "frozen": true, "scale": 1.05},
		"tiki_hut":        {"name": "Tiki-Strandhut", "tier": 4, "points": 380, "growth": 4, "radius": 2.8, "width": 4.5, "depth": 4.5, "height": 6.1, "shape": "box", "mass": 34.0, "frozen": true, "scale": 1.0},
		"lighthouse":      {"name": "Vuurtoren", "tier": 4, "points": 540, "growth": 5, "radius": 2.6, "height": 11.2, "shape": "cylinder", "mass": 50.0, "frozen": true, "scale": 1.0},
		"star_projectile": {"name": "Gouden Baas-Ster", "tier": 1, "points": 40, "growth": 1, "radius": 0.44, "height": 0.88, "shape": "sphere", "mass": 0.8, "frozen": false, "scale": 1.15, "bonus_only": true},
	}
	return CATALOG


func _get_world_swim_center() -> Vector2:
	match current_world_id:
		1:
			return Vector2(-25.0, 4.0)
		2:
			return Vector2(-26.0, -6.0)
		_:
			return Vector2(-24.0, -10.0)


func _spawn_edible(key: String, gx: float, gz: float, rot_y: float = 0.0, face_center: bool = false, scale_var: float = 1.0, bonus_only: bool = false) -> void:
	var catalog := _item_catalog()
	if not catalog.has(key) or not _models.has(key):
		return
	var cfg: Dictionary = catalog[key].duplicate()
	cfg["key"] = key
	cfg["scale"] = float(cfg.get("scale", 1.0)) * scale_var
	cfg["world_id"] = current_world_id
	cfg["swim_center"] = _get_world_swim_center()
	if bonus_only:
		cfg["bonus_only"] = true

	var item := EdibleItem.new()
	item.name = "%s_%d" % [key, total_targets]
	var extra_spin: PackedScene = null
	if key == "windmill":
		extra_spin = _models.get("windmill_blades", null)
	elif key == "ferris_wheel":
		extra_spin = _models.get("ferris_wheel_ring", null)
	elif key == "carousel":
		extra_spin = _models.get("carousel_top", null)
	item.setup(cfg, _models[key], extra_spin)

	var h_val: float = cfg.get("height", cfg.get("radius", 0.5) * 1.6) * scale_var
	var ground_y := terrain_height(gx, gz)
	if cfg.get("swimmer", false):
		item.position = Vector3(gx, -0.06, gz)
	elif key == "wood_bridge":
		item.position = Vector3(gx, -0.14, gz)
	elif key == "pond_pier":
		item.position = Vector3(gx, -0.22, gz)
	elif key == "pirate_boat" and ground_y < -0.35:
		item.position = Vector3(gx, -0.34 + h_val * 0.5, gz)
	else:
		item.position = Vector3(gx, ground_y + h_val * 0.5 + 0.03, gz)

	if face_center:
		var dir := Vector2(-gx, -gz)
		item.rotation.y = atan2(-dir.x, -dir.y)
	else:
		item.rotation.y = rot_y

	item.fell_into_hole.connect(_on_item_fell_in_hole)
	item.started_falling_in_hole.connect(_on_item_started_falling)
	item.critter_panicked.connect(_on_critter_panicked)
	add_child(item)
	if not bool(cfg.get("bonus_only", false)):
		total_targets += 1


func _spawn_enemy(kind: String, gx: float, gz: float, custom_boss_name: String = "") -> void:
	var model_key := "enemy_%s" % kind if kind != "boss" else "boss_king"
	if not _models.has(model_key):
		return
	var cfg: Dictionary = {}
	match kind:
		"wobbel":
			cfg = {"kind": "wobbel", "name": "Wobbel", "ability": "star", "points": 110, "growth": 3, "hp": 1, "radius": 0.56, "scale": 1.18}
		"vlammetje":
			cfg = {"kind": "vlammetje", "name": "Vlammetje", "ability": "fire", "points": 160, "growth": 3, "hp": 1, "radius": 0.58, "scale": 1.18}
		"ijspopje":
			cfg = {"kind": "ijspopje", "name": "IJspopje", "ability": "ice", "points": 160, "growth": 3, "hp": 1, "radius": 0.58, "scale": 1.12}
		"vonkje":
			cfg = {"kind": "vonkje", "name": "Vonkje", "ability": "spark", "points": 160, "growth": 3, "hp": 1, "radius": 0.56, "scale": 1.18}
		"boss":
			var bname := custom_boss_name if custom_boss_name != "" else "Koning Knor"
			cfg = {"kind": "boss", "name": bname, "ability": "mega", "boss": true, "points": 1000, "growth": 8, "hp": 3, "radius": 1.38, "scale": 1.15}

	var en := KirbyEnemy.new()
	en.name = "%s_%d" % [model_key, total_targets]
	en.setup(cfg, _models[model_key], self)
	en.position = Vector3(gx, maxf(terrain_height(gx, gz), 0.0) + 0.15, gz)
	en.defeated.connect(_on_enemy_defeated)
	en.boss_dropped_stars.connect(_on_boss_dropped_stars)
	add_child(en)
	total_targets += 1


func _populate_active_world() -> void:
	if current_world_id == 1:
		_populate_candy_world()
	elif current_world_id == 2:
		_populate_tropical_world()
	else:
		_populate_hapdorp()


func _populate_hapdorp() -> void:
	# === WORLD 0: ZONNIG HAPDORP — Dutch Canal Waterfront + Elevated Windmill Hill + Kirby Enemies! ===
	# 1. Central Cobblestone Market Square
	_spawn_edible("fountain", 0.0, 0.0)
	_spawn_edible("bunting_arch", 0.0, -12.6, 0.0)
	_spawn_edible("bunting_arch", 12.6, 0.0, PI * 0.5)
	_spawn_edible("market_stall", -8.0, -5.8, 0.0, true)
	_spawn_edible("market_stall", 8.0, -5.8, 0.0, true)
	_spawn_edible("cafe_table", -8.4, 5.0)
	_spawn_edible("cafe_table", 8.4, 4.5)
	_spawn_edible("balloon_cart", 6.2, 7.2, -0.4)
	_spawn_edible("flower_cart", -9.6, -1.8, 0.65)
	_spawn_edible("flower_cart", 9.8, -1.8, -0.65)
	for a_deg in [42, 138, 222, 318]:
		var a := deg_to_rad(float(a_deg))
		_spawn_edible("bench", cos(a) * 9.2, sin(a) * 9.2, 0.0, true)
	for a_deg in [24, 152, 206, 336]:
		var a := deg_to_rad(float(a_deg))
		_spawn_edible("lamppost", cos(a) * 11.4, sin(a) * 11.4)

	# 2. Dutch Canal Waterfront & Arched Bridges (West canal spine x ~ -24 + 4.2*sin(-gz*0.085))
	_spawn_edible("wood_bridge", -21.0, -10.0, 0.08)
	_spawn_edible("wood_bridge", -27.2, 12.0, -0.10)
	_spawn_edible("pond_pier", -16.8, -10.0, PI * 0.5)
	for dpos in [Vector2(-23.5, -7.8), Vector2(-26.5, -12.2), Vector2(-21.5, -12.5), Vector2(-25.5, -9.2)]:
		_spawn_edible("duck", dpos.x, dpos.y)
	# Iconic Amsterdam-style row of Dutch Canal Houses facing the canal!
	_spawn_edible("house_dutch", -14.2, -21.0, PI * 0.5)
	_spawn_edible("house_dutch", -14.0, -14.0, PI * 0.5)
	_spawn_edible("bakery", -13.5, -4.5, PI * 0.45)
	_spawn_edible("house_dutch", -14.8, 18.5, PI * 0.5)
	_spawn_edible("gazebo", -34.5, -8.5, 0.0, true)
	_spawn_edible("picnic_table", -34.0, 1.5, 0.3)

	# 3. North Clock Tower & Ice-Cream Street
	_spawn_edible("clock_tower", 0.0, -25.0, PI)
	_spawn_edible("ice_cream_shop", 10.2, -19.5, 0.0, true)
	_spawn_edible("cottage_red", -7.5, -31.0, PI)
	_spawn_edible("cottage_blue", 9.0, -31.5, PI)
	_spawn_edible("cottage_blue", -9.5, 24.5, 0.0, true)
	_spawn_edible("cottage_red", 7.5, 27.0, 0.0, true)
	_spawn_edible("village_car", -6.5, 13.5, 0.5)
	_spawn_edible("village_car", 12.5, -9.5, -0.5)
	_spawn_edible("well", -12.5, 4.5)

	# 4. ELEVATED WINDMILL HILL (+3.2m Northeast at (24, -23)!)
	_spawn_edible("windmill", 24.5, -24.5, 0.0, true)
	_spawn_edible("barn", 34.5, -18.0, 0.0, true)
	_spawn_edible("tractor", 27.5, -14.5, -0.7)
	_spawn_edible("scarecrow", 18.5, -26.5, -0.4)
	_spawn_edible("hay_bale", 30.5, -25.0, 0.3)
	_spawn_edible("hay_bale", 32.5, -22.5, -0.2)
	_spawn_edible("shed", 36.5, -7.5, -0.5)

	# 5. Inviting Snack Trail, Animals, Cherry Blossoms & Orchards
	for sp in [["apple", 0.0, 6.4], ["apple", -1.4, 5.4], ["apple", 1.4, 5.4], ["pumpkin", -2.6, 4.6], ["pumpkin", 2.6, 4.6], ["mushroom", -3.8, 6.2], ["mushroom", 3.8, 6.2], ["crate", -5.2, 2.0], ["barrel", 5.2, 2.0], ["handcart", -5.5, -2.5], ["handcart", 5.8, -2.2]]:
		_spawn_edible(sp[0], float(sp[1]), float(sp[2]), randf() * TAU)
	for pw in [Vector2(-5.5, 10.5), Vector2(5.5, 10.5), Vector2(14.5, -13.5), Vector2(20.0, -17.5), Vector2(-4.5, 20.5)]:
		_spawn_edible("pinwheel", pw.x, pw.y, randf() * TAU)
	for p in [Vector2(-3.2, -3.5), Vector2(3.6, -4.2), Vector2(6.5, 4.0), Vector2(-9.5, 4.5), Vector2(21.5, -20.0), Vector2(29.0, -21.0)]:
		_spawn_edible("chicken", p.x, p.y, randf() * TAU)
	for p in [Vector2(17.5, -15.0), Vector2(31.0, -11.5), Vector2(-33.5, 8.5), Vector2(4.0, 20.0), Vector2(-6.5, -18.0)]:
		_spawn_edible("sheep", p.x, p.y, randf() * TAU)
	for bt in [Vector2(-6.5, -20.0), Vector2(6.5, -20.0), Vector2(-33.0, -16.5), Vector2(-4.5, 25.5), Vector2(14.5, 25.5), Vector2(32.5, 8.0)]:
		_spawn_edible("tree_blossom", bt.x, bt.y, randf() * TAU, false, randf_range(0.95, 1.15))
	for tp in [Vector2(-34.0, 16.0), Vector2(16.0, -34.0), Vector2(36.0, -2.0), Vector2(-18.0, 31.0), Vector2(27.0, 24.0), Vector2(-28.0, -29.0)]:
		_spawn_edible("tree_apple", tp.x, tp.y, randf() * TAU, false, randf_range(0.95, 1.14))
		_spawn_edible("apple", tp.x + 1.5, tp.y + 1.1)
	for bp in [Vector2(-10.5, 11.5), Vector2(11.5, -11.5), Vector2(21.0, -31.0), Vector2(-32.0, -2.0), Vector2(26.5, 4.0)]:
		_spawn_edible("bush", bp.x, bp.y, randf() * TAU)

	# 6. Around Het Grote Gat (18, 12)
	_spawn_edible("signpost", 9.8, 6.4, 0.5)
	for c_deg in [145, 205, 265, 325, 35, 95]:
		var ca := deg_to_rad(float(c_deg))
		_spawn_edible("cone", HOLE_POS.x + cos(ca) * 9.0, HOLE_POS.y + sin(ca) * 9.0)
	for gitem in [["barrel", -9.5, -1.5], ["crate", -9.3, 2.0], ["pumpkin", -8.5, -4.2], ["hay_bale", 3.2, -9.5], ["barrel", 9.5, 1.5]]:
		_spawn_edible(gitem[0], HOLE_POS.x + float(gitem[1]), HOLE_POS.y + float(gitem[2]), randf() * TAU)

	# 7. Bouncy Kirby Spring-Star Pads + Guiding Golden Star-Coin Arcs!
	_spawn_spring_pad(12.0, -13.5)
	_spawn_spring_pad(-16.5, 4.5)
	_spawn_spring_pad(7.5, 14.5)
	_spawn_star_coin_arc(Vector2(12.0, -13.5), Vector2(21.5, -21.5), 6.2, 5)
	_spawn_star_coin_arc(Vector2(-16.5, 4.5), Vector2(-28.5, 6.0), 5.4, 5)
	_spawn_star_coin_arc(Vector2(7.5, 14.5), Vector2(1.5, 20.5), 5.2, 5)

	# 3 Hidden Golden Secret Stars (Windmill Hilltop, Dutch Canal Gazebo, Blossom Orchard!)
	_spawn_secret_star(24.5, -24.5, 2.2)
	_spawn_secret_star(-34.5, -8.5, 2.2)
	_spawn_secret_star(-4.5, 25.5, 2.4)

	# 8. Breezy, well-spaced Kirby Enemies (only 4 + 1 landmark Boss — NEVER crowding the plaza!)
	_spawn_enemy("wobbel", 13.5, 1.5)
	_spawn_enemy("vlammetje", 18.0, -14.5)
	_spawn_enemy("ijspopje", 10.5, -24.5)
	_spawn_enemy("vonkje", -7.5, -21.0)
	_spawn_enemy("boss", 24.0, -20.5, "Koning Knor")


func _populate_candy_world() -> void:
	# === WORLD 1: SNOEPJESKERMIS — 2-Tier Frosted Cake Fairground, Milkshake Lagoon & Candy Enemies! ===
	# 1. Tier 1 Lower Frosted Cake Plinth (0, 0) + Spinning Carousel!
	_spawn_edible("carousel", 0.0, 0.0)
	_spawn_edible("donut_arch", 0.0, -11.8, 0.0)
	_spawn_edible("balloon_cart", -7.2, 5.2, 0.4)
	_spawn_edible("balloon_cart", 7.2, 5.2, -0.4)
	_spawn_edible("market_stall", -8.0, -5.2, 0.0, true)
	_spawn_edible("market_stall", 8.0, -5.2, 0.0, true)
	for a_deg in [28, 152, 208, 332]:
		var a := deg_to_rad(float(a_deg))
		_spawn_edible("candy_cane", cos(a) * 10.6, sin(a) * 10.6, a)

	# 2. TIER 2 ELEVATED FAIRGROUND CAKE PLATEAU (+2.85m at Godot (0, -23)!)
	_spawn_edible("ferris_wheel", 0.0, -25.5, 0.0)
	_spawn_edible("cupcake_house", -11.0, -22.5, 0.0, true)
	_spawn_edible("cupcake_house", 11.0, -22.5, 0.0, true)
	_spawn_edible("candy_cane", -5.2, -16.2, 0.0)
	_spawn_edible("candy_cane", 5.2, -16.2, 0.0)
	_spawn_edible("ice_cream_cone_prop", -6.5, -26.5)
	_spawn_edible("ice_cream_cone_prop", 6.5, -26.5)
	_spawn_edible("pinwheel", -8.0, -18.5)
	_spawn_edible("pinwheel", 8.0, -18.5)

	# 3. Strawberry Milkshake Lagoon (-25, 4) + Bridges & Floating Sweet Ducks!
	_spawn_edible("wood_bridge", -25.0, 4.0, 0.18)
	_spawn_edible("pond_pier", -15.5, 4.0, PI * 0.5)
	_spawn_edible("ice_cream_shop", -19.5, -10.5, 0.0, true)
	_spawn_edible("gingerbread_house", -16.5, 20.0, 0.0, true)
	_spawn_edible("gingerbread_house", -34.0, 14.0, 0.0, true)
	for dpos in [Vector2(-23.0, 6.2), Vector2(-28.0, 2.2), Vector2(-22.5, 1.5), Vector2(-27.5, 6.8)]:
		_spawn_edible("duck", dpos.x, dpos.y)

	# 4. East Lollipop Knoll (+1.9m at (32, -14)) & Gingerbread Village!
	_spawn_edible("cupcake_house", 24.5, -7.5, 0.0, true)
	_spawn_edible("gingerbread_house", 6.5, 26.5, 0.0, true)
	_spawn_edible("ice_cream_shop", -7.5, 25.5, 0.0, true)
	_spawn_edible("ferris_wheel", 34.0, -14.5, PI * 0.4)
	_spawn_edible("cafe_table", -9.5, 11.5)
	_spawn_edible("cafe_table", 9.5, -9.5)
	for lp in [Vector2(28.0, -16.5), Vector2(35.0, -8.5), Vector2(26.5, -21.0), Vector2(-28.0, -15.0), Vector2(-18.0, -28.0), Vector2(18.0, -30.0), Vector2(-4.5, 20.0), Vector2(26.0, 22.0), Vector2(-33.0, -4.0)]:
		_spawn_edible("giant_lollipop", lp.x, lp.y, randf() * TAU, false, randf_range(0.95, 1.25))
		_spawn_edible("donut_prop", lp.x + 1.5, lp.y + 1.2)
	for cc in [Vector2(-15.5, -16.5), Vector2(15.5, -16.5), Vector2(-26.0, 19.0), Vector2(16.0, 25.5), Vector2(32.0, 5.0), Vector2(-34.0, -12.0), Vector2(22.0, -31.0), Vector2(-22.0, -31.0)]:
		_spawn_edible("cotton_candy_tree", cc.x, cc.y, randf() * TAU, false, randf_range(0.95, 1.22))

	# 5. Sweet Snack Trail & Bouncy Gummy Bears
	for sp in [["donut_prop", 0.0, 6.4], ["donut_prop", -1.5, 5.3], ["donut_prop", 1.5, 5.3], ["cake_slice", -2.8, 4.5], ["cake_slice", 2.8, 4.5], ["ice_cream_cone_prop", -4.6, 5.6], ["ice_cream_cone_prop", 4.6, 5.6], ["donut_prop", -5.2, 1.8], ["cake_slice", 5.2, 1.8], ["donut_prop", -5.8, -2.5], ["cake_slice", 5.8, -2.5]]:
		_spawn_edible(sp[0], float(sp[1]), float(sp[2]), randf() * TAU)
	for p in [Vector2(-3.5, -4.5), Vector2(3.8, -4.8), Vector2(7.0, 3.8), Vector2(-11.0, 14.0), Vector2(22.0, -14.0), Vector2(-6.0, -21.0), Vector2(6.5, -21.0), Vector2(12.0, 21.0)]:
		_spawn_edible("gummy_bear", p.x, p.y, randf() * TAU, false, randf_range(0.95, 1.22))

	# 6. Around De Chocolade-Kolk (18, 12)
	_spawn_edible("signpost", 9.8, 6.4, 0.5)
	for c_deg in [145, 205, 265, 325, 35, 95]:
		var ca := deg_to_rad(float(c_deg))
		_spawn_edible("ice_cream_cone_prop", HOLE_POS.x + cos(ca) * 9.0, HOLE_POS.y + sin(ca) * 9.0)
	for gitem in [["donut_prop", -9.5, -1.5], ["cake_slice", -9.3, 2.0], ["donut_prop", -8.5, -4.4], ["cake_slice", -2.2, -9.4], ["donut_prop", 9.6, 1.5]]:
		_spawn_edible(gitem[0], HOLE_POS.x + float(gitem[1]), HOLE_POS.y + float(gitem[2]), randf() * TAU)

	# 7. Bouncy Kirby Spring-Star Pads + Guiding Golden Star-Coin Arcs!
	_spawn_spring_pad(0.0, -12.8)
	_spawn_spring_pad(18.5, -9.5)
	_spawn_spring_pad(-14.5, 9.5)
	_spawn_star_coin_arc(Vector2(0.0, -12.8), Vector2(0.0, -21.5), 6.0, 5)
	_spawn_star_coin_arc(Vector2(18.5, -9.5), Vector2(28.5, -13.5), 5.5, 5)
	_spawn_star_coin_arc(Vector2(-14.5, 9.5), Vector2(-25.0, 4.0), 5.4, 5)

	# 3 Hidden Golden Secret Stars (Upper Ferris Cake Plateau, Milkshake Bridge, East Lollipop Knoll!)
	_spawn_secret_star(0.0, -25.5, 2.2)
	_spawn_secret_star(-25.0, 4.0, 2.0)
	_spawn_secret_star(32.0, -14.0, 2.2)

	# 8. Breezy, well-spaced Kirby Enemies (only 4 + 1 landmark Boss on the Upper Cake Plateau!)
	_spawn_enemy("wobbel", 12.5, -1.5)
	_spawn_enemy("vlammetje", 25.5, -14.5)
	_spawn_enemy("ijspopje", -14.5, -4.5)
	_spawn_enemy("vonkje", -11.5, 17.5)
	_spawn_enemy("boss", 0.0, -21.5, "Koning Suikerspin")


func _populate_tropical_world() -> void:
	# === WORLD 2: TROPISCH ZONNESTRAND — True Golden-Sand Island, Emerald Lighthouse Cliff & Pirate Cove! ===
	# 1. Sunlit Golden Sand Beach & Wooden Tiki Boardwalk (ZERO Cobblestones!)
	_spawn_edible("sandcastle", 0.0, 0.0, 0.0, false, 1.38)
	for ub in [Vector2(-7.8, -5.2), Vector2(7.8, -5.2), Vector2(-8.2, 5.2), Vector2(8.2, 4.6), Vector2(-14.5, 14.5), Vector2(22.5, -16.5), Vector2(6.5, 22.5)]:
		_spawn_edible("beach_umbrella", ub.x, ub.y, randf() * TAU)
	for sb in [Vector2(-10.2, -8.2), Vector2(10.2, -8.2), Vector2(-15.5, 2.5), Vector2(16.5, -4.5), Vector2(-8.5, 15.0)]:
		_spawn_edible("surfboard", sb.x, sb.y, randf() * TAU)
	for tt in [Vector2(-6.5, -12.5), Vector2(6.5, -12.5), Vector2(-12.5, -2.5), Vector2(12.5, -2.5)]:
		_spawn_edible("tiki_totem", tt.x, tt.y, 0.0, true)

	# 2. ELEVATED EMERALD LIGHTHOUSE HEADLAND (+3.85m North Cliff at Godot (0, -25)!)
	_spawn_edible("lighthouse", 0.0, -25.5, PI)
	_spawn_edible("tiki_hut", -10.5, -22.5, 0.0, true)
	_spawn_edible("tiki_hut", 10.5, -22.5, 0.0, true)
	_spawn_edible("palm_tree", -6.5, -28.0, 0.4, false, 1.18)
	_spawn_edible("palm_tree", 6.5, -28.0, -0.5, false, 1.18)
	_spawn_edible("treasure_chest", -4.8, -21.5, 0.3)
	_spawn_edible("treasure_chest", 4.8, -21.5, -0.3)

	# 3. Turquoise Pirate Shipwreck Cove Lagoon (-26, -6) + Floating Pirate Boats & Piers!
	_spawn_edible("pirate_boat", -25.5, -6.5, 0.35)
	_spawn_edible("pirate_boat", -29.5, -14.5, -0.55)
	_spawn_edible("pond_pier", -16.5, -6.0, PI * 0.5)
	_spawn_edible("wood_bridge", -23.5, 3.0, 0.25)
	for dpos in [Vector2(-22.5, -3.5), Vector2(-28.0, -8.5), Vector2(-23.0, -9.5), Vector2(-27.5, -3.5)]:
		_spawn_edible("duck", dpos.x, dpos.y)
	_spawn_edible("tiki_hut", -17.5, 13.5, 0.0, true)
	_spawn_edible("gazebo", -11.5, 25.5, 0.0, true)

	# 4. East Palm Oasis Dune (+1.85m at (31, -12)) & Beach Ice Cream Shack!
	_spawn_edible("tiki_hut", 29.5, -12.5, 0.0, true)
	_spawn_edible("tiki_hut", 25.0, -2.0, 0.0, true)
	_spawn_edible("ice_cream_shop", 17.5, -14.5, 0.0, true)
	_spawn_edible("pirate_boat", 33.5, -22.5, -0.75)
	_spawn_edible("sandcastle", 26.5, -19.5, 0.4, false, 0.85)
	_spawn_edible("sandcastle", -6.5, 21.5, -0.3, false, 0.90)

	# 5. Swaying Palm Groves ringing the sandy island shoreline!
	for pm in [Vector2(-13.0, -14.0), Vector2(13.0, -14.0), Vector2(-33.5, 4.5), Vector2(-26.5, 18.0), Vector2(33.5, -4.5), Vector2(30.5, 4.0), Vector2(14.0, 26.5), Vector2(-3.0, 28.5), Vector2(21.0, -27.0), Vector2(-20.0, -25.0), Vector2(36.0, -14.0), Vector2(-35.5, -12.0)]:
		_spawn_edible("palm_tree", pm.x, pm.y, randf() * TAU, false, randf_range(0.95, 1.24))
		_spawn_edible("coconut", pm.x + 1.4, pm.y + 1.2)

	# 6. Beach Snacks, Treasure Chests & Scurrying Red Crabs!
	for sp in [["pineapple", 0.0, 6.4], ["coconut", -1.4, 5.4], ["coconut", 1.4, 5.4], ["beach_ball", -2.8, 4.6], ["beach_ball", 2.8, 4.6], ["pineapple", -4.4, 6.0], ["pineapple", 4.4, 6.0], ["barrel", -5.4, 2.0], ["crate", 5.4, 2.0], ["treasure_chest", -5.8, -2.5], ["treasure_chest", 5.8, -2.5]]:
		_spawn_edible(sp[0], float(sp[1]), float(sp[2]), randf() * TAU)
	for tc in [Vector2(-18.0, 5.5), Vector2(22.0, -9.5), Vector2(9.0, 21.5), Vector2(-14.5, -18.5)]:
		_spawn_edible("treasure_chest", tc.x, tc.y, randf() * TAU)
	for p in [Vector2(-3.8, -4.2), Vector2(4.2, -4.5), Vector2(7.0, 3.8), Vector2(-12.5, 8.5), Vector2(19.0, -9.0), Vector2(4.5, 18.5), Vector2(-8.0, -17.0), Vector2(24.0, -14.0)]:
		_spawn_edible("crab", p.x, p.y, randf() * TAU, false, randf_range(0.95, 1.2))

	# 7. Around De Grote Draaikolk (18, 12)
	_spawn_edible("signpost", 9.8, 6.4, 0.5)
	for c_deg in [145, 205, 265, 325, 35, 95]:
		var ca := deg_to_rad(float(c_deg))
		_spawn_edible("beach_ball", HOLE_POS.x + cos(ca) * 9.0, HOLE_POS.y + sin(ca) * 9.0)
	for gitem in [["barrel", -9.5, -1.5], ["treasure_chest", -9.3, 2.0], ["pineapple", -8.5, -4.4], ["coconut", -2.2, -9.4], ["treasure_chest", 9.6, 1.5]]:
		_spawn_edible(gitem[0], HOLE_POS.x + float(gitem[1]), HOLE_POS.y + float(gitem[2]), randf() * TAU)

	# 8. Bouncy Kirby Spring-Star Pads + Guiding Golden Star-Coin Arcs!
	_spawn_spring_pad(0.0, -13.5)
	_spawn_spring_pad(17.5, -8.5)
	_spawn_spring_pad(-14.5, 5.5)
	_spawn_star_coin_arc(Vector2(0.0, -13.5), Vector2(0.0, -22.5), 6.4, 5)
	_spawn_star_coin_arc(Vector2(17.5, -8.5), Vector2(27.5, -11.5), 5.5, 5)
	_spawn_star_coin_arc(Vector2(-14.5, 5.5), Vector2(-24.5, -4.0), 5.4, 5)

	# 3 Hidden Golden Secret Stars (Lighthouse Cliff Top, Pirate Cove Boat, East Palm Dune!)
	_spawn_secret_star(0.0, -25.5, 2.2)
	_spawn_secret_star(-25.5, -6.5, 2.6)
	_spawn_secret_star(31.0, -12.0, 2.2)

	# 9. Breezy, well-spaced Kirby Enemies (only 4 + 1 Pirate Boss in Pirate Cove!)
	_spawn_enemy("wobbel", 13.5, 1.5)
	_spawn_enemy("vlammetje", 24.5, -11.0)
	_spawn_enemy("ijspopje", 14.0, -17.5)
	_spawn_enemy("vonkje", -8.5, 19.5)
	_spawn_enemy("boss", -17.5, -13.5, "Kapitein Koning")


func _spawn_spring_pad(gx: float, gz: float) -> void:
	"""Joyful glowing Kirby Star-Trampoline pad that bounces Bluppie high into the sky!"""
	var pad := Node3D.new()
	var gy := terrain_height(gx, gz)
	pad.position = Vector3(gx, gy + 0.06, gz)

	var base := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 1.25
	cy.bottom_radius = 1.40
	cy.height = 0.24
	cy.radial_segments = 16
	cy.rings = 1
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.98, 0.36, 0.56)
	bmat.roughness = 0.35
	cy.material = bmat
	base.mesh = cy
	base.position = Vector3(0.0, 0.12, 0.0)
	pad.add_child(base)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.22
	tm.rings = 16
	tm.ring_segments = 8
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.86, 0.20)
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.material = rmat
	ring.mesh = tm
	ring.position = Vector3(0.0, 0.26, 0.0)
	pad.add_child(ring)

	var star_node: Node3D
	if _models.has("star_projectile"):
		star_node = _models["star_projectile"].instantiate()
		star_node.scale = Vector3.ONE * 1.15
	else:
		var m := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.9, 0.9, 0.35)
		pm.material = rmat
		m.mesh = pm
		star_node = m
	star_node.position = Vector3(0.0, 0.72, 0.0)
	pad.add_child(star_node)
	_disable_shadows(pad)

	add_child(pad)
	_spring_pads.append({"node": pad, "star": star_node, "pos": Vector3(gx, gy, gz)})


func _spawn_star_coin_arc(p0: Vector2, p1: Vector2, apex_h: float, count: int = 5) -> void:
	"""Kirby-and-the-Forgotten-Land style curved golden Star-Coin guidance arc!
	Ultra-lightweight shared low-poly gem mesh (zero shadow passes, pure joyous discovery!).
	"""
	if _coin_mesh == null:
		var cm := SphereMesh.new()
		cm.radius = 0.38
		cm.height = 0.76
		cm.radial_segments = 6
		cm.rings = 3
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(1.0, 0.86, 0.16)
		cmat.metallic = 0.25
		cmat.roughness = 0.22
		cmat.emission_enabled = true
		cmat.emission = Color(1.0, 0.78, 0.10)
		cmat.emission_energy_multiplier = 1.65
		cm.material = cmat
		_coin_mesh = cm

	var y0 := maxf(terrain_height(p0.x, p0.y), 0.0) + 1.2
	var y1 := maxf(terrain_height(p1.x, p1.y), 0.0) + 1.2
	var peak_y := maxf(y0, y1) + apex_h
	for i in range(count):
		var t := float(i + 1) / float(count + 1)
		var gx := lerpf(p0.x, p1.x, t)
		var gz := lerpf(p0.y, p1.y, t)
		var arch := 4.0 * t * (1.0 - t)
		var gy := lerpf(y0, y1, t) + (peak_y - lerpf(y0, y1, t)) * arch
		var coin := MeshInstance3D.new()
		coin.mesh = _coin_mesh
		coin.scale = Vector3(1.0, 1.0, 0.42)
		coin.position = Vector3(gx, gy, gz)
		coin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(coin)
		_star_coins.append({"node": coin, "base_y": gy, "collected": false})


func _spawn_secret_star(gx: float, gz: float, extra_h: float = 1.8) -> void:
	"""Big radiant spinning Golden Secret Star (3 hidden per world for joyful discovery!)."""
	var root := Node3D.new()
	var gy := maxf(terrain_height(gx, gz), -0.2) + extra_h
	root.position = Vector3(gx, gy, gz)

	var star_mesh: Node3D
	if _models.has("star_projectile"):
		star_mesh = _models["star_projectile"].instantiate()
		star_mesh.scale = Vector3.ONE * 1.95
	else:
		var m := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(1.2, 1.2, 0.45)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.88, 0.18)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.82, 0.12)
		mat.emission_energy_multiplier = 2.6
		pm.material = mat
		m.mesh = pm
		star_mesh = m
	root.add_child(star_mesh)
	_disable_shadows(root)

	if not _is_mobile:
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.86, 0.20)
		glow.light_energy = 4.2
		glow.omni_range = 8.5
		root.add_child(glow)

	add_child(root)
	_secret_stars.append({"node": root, "base_y": gy, "pos": Vector3(gx, gy, gz), "collected": false})


func _connect_signals() -> void:
	hud.world_selected.connect(_on_world_selected)
	hud.next_world_requested.connect(_on_next_world_requested)
	hud.resume_requested.connect(_resume_game)
	hud.restart_requested.connect(_restart_game)
	hud.return_to_menu_requested.connect(_return_to_start_menu)
	hud.quit_requested.connect(func(): get_tree().quit())
	hud.preview_world_music.connect(func(mk: String): audio.play_music_mode(mk))
	hud.bluppie_color_changed.connect(func(_idx: int):
		if player and settings:
			player.apply_bluppie_color(settings.get_bluppie_color())
			player.burst_particles.restart()
	)
	hud.drop_ability_requested.connect(func():
		if player and player.current_ability != "":
			player.set_copy_ability("")
			player.burst_particles.restart()
	)
	touch_controls.pause_pressed.connect(_pause_game)

	settings.settings_changed.connect(_apply_settings)

	player.ate_item.connect(_on_player_ate_item)
	player.ate_enemy.connect(_on_player_ate_enemy)
	player.ability_changed.connect(_on_ability_changed)
	player.hearts_changed.connect(func(h: int, mh: int): hud.update_hearts(h, mh))
	player.size_tier_changed.connect(_on_tier_changed)
	player.too_big_feedback.connect(_on_too_big)
	player.boss_shielded_feedback.connect(_on_boss_shielded)
	player.hole_rescued.connect(_on_hole_rescued)
	player.input_mode_changed.connect(func(gp): hud.set_input_prompts(gp))


func _apply_settings() -> void:
	audio.apply_volumes(settings.music_volume, settings.sfx_volume)
	if _env:
		_env.ssao_enabled = settings.high_quality and not _is_mobile
		_env.glow_enabled = settings.high_quality and not _is_mobile
		_env.adjustment_enabled = not _is_mobile
	if _is_mobile:
		# Keep contact shadows under the player and enemies in both modes.
		_sun.shadow_enabled = settings.high_quality
		var view := get_viewport()
		view.mesh_lod_threshold = 1.0 if settings.high_quality else 2.5
		view.scaling_3d_scale = 0.80 if settings.high_quality else 0.65
	else:
		var target_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != target_mode:
			DisplayServer.window_set_mode(target_mode)


func _on_world_selected(world_id: int, free_eat: bool) -> void:
	settings.free_eat_mode = free_eat
	settings.save_settings()
	if world_id == current_world_id and not _started:
		_start_game(free_eat)
	else:
		current_world_id = world_id
		skip_start_menu = true
		get_tree().paused = false
		get_tree().reload_current_scene()


func _on_next_world_requested() -> void:
	current_world_id = (current_world_id + 1) % 3
	skip_start_menu = true
	get_tree().paused = false
	get_tree().reload_current_scene()


func _start_game(free_eat: bool = true) -> void:
	settings.free_eat_mode = free_eat
	settings.save_settings()
	_started = true
	_paused = false
	player.playing_active = true
	player.menu_wave_mode = false
	if player.visual_root:
		player.visual_root.rotation.y = 0.0
	player._cam_yaw = 0.0
	if _menu_cam:
		# 1.5s Scenic World Intro Fly-In past each world's signature landmark right down behind Bluppie!
		var intro_pos := Vector3(14.0, 14.0, -4.0)
		var intro_look := Vector3(24.0, 5.0, -24.0)
		if current_world_id == 1:
			intro_pos = Vector3(14.0, 14.5, -2.0)
			intro_look = Vector3(0.0, 6.5, -24.0)
		elif current_world_id == 2:
			intro_pos = Vector3(-14.0, 14.0, 0.0)
			intro_look = Vector3(0.0, 7.0, -25.0)
		player.start_intro_flyin(intro_pos, intro_look, 1.45)
		_menu_cam.current = false
	player.camera.current = true
	hud.hide_overlays()
	_party_time_left = 120.0
	hud.update_party_timer(settings.party_time_mode, _party_time_left)
	hud.update_secret_stars(secret_stars_found, 3)
	var is_touch := touch_controls != null and touch_controls.is_touch_platform() and Input.get_connected_joypads().size() == 0
	if touch_controls:
		touch_controls.set_gameplay_visible(true)
	hud.set_touch_ui_active(is_touch)
	hud.set_input_prompts(player.using_gamepad or Input.get_connected_joypads().size() > 0)
	_refresh_progress_hud()
	if not is_touch and not player.using_gamepad and Input.get_connected_joypads().size() == 0:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	audio.play_music_mode(_get_world_slug())


func _pause_game() -> void:
	if not _started or _victory_triggered:
		return
	_paused = true
	player.playing_active = false
	player.is_inhaling = false
	audio.set_inhaling(false)
	if touch_controls:
		touch_controls.set_gameplay_visible(false)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	hud.show_pause()


func _resume_game() -> void:
	_paused = false
	player.playing_active = true
	hud.hide_overlays()
	var is_touch := touch_controls != null and touch_controls.is_touch_platform() and Input.get_connected_joypads().size() == 0
	if touch_controls:
		touch_controls.set_gameplay_visible(true)
	hud.set_touch_ui_active(is_touch)
	if not is_touch and not player.using_gamepad and Input.get_connected_joypads().size() == 0:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _restart_game() -> void:
	skip_start_menu = true
	get_tree().paused = false
	get_tree().reload_current_scene()


func _return_to_start_menu() -> void:
	skip_start_menu = false
	get_tree().paused = false
	get_tree().reload_current_scene()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Graceful Android / Samsung Tablet back button handling!
		if hud and hud.is_in_subscreen():
			hud._close_subscreen()
		elif _paused:
			_resume_game()
		elif _started and not _victory_triggered:
			_pause_game()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	var toggle_pause := false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and not hud.is_in_subscreen():
			toggle_pause = true
		elif event.keycode == KEY_M:
			var is_on := audio.toggle_music()
			hud.set_music_state(is_on)
			hud.show_toast("Muziek: %s" % ("aan" if is_on else "uit"), 1.6, Color(0.28, 0.78, 1.0))
		elif event.keycode == KEY_R and _started and not _paused:
			player.global_position = Vector3(0.0, terrain_height(0.0, 9.4) + 1.0, 9.4)
			player.velocity = Vector3.ZERO
			hud.show_toast("Terug op het plein!", 1.8)
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_START and not hud.is_in_subscreen():
			toggle_pause = true
		elif event.button_index == JOY_BUTTON_B and _paused and not hud.is_in_subscreen():
			_resume_game()
			return

	if toggle_pause:
		if _paused:
			_resume_game()
		elif _started and not _victory_triggered:
			_pause_game()


func _update_menu_camera(delta: float) -> void:
	if not _menu_cam:
		return
	_menu_cam_angle += delta * 0.14
	var cx := 2.8 + sin(_menu_cam_angle) * 2.6
	var cz := 15.6 + cos(_menu_cam_angle * 0.8) * 1.4
	var cy := 3.5 + sin(_menu_cam_angle * 1.2) * 0.40
	_menu_cam.position = Vector3(cx, cy, cz)
	_menu_cam.look_at(Vector3(-0.8, 2.1, -2.5), Vector3.UP)


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec() * 0.001

	if not _started and _capture_mode != "postcard":
		_update_menu_camera(delta)
	elif player and hud:
		if settings.party_time_mode and not _paused and not _victory_triggered:
			_party_time_left = maxf(0.0, _party_time_left - delta)
			hud.update_party_timer(true, _party_time_left)
			if _party_time_left <= 0.0:
				_trigger_world_complete()
		_victory_check_timer -= delta
		if _victory_check_timer <= 0.0 and not _victory_triggered:
			_victory_check_timer = 0.35
			_refresh_progress_hud(true)

	if _sun_orb:
		_sun_orb.rotate_y(delta * 0.12)
		_sun_orb.rotation.z = sin(now * 0.5) * 0.08

	for cl in _clouds:
		var cnode: Node3D = cl["node"]
		var cspd: float = float(cl["speed"])
		var cby: float = float(cl["base_y"])
		var cph: float = float(cl["phase"])
		cnode.position.x += delta * cspd
		cnode.position.y = cby + sin(now * 0.6 + cph) * 0.35
		if cnode.position.x > 92.0:
			cnode.position.x = -92.0

	for bal in _balloons:
		var bnode: Node3D = bal["node"]
		var bcx: float = float(bal["cx"])
		var bcz: float = float(bal["cz"])
		var bby: float = float(bal["base_y"])
		var br: float = float(bal["r"])
		var bspd: float = float(bal["speed"])
		var bph: float = float(bal["phase"])
		var ang: float = now * bspd + bph
		bnode.position = Vector3(bcx + cos(ang) * br, bby + sin(now * 0.9 + bph) * 1.4, bcz + sin(ang) * br * 0.7)
		bnode.rotation.y = now * 0.15 + bph
		bnode.rotation.z = sin(now * 0.7 + bph) * 0.05

	for bf in _butterflies:
		var node: Node3D = bf["node"]
		var spd: float = float(bf["speed"])
		var ph: float = float(bf["phase"])
		var rx: float = float(bf["rx"])
		var rz: float = float(bf["rz"])
		var c: Vector3 = bf["center"]
		var a: float = now * spd + ph
		var nx: float = c.x + sin(a) * rx
		var nz: float = c.z + sin(a * 2.0) * rz * 0.55
		var ny: float = c.y + sin(now * 3.8 + ph) * 0.42
		var dir_x: float = cos(a) * rx * spd
		var dir_z: float = cos(a * 2.0) * rz * 1.1 * spd
		node.position = Vector3(nx, ny, nz)
		node.rotation.y = atan2(-dir_x, -dir_z)
		node.rotation.z = sin(now * 16.0 + ph) * 0.25

	for bd in _sky_birds:
		var bnode: Node3D = bd["node"]
		var wl: Node3D = bd["wl"]
		var wr: Node3D = bd["wr"]
		var br: float = float(bd["r"])
		var bh: float = float(bd["h"])
		var bspd: float = float(bd["speed"])
		var bph: float = float(bd["phase"])
		var a: float = now * bspd + bph
		var nx: float = cos(a) * br
		var nz: float = sin(a) * br
		var ny: float = bh + sin(now * 1.2 + bph) * 1.3
		bnode.position = Vector3(nx, ny, nz)
		bnode.rotation.y = atan2(sin(a), -cos(a))
		var flap: float = sin(now * 7.5 + bph) * 0.42
		wl.rotation.z = flap
		wr.rotation.z = -flap

	if _hole_light:
		_hole_light.light_energy = 6.8 + sin(now * 2.8) * 1.6

	# Animate bouncy Kirby Spring-Star Pads & launch Bluppie when stepped on!
	for sp in _spring_pads:
		var snode: Node3D = sp["star"]
		var ppos: Vector3 = sp["pos"]
		snode.rotate_y(delta * 2.8)
		snode.position.y = 0.72 + sin(now * 4.5 + ppos.x) * 0.14
		if _started and player and player.playing_active:
			var d_pad := Vector2(player.global_position.x - ppos.x, player.global_position.z - ppos.z).length()
			if d_pad < 1.55 and absf(player.global_position.y - ppos.y) < 1.35:
				player.trigger_spring_launch(ppos)
				var pnode: Node3D = sp["node"]
				pnode.scale = Vector3(1.25, 0.65, 1.25)
				var tw := create_tween()
				tw.tween_property(pnode, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	# Animate & collect Kirby Star-Coin Arcs (ascending chime pitch!)
	if _coin_streak_timer > 0.0:
		_coin_streak_timer -= delta
		if _coin_streak_timer <= 0.0:
			_coin_streak = 0
	for sc in _star_coins:
		if bool(sc["collected"]):
			continue
		var cnode: Node3D = sc["node"]
		var cby: float = float(sc["base_y"])
		cnode.rotate_y(delta * 3.2)
		cnode.position.y = cby + sin(now * 4.0 + cnode.position.x) * 0.16
		if _started and player and player.playing_active:
			if player.global_position.distance_to(cnode.global_position) < (2.15 + 0.55 * player.current_scale):
				sc["collected"] = true
				cnode.visible = false
				score += 25
				_coin_streak = mini(8, _coin_streak + 1)
				_coin_streak_timer = 1.9
				if audio:
					audio.play_sfx("ice_chime", 1.12 + float(_coin_streak) * 0.075, -4.5)
				_refresh_progress_hud()

	# Animate & collect the 3 Hidden Golden Secret Stars per world!
	for ss in _secret_stars:
		if bool(ss["collected"]):
			continue
		var st_node: Node3D = ss["node"]
		var by: float = float(ss["base_y"])
		st_node.rotate_y(delta * 2.4)
		st_node.position.y = by + sin(now * 3.2 + st_node.position.x) * 0.28
		if _started and player and player.playing_active:
			if player.global_position.distance_to(st_node.global_position) < (2.4 + 0.6 * player.current_scale):
				ss["collected"] = true
				secret_stars_found += 1
				score += 500
				st_node.visible = false
				player.burst_particles.restart()
				player.heal_heart(2)
				if audio:
					audio.play_sfx("ability_get", 1.15, -1.0)
				hud.update_secret_stars(secret_stars_found, 3)
				_refresh_progress_hud()

	if _capture_dir != "":
		_run_capture_sequence()


func _spawn_floating_popup(_world_pos: Vector3, _text: String, _col: Color) -> void:
	# Kept completely silent — ZERO floating text clutter on screen!
	pass


func _count_remaining_targets() -> int:
	var rem := 0
	for n in get_tree().get_nodes_in_group("edibles"):
		if n is EdibleItem and is_instance_valid(n) and not n.is_queued_for_deletion():
			var it := n as EdibleItem
			if not it.is_consumed() and not it.is_bonus_only:
				rem += 1
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is KirbyEnemy and is_instance_valid(e) and not e.is_queued_for_deletion():
			if not e._consumed:
				rem += 1
	return rem


func _refresh_progress_hud(check_victory: bool = false) -> void:
	var rem := _count_remaining_targets()
	hud.update_stats(player.current_tier, player.get_next_tier_progress(), score, eaten_count, holed_count, total_targets, settings.free_eat_mode)
	hud.update_remaining(rem, total_targets)

	# Activate golden Star-Beacons & 3D floor compass arrow over the final <= 12 targets (ZERO text!)
	if rem > 0 and rem <= 12:
		var nearest_pos := Vector3.ZERO
		var nearest_d := 99999.0
		for n in get_tree().get_nodes_in_group("edibles"):
			if n is EdibleItem and is_instance_valid(n) and not n.is_queued_for_deletion() and not n.is_bonus_only and not n.is_consumed():
				(n as EdibleItem).set_beacon_active(true)
				var d := player.global_position.distance_to((n as Node3D).global_position)
				if d < nearest_d:
					nearest_d = d
					nearest_pos = (n as Node3D).global_position
		for e in get_tree().get_nodes_in_group("enemies"):
			if e is KirbyEnemy and is_instance_valid(e) and not e.is_queued_for_deletion() and not e._consumed:
				(e as KirbyEnemy).set_beacon_active(true)
				var d := player.global_position.distance_to((e as Node3D).global_position)
				if d < nearest_d:
					nearest_d = d
					nearest_pos = (e as Node3D).global_position
		player.update_compass_target(nearest_d < 9999.0, nearest_pos)
	else:
		player.update_compass_target(false, Vector3.ZERO)
	if check_victory and rem == 0 and _started and total_targets > 0:
		_trigger_world_complete()


func _on_player_ate_item(item_name: String, pts: int, tier_val: int, world_pos: Vector3, is_bonus: bool) -> void:
	score += pts
	if not is_bonus:
		eaten_count += 1
	hud.register_combo()
	_refresh_progress_hud(true)
	_spawn_floating_popup(world_pos, "+%d %s!" % [pts, item_name], Color(1.0, 0.85, 0.22) if tier_val >= 3 else Color(0.35, 0.88, 1.0))
	if tier_val >= 4:
		hud.show_toast("MEGAHAP!! +%d  %s helemaal opgeslokt!" % [pts, item_name], 2.6, Color(1.0, 0.50, 0.22))
	elif tier_val == 3:
		hud.show_toast("WOAH! +%d  %s opgehapt!" % [pts, item_name], 2.0, Color(1.0, 0.72, 0.22))
	else:
		hud.show_toast("+%d  %s opgehapt!" % [pts, item_name], 1.4, Color(0.25, 0.78, 1.0))


func _on_player_ate_enemy(enemy_name: String, pts: int, ability: String, is_boss: bool, world_pos: Vector3) -> void:
	score += pts
	enemies_cleared += 1
	hud.register_combo()
	_refresh_progress_hud(true)
	if is_boss:
		_spawn_floating_popup(world_pos, "BAAS OPGEHAPT!! +%d" % pts, Color(1.0, 0.82, 0.14))
		hud.show_toast("★ HOERA!! %s helemaal opgeslokt! (+%d) ★" % [enemy_name, pts], 4.2, Color(1.0, 0.76, 0.14))
	elif ability == "fire":
		_spawn_floating_popup(world_pos, "VLAMMEN-ADEM!! +%d" % pts, Color(1.0, 0.45, 0.12))
		hud.show_toast("★ VLAMMEN-ADEM! Houd X ingedrukt om vuur te spuwen (of Y voor Vuur-Rol)! ★", 4.0, Color(1.0, 0.42, 0.14))
	elif ability == "ice":
		_spawn_floating_popup(world_pos, "IJS-ADEM!! +%d" % pts, Color(0.38, 0.90, 1.0))
		hud.show_toast("★ IJS-ADEM! Houd X ingedrukt -> bevries vijanden en schop het ijsblok weg! ★", 4.0, Color(0.22, 0.78, 1.0))
	elif ability == "spark":
		_spawn_floating_popup(world_pos, "BLIKSEM-KOEPEL!! +%d" % pts, Color(0.86, 0.60, 1.0))
		hud.show_toast("★ BLIKSEM-KOEPEL! Houd X ingedrukt voor een knetterend bliksemveld! ★", 4.0, Color(0.62, 0.38, 0.96))
	else:
		_spawn_floating_popup(world_pos, "+%d %s!" % [pts, enemy_name], Color(1.0, 0.65, 0.25))
		hud.show_toast("HAP! %s opgegeten! (+%d)" % [enemy_name, pts], 2.0, Color(1.0, 0.62, 0.22))


func _on_enemy_defeated(en: KirbyEnemy, by_hole: bool, by_ice_strike: bool = false) -> void:
	enemies_cleared += 1
	var bonus := en.points + (100 if by_hole else 0) + (150 if by_ice_strike else 0)
	score += bonus
	if by_hole:
		holed_count += 1
	hud.register_combo()
	_refresh_progress_hud(true)
	if by_ice_strike:
		_spawn_floating_popup(en.global_position, "IJS-STRIKE!! +%d" % bonus, Color(0.38, 0.92, 1.0))
		hud.show_toast("★ IJS-STRIKE!! +%d (%s weggebowld!) ★" % [bonus, en.display_name], 2.6, Color(0.22, 0.84, 1.0))
	elif by_hole:
		_spawn_floating_popup(en.global_position, "PLONS! +%d" % bonus, Color(0.75, 0.45, 1.0))
		hud.show_toast("PLONS! %s viel in %s! (+%d)" % [en.display_name, _get_hole_name(), bonus], 2.4, Color(0.68, 0.36, 1.0))
	else:
		_spawn_floating_popup(en.global_position, "BOEM! +%d" % bonus, Color(1.0, 0.78, 0.18))
		hud.show_toast("%s verslagen! (+%d)" % [en.display_name, bonus], 2.0, Color(1.0, 0.68, 0.18))


func _on_boss_dropped_stars(pos: Vector3) -> void:
	if audio:
		audio.play_sfx("boss_stomp", randf_range(0.92, 1.06), -2.5)
	player.add_camera_shake(0.32)
	# Drop 2 classic Kirby spit-stars around the boss landing spot!
	for sgn_v in [-1.0, 1.0]:
		var sgn: float = float(sgn_v)
		var ang: float = randf() * TAU
		var sx: float = pos.x + cos(ang) * 2.6 * sgn
		var sz: float = pos.z + sin(ang) * 2.6
		_spawn_edible("star_projectile", sx, sz, 0.0, false, 1.0, true)


func _on_ability_changed(ability_id: String, ability_title: String) -> void:
	hud.update_ability(ability_id, ability_title)
	if touch_controls:
		touch_controls.set_ability_label(ability_id)


func _on_boss_shielded(boss_name: String) -> void:
	hud.show_toast("%s is nog te sterk! Raak hem eerst met X (Ster/Kracht) of Y (Rol-Boost)!" % boss_name, 3.0, Color(1.0, 0.45, 0.28))


func _on_critter_panicked(_item: EdibleItem) -> void:
	if audio:
		audio.play_sfx("critter_hop", randf_range(0.92, 1.18), -6.5)


func _on_item_started_falling(_item: EdibleItem) -> void:
	audio.play_sfx("hole_fall", randf_range(0.92, 1.12), -3.5)


func _on_item_fell_in_hole(item: EdibleItem) -> void:
	if not item.is_bonus_only:
		holed_count += 1
	var bonus := item.points + 25
	score += bonus
	player.add_growth(item.growth_value)
	if _hole_burst:
		_hole_burst.restart()
	if _abyss_mat:
		_abyss_mat.set_shader_parameter("activity", 1.85)
		var tw := create_tween()
		tw.tween_method(func(v): _abyss_mat.set_shader_parameter("activity", v), 1.85, 1.0, 1.2)
	_spawn_floating_popup(Vector3(HOLE_POS.x, 1.0, HOLE_POS.y), "PLONS! +%d" % bonus, Color(0.75, 0.45, 1.0))
	hud.register_combo()
	_refresh_progress_hud(true)
	hud.show_toast("PLONS IN %s! +%d (%s verdween!)" % [_get_hole_name().to_upper(), bonus, item.item_name], 2.2, Color(0.68, 0.36, 1.0))


func _on_tier_changed(new_tier: int, tier_title: String, unlock_hint: String) -> void:
	_refresh_progress_hud()
	_spawn_floating_popup(player.global_position + Vector3(0, 1.6 * player.current_scale, 0), "GROTER! %s" % tier_title, Color(1.0, 0.80, 0.16))
	hud.show_toast("GEGROEID! Stand %d: %s — %s" % [new_tier, tier_title, unlock_hint], 4.0, Color(1.0, 0.76, 0.18))


func _on_too_big(item_name: String, _needed_tier: int, bites_left: int) -> void:
	hud.show_toast("%s is nog te groot! Eet nog %d hapjes!" % [item_name, bites_left], 2.2, Color(1.0, 0.45, 0.45))


func _on_hole_rescued() -> void:
	hud.show_toast("BOIOIOING! %s schoot Bluppie weer de lucht in!" % _get_hole_name(), 2.6, Color(0.32, 0.82, 1.0))


func _trigger_world_complete() -> void:
	if _victory_triggered:
		return
	_victory_triggered = true
	player.start_victory_dance()
	player.update_compass_target(false, Vector3.ZERO)
	audio.set_inhaling(false)
	if touch_controls:
		touch_controls.set_gameplay_visible(false)
	audio.play_sfx("victory", 1.0, -1.0)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	var rem := _count_remaining_targets()
	hud.update_remaining(rem, total_targets)
	var stars_earned := 1
	if score >= 3500 or secret_stars_found >= 1:
		stars_earned = 2
	if (rem <= 0 and secret_stars_found >= 2) or score >= 7500:
		stars_earned = 3
	var is_rec := settings.record_world_result(current_world_id, score, stars_earned)
	# Let Bluppie perform 1.1s of Kirby's joyful Victory Goal Dance before popping the Star Card!
	get_tree().create_timer(1.1).timeout.connect(func():
		if is_instance_valid(hud):
			hud.show_victory(score, stars_earned, secret_stars_found, is_rec)
	)


func _run_capture_sequence() -> void:
	_capture_frame += 1
	if _capture_mode == "postcard":
		if _capture_frame == 8:
			if current_world_id == 0:
				_menu_cam.position = Vector3(-4.0, 7.2, 16.0)
				_menu_cam.look_at(Vector3(3.0, 2.2, -10.0), Vector3.UP)
			elif current_world_id == 1:
				_menu_cam.position = Vector3(-1.5, 6.2, 15.8)
				_menu_cam.look_at(Vector3(0.0, 3.6, -12.0), Vector3.UP)
			else:
				_menu_cam.position = Vector3(-3.0, 6.5, 16.5)
				_menu_cam.look_at(Vector3(0.0, 3.2, -12.0), Vector3.UP)
		elif _capture_frame == 16:
			var out_path := _capture_dir.path_join("world_%d.png" % current_world_id)
			get_viewport().get_texture().get_image().save_png(out_path)
			print("[POSTCARD] Saved ", out_path)
			get_tree().quit(0)
	elif _capture_mode == "world_select":
		if _capture_frame == 14:
			hud.show_world_select("start", 1)
		elif _capture_frame == 26:
			get_viewport().get_texture().get_image().save_png(_capture_dir.path_join("v6_world_select.png"))
			get_tree().quit(0)
	elif _capture_mode == "tablet_preview":
		if _capture_frame == 8:
			# Shot 1: Ultra-clean Start Menu with 4 Live Bluppie Color Dots (Pink Kirby Bluppie!)
			settings.bluppie_color_idx = 1
			player.apply_bluppie_color(settings.get_bluppie_color())
			hud._refresh_color_dots()
		elif _capture_frame == 16:
			get_viewport().get_texture().get_image().save_png(_capture_dir.path_join("v9_clean_start.png"))
			_start_game(true)
			player._intro_duration = 0.0
			touch_controls.set_force_preview(true)
			player.set_copy_ability("fire")
		elif _capture_frame == 32:
			get_viewport().get_texture().get_image().save_png(_capture_dir.path_join("v9_clean_tablet.png"))
			get_tree().quit(0)
	elif _capture_mode == "bench":
		if _capture_frame == 1:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			Engine.max_fps = 0
		elif _capture_frame == 4:
			_start_game(true)
			player._intro_duration = 0.0
			player._cam_glide_t = 1.0
			touch_controls.set_force_preview(true)
		elif _capture_frame == 15:
			_bench_start_usec = Time.get_ticks_usec()
			_bench_proc_sum = 0.0
			_bench_phys_sum = 0.0
			_bench_samples = 0
		elif _capture_frame > 15 and _capture_frame < 45:
			_bench_proc_sum += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			_bench_phys_sum += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			_bench_samples += 1
		elif _capture_frame == 45:
			var elapsed_ms: float = float(Time.get_ticks_usec() - _bench_start_usec) * 0.001
			var avg_frame_ms: float = elapsed_ms / 30.0
			var avg_fps: float = 1000.0 / maxf(avg_frame_ms, 0.01)
			var dc: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			var objs: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
			var prims: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			var proc_ms: float = _bench_proc_sum / maxf(1.0, float(_bench_samples))
			var phys_ms: float = _bench_phys_sum / maxf(1.0, float(_bench_samples))
			var nodes_n: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
			var phys_act: int = int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))
			var mesh_n: int = 0
			var surf_n: int = 0
			var sh_n: int = 0
			var part_n: int = 0
			var light_n: int = 0
			var stack: Array[Node] = [self]
			while stack.size() > 0:
				var cur: Node = stack.pop_back()
				if cur is MeshInstance3D:
					var mi := cur as MeshInstance3D
					mesh_n += 1
					if mi.mesh:
						surf_n += mi.mesh.get_surface_count()
					if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
						sh_n += 1
				elif cur is GPUParticles3D:
					part_n += 1
				elif cur is Light3D:
					light_n += 1
				for ch in cur.get_children():
					stack.append(ch)
			print("[BENCH] W%d mobile=%s | FPS=%.1f (%.2fms) | DC=%d OBJS=%d PRIMS=%d | MESH=%d SURF=%d SHADOW_CAST=%d PART=%d LIGHT=%d | NODES=%d PHYS_ACT=%d | PROC=%.2fms PHYS=%.2fms" % [
				current_world_id, str(_is_mobile), avg_fps, avg_frame_ms, dc, objs, prims, mesh_n, surf_n, sh_n, part_n, light_n, nodes_n, phys_act, proc_ms, phys_ms
			])
			get_tree().quit(0)
	elif _capture_mode == "mobile_v10":
		if _capture_frame == 1:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			Engine.max_fps = 0
		elif _capture_frame == 8:
			_start_game(true)
			player._intro_duration = 0.0
			player._cam_glide_t = 1.0
			touch_controls.set_force_preview(true)
			# Position Bluppie near the Spring-Star Pad & Golden Star-Coin Arc so we see terrain, decimated Bluppie & coins!
			player.global_position = Vector3(8.5, terrain_height(8.5, -9.5) + 0.2, -9.5)
			player.visual_root.rotation.y = -0.78
			player._cam_yaw = -0.78
		elif _capture_frame == 20:
			get_viewport().get_texture().get_image().save_png(_capture_dir.path_join("v10_mobile_coins.png"))
			# Shot 2: Kirby and the Forgotten Land Car-Mouth Turbo!
			player.global_position = Vector3(0.0, terrain_height(0.0, 9.4) + 0.2, 9.4)
			player.visual_root.rotation.y = 2.65
			player._cam_yaw = 0.0
			player.set_copy_ability("car")
		elif _capture_frame == 34:
			get_viewport().get_texture().get_image().save_png(_capture_dir.path_join("v10_mobile_carmouth.png"))
			# Shot 3: Cone-Mouth Hat!
			player.set_copy_ability("cone")
		elif _capture_frame == 48:
			get_viewport().get_texture().get_image().save_png(_capture_dir.path_join("v10_mobile_conemouth.png"))
			get_tree().quit(0)
	elif _capture_mode == "ability_showcase":
		if _capture_frame == 8:
			_start_game(true)
			player._cam_glide_t = 1.0
			player._cam_yaw = -0.35
			player.visual_root.rotation.y = 0.0
			if current_world_id == 0:
				player.set_copy_ability("fire")
			elif current_world_id == 1:
				player.set_copy_ability("ice")
			else:
				player.set_copy_ability("spark")
			player.force_ability_demo = true
		elif _capture_frame == 28:
			get_viewport().get_texture().get_image().save_png(_capture_dir.path_join("v7_ability_w%d.png" % current_world_id))
			get_tree().quit(0)
