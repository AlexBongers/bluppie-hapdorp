extends CharacterBody3D
class_name BluppiePlayer

# Polished Pure 4-Button Kirby Controls:
#   A = Springen & Kirby-Zweven
#   B = Opzuigen / Ophappen (voelbaar & rustig; zuig vijanden op voor krachten!)
#   X = Strak recht Gouden Sterschot — OF:
#         • Vuur-Kracht: echte 3D Vlammen-Adem (ingedrukt houden!)
#         • IJs-Kracht: echte 3D IJs-Adem -> bevriest vijanden in schopbare IJsblokken!
#         • Bliksem-Kracht: knetterende 3D Bliksem-Koepel met vonken!
#   Y = Rol-Boost (schopt ijsblokken, beukt vijanden, vuur-dash!) + camera recht!

signal ate_item(item_name: String, points: int, tier: int, world_pos: Vector3, is_bonus: bool)
signal ate_enemy(enemy_name: String, points: int, ability: String, is_boss: bool, world_pos: Vector3)
signal ability_changed(ability_id: String, ability_title: String)
signal hearts_changed(hearts: int, max_hearts: int)
signal size_tier_changed(new_tier: int, tier_title: String, unlock_hint: String)
signal too_big_feedback(item_name: String, needed_tier: int, bites_left: int)
signal boss_shielded_feedback(boss_name: String)
signal hole_rescued()
signal input_mode_changed(using_gamepad: bool)

const TIER_THRESHOLDS := [0, 12, 32, 65]
const TIER_SCALES := [1.0, 1.32, 1.72, 2.25]
const TIER_TITLES := [
	"Kleine Snoeper",
	"Dikke Smuller",
	"Reuzen-Happer",
	"Wereldverslinder"
]
const TIER_UNLOCKS := [
	"Eet appels, snoep, kippen en vijanden!",
	"Nu ook bankjes, kisten, schatkisten en krabben!",
	"Nu ook bomen, auto's, lantaarns en zandkastelen!",
	"ALLES! Huisjes, reuzenrad, vuurtoren en de molen!"
]

const HOLE_POS := Vector2(18.0, 12.0)
const HOLE_RADIUS := 6.2
const WATER_LEVEL := -0.34

var audio: AudioManager
var settings: GameSettings
var touch_controls: TouchControls
var world_id: int = 0
var terrain_height_fn: Callable

var current_tier: int = 1
var growth_points: int = 0
var current_scale: float = 1.0
var target_scale: float = 1.0

var max_hearts: int = 5
var hearts: int = 5
var current_ability: String = ""    # "", "fire", "ice", "spark", "car", "cone"
var _is_mobile: bool = false
var _mouthful_timer: float = 0.0
var _cone_slam_state: int = 0       # 0 = none, 1 = flip rise, 2 = diving slam
var _cone_slam_timer: float = 0.0
var _car_rig: Node3D
var _victory_dance_mode: bool = false
var _victory_dance_t: float = 0.0
var _victory_confetti_cd: float = 0.0
var _hurt_invuln: float = 0.0
var _hurt_knockback: Vector3 = Vector3.ZERO

var playing_active: bool = false
var menu_wave_mode: bool = true
var is_inhaling: bool = false
var force_inhale: bool = false
var force_ability_demo: bool = false
var using_gamepad: bool = false

var visual_root: Node3D
var _hat_mount: Node3D
var _active_hat: Node3D
var _hat_scenes: Dictionary = {}
var _star_scene: PackedScene
var _shadow_blob: MeshInstance3D
var _compass_arrow: Node3D
var splash_particles: GPUParticles3D
var _was_in_water: bool = false
var _intro_duration: float = 0.0
var _intro_elapsed: float = 0.0
var _intro_from_pos: Vector3 = Vector3.ZERO
var _intro_from_look: Vector3 = Vector3.ZERO

# Distinct 3D Kirby Ability VFX rigs!
var _fire_cone: MeshInstance3D
var _fire_particles: GPUParticles3D
var _ice_cone: MeshInstance3D
var _ice_particles: GPUParticles3D
var _spark_dome: MeshInstance3D
var _spark_bolts_root: Node3D
var _ability_light: OmniLight3D
var _ability_active_timer: float = 0.0
var _ability_sfx_cd: float = 0.0
var _ability_hit_cd: float = 0.0

var bluppie_model: Node3D
var body_mesh: Node3D
var arm_l: Node3D
var arm_r: Node3D
var foot_l: Node3D
var foot_r: Node3D
var eye_l: Node3D
var eye_r: Node3D
var eye_hi_l: Node3D
var eye_hi_r: Node3D
var cheek_l: Node3D
var cheek_r: Node3D
var mouth_smile: Node3D
var mouth_open: Node3D
var hair_curl: Node3D
var scarf_tail_l: Node3D
var scarf_tail_r: Node3D
var suction_cone: MeshInstance3D
var suction_particles: GPUParticles3D
var run_dust: GPUParticles3D
var burst_particles: GPUParticles3D
var puff_particles: GPUParticles3D

var camera: Camera3D
var _cam_yaw: float = 0.0
var _cam_pitch: float = -0.28
var _cam_manual_cooldown: float = 0.0
var _cam_shake: float = 0.0
var _cam_glide_t: float = 1.0
var _cam_glide_from: Transform3D = Transform3D.IDENTITY

var _base_collider: CollisionShape3D
var _flutter_left: int = 4
var _walk_phase: float = 0.0
var _idle_time: float = 0.0
var _gulp_bounce: float = 0.0
var _joy_spin: float = 0.0
var _land_squash: float = 0.0
var _hover_puff: float = 0.0
var _was_on_floor: bool = true
var _too_big_cd: float = 0.0
var _boss_hint_cd: float = 0.0
var _spit_cd: float = 0.0
var _dash_cd: float = 0.0
var _dash_timer: float = 0.0
var _dash_dir: Vector3 = Vector3.FORWARD
var _step_sfx_timer: float = 0.0
var _blink_timer: float = 2.6
var _blink_dur: float = 0.0
var _in_hole_rescue: bool = false
var _hole_rescue_timer: float = 0.0
var _spring_cd: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer: float = 0.0
var _turn_bank: float = 0.0
var _prev_facing_yaw: float = 0.0
var _smooth_roll_x: float = 0.0
var _smooth_spin_y: float = 0.0

var _prev_jump_down: bool = false
var _prev_spit_down: bool = false
var _prev_dash_down: bool = false

var _arm_l_base_pos: Vector3
var _arm_r_base_pos: Vector3
var _foot_l_base_pos: Vector3
var _foot_r_base_pos: Vector3
var _eye_l_base_scale: Vector3 = Vector3.ONE
var _eye_r_base_scale: Vector3 = Vector3.ONE
var _body_base_scale: Vector3 = Vector3.ONE
var _curl_base_pos: Vector3 = Vector3.ZERO


func _ready() -> void:
	_is_mobile = GameSettings.is_mobile_device()
	collision_layer = 4
	collision_mask = 1 | 2 | 16
	floor_max_angle = deg_to_rad(52.0)

	_base_collider = CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.58
	_base_collider.shape = sph
	_base_collider.position = Vector3(0.0, 0.58, 0.0)
	add_child(_base_collider)

	visual_root = Node3D.new()
	visual_root.name = "VisualRoot"
	add_child(visual_root)

	var model_scene: PackedScene = load("res://assets/models/bluppie.glb")
	if model_scene:
		bluppie_model = model_scene.instantiate()
		visual_root.add_child(bluppie_model)
		_enable_shadows(bluppie_model)
		_bind_parts()

	_hat_mount = Node3D.new()
	_hat_mount.name = "HatMount"
	_hat_mount.position = Vector3(0.0, 1.08, 0.0)
	visual_root.add_child(_hat_mount)

	for hkey in ["fire", "ice", "spark"]:
		var hp := "res://assets/models/hat_%s.glb" % hkey
		if ResourceLoader.exists(hp):
			_hat_scenes[hkey] = load(hp)
	if ResourceLoader.exists("res://assets/models/star_projectile.glb"):
		_star_scene = load("res://assets/models/star_projectile.glb")

	_build_ground_shadow_blob()
	_build_compass_arrow()
	_build_suction_cone()
	_build_ability_vfx_rigs()
	_build_car_mouth_rig()
	_build_particles()
	if settings:
		apply_bluppie_color(settings.get_bluppie_color())

	camera = Camera3D.new()
	camera.name = "KirbyPlayCamera"
	camera.fov = 56.0
	camera.near = 0.1
	camera.far = 360.0
	camera.top_level = true
	add_child(camera)

	using_gamepad = Input.get_connected_joypads().size() > 0


func _build_ground_shadow_blob() -> void:
	_shadow_blob = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.62
	disc.bottom_radius = 0.62
	disc.height = 0.02
	disc.radial_segments = 12
	disc.rings = 1
	var shmat := StandardMaterial3D.new()
	shmat.albedo_color = Color(0.04, 0.08, 0.18, 0.34)
	shmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material = shmat
	_shadow_blob.mesh = disc
	_shadow_blob.top_level = true
	_shadow_blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow_blob)


func _build_compass_arrow() -> void:
	# Sleek glowing golden 3D floor chevron orbiting Bluppie's feet when <= 12 targets remain (ZERO text!)
	_compass_arrow = Node3D.new()
	_compass_arrow.visible = false
	var chevron := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.46, 0.62, 0.14)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.86, 0.18)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.80, 0.12)
	mat.emission_energy_multiplier = 2.2
	pm.material = mat
	chevron.mesh = pm
	chevron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chevron.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	chevron.position = Vector3(0.0, 0.30, -1.35)
	_compass_arrow.add_child(chevron)
	add_child(_compass_arrow)


func update_compass_target(has_target: bool, target_pos: Vector3) -> void:
	if not _compass_arrow:
		return
	if not has_target or not playing_active:
		_compass_arrow.visible = false
		return
	_compass_arrow.visible = true
	var to_t := target_pos - global_position
	to_t.y = 0.0
	if to_t.length() > 0.5:
		var ang := atan2(-to_t.x, -to_t.z)
		_compass_arrow.rotation.y = lerp_angle(_compass_arrow.rotation.y, ang, 0.18)
	_compass_arrow.position.y = 0.08 + sin(_idle_time * 5.0) * 0.06
	_compass_arrow.scale = Vector3.ONE * clampf(current_scale, 1.0, 1.8)


func apply_bluppie_color(col: Color) -> void:
	# Tint Bluppie's body, arms & bouncy hair tuft live to the child's chosen favorite color!
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = col
	body_mat.roughness = 0.78 if _is_mobile else 0.28
	body_mat.metallic = 0.0
	if _is_mobile:
		body_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
		body_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var tuft_mat := StandardMaterial3D.new()
	tuft_mat.albedo_color = col.lightened(0.14)
	tuft_mat.roughness = 0.78 if _is_mobile else 0.26
	if _is_mobile:
		tuft_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
		tuft_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	for part in [body_mesh, arm_l, arm_r]:
		if part is MeshInstance3D:
			(part as MeshInstance3D).material_override = body_mat
		elif part != null:
			for c in part.get_children():
				if c is MeshInstance3D:
					(c as MeshInstance3D).material_override = body_mat
	if bluppie_model:
		for tname in ["HairCurl", "TuftPivot", "TuftMain", "TuftTip", "TuftSmall"]:
			var tn := bluppie_model.find_child(tname, true, false)
			if tn is MeshInstance3D:
				(tn as MeshInstance3D).material_override = tuft_mat
			elif tn != null:
				for c in tn.get_children():
					if c is MeshInstance3D:
						(c as MeshInstance3D).material_override = tuft_mat


func start_intro_flyin(from_pos: Vector3, from_look: Vector3, duration: float = 1.45) -> void:
	_intro_from_pos = from_pos
	_intro_from_look = from_look
	_intro_duration = duration
	_intro_elapsed = 0.0
	_cam_glide_t = 1.0
	if camera:
		camera.global_position = from_pos
		camera.look_at(from_look, Vector3.UP)


func _build_ability_vfx_rigs() -> void:
	var breath_shader: Shader = load("res://shaders/ability_breath.gdshader")

	# 1. FIRE BREATH: Swirling billowing 3D Dragon-Flame Cone fanning OUTWARD from Bluppie's mouth!
	_fire_cone = MeshInstance3D.new()
	var fcyl := CylinderMesh.new()
	fcyl.bottom_radius = 0.24   # Near Bluppie's mouth (+Z after -90 X rot)
	fcyl.top_radius = 1.75      # Wide roaring flame front (-Z forward!)
	fcyl.height = 5.4
	fcyl.radial_segments = 16
	fcyl.rings = 6
	fcyl.cap_top = false
	fcyl.cap_bottom = false
	_fire_cone.mesh = fcyl
	var fmat := ShaderMaterial.new()
	fmat.shader = breath_shader
	fmat.set_shader_parameter("ability_mode", 0)
	_fire_cone.material_override = fmat
	_fire_cone.position = Vector3(0.0, 0.62, -3.25)
	_fire_cone.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_fire_cone.visible = false
	_fire_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual_root.add_child(_fire_cone)

	_fire_particles = GPUParticles3D.new()
	_fire_particles.amount = 14 if _is_mobile else 36
	_fire_particles.lifetime = 0.42
	_fire_particles.emitting = false
	_fire_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fire_particles.position = Vector3(0.0, 0.60, -0.7)
	var fpm := ParticleProcessMaterial.new()
	fpm.direction = Vector3(0.0, 0.08, -1.0)
	fpm.spread = 22.0
	fpm.initial_velocity_min = 9.0
	fpm.initial_velocity_max = 15.5
	fpm.gravity = Vector3(0.0, 3.2, 0.0)
	fpm.scale_min = 0.14
	fpm.scale_max = 0.34
	_fire_particles.process_material = fpm
	var fsp := SphereMesh.new()
	fsp.radius = 0.48
	fsp.height = 0.96
	fsp.radial_segments = 6
	fsp.rings = 3
	var fsm := StandardMaterial3D.new()
	fsm.albedo_color = Color(1.0, 0.72, 0.16)
	fsm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fsp.material = fsm
	_fire_particles.draw_pass_1 = fsp
	visual_root.add_child(_fire_particles)

	# 2. ICE BREATH: Shimmering Crystalline Frost-Blizzard Cone fanning OUTWARD from Bluppie's mouth!
	_ice_cone = MeshInstance3D.new()
	var icyl := CylinderMesh.new()
	icyl.bottom_radius = 0.22   # Near Bluppie's mouth
	icyl.top_radius = 1.85      # Wide sparkling frost blizzard ahead!
	icyl.height = 5.6
	icyl.radial_segments = 16
	icyl.rings = 6
	icyl.cap_top = false
	icyl.cap_bottom = false
	_ice_cone.mesh = icyl
	var imat := ShaderMaterial.new()
	imat.shader = breath_shader
	imat.set_shader_parameter("ability_mode", 1)
	_ice_cone.material_override = imat
	_ice_cone.position = Vector3(0.0, 0.62, -3.35)
	_ice_cone.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_ice_cone.visible = false
	_ice_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual_root.add_child(_ice_cone)

	_ice_particles = GPUParticles3D.new()
	_ice_particles.amount = 14 if _is_mobile else 36
	_ice_particles.lifetime = 0.48
	_ice_particles.emitting = false
	_ice_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ice_particles.position = Vector3(0.0, 0.60, -0.7)
	var ipm := ParticleProcessMaterial.new()
	ipm.direction = Vector3(0.0, 0.02, -1.0)
	ipm.spread = 24.0
	ipm.initial_velocity_min = 8.5
	ipm.initial_velocity_max = 14.0
	ipm.gravity = Vector3(0.0, -0.8, 0.0)
	ipm.scale_min = 0.12
	ipm.scale_max = 0.26
	_ice_particles.process_material = ipm
	var ipr := PrismMesh.new()
	ipr.size = Vector3(0.55, 0.55, 0.55)
	var ism := StandardMaterial3D.new()
	ism.albedo_color = Color(0.76, 0.96, 1.0)
	ism.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ipr.material = ism
	_ice_particles.draw_pass_1 = ipr
	visual_root.add_child(_ice_particles)

	# 3. SPARK PLASMA DOME: Crackling 3D electric sphere + jagged lightning arcs radiating around Bluppie!
	_spark_dome = MeshInstance3D.new()
	var s_sph := SphereMesh.new()
	s_sph.radius = 2.95
	s_sph.height = 5.90
	s_sph.radial_segments = 18
	s_sph.rings = 10
	_spark_dome.mesh = s_sph
	var smat := ShaderMaterial.new()
	smat.shader = breath_shader
	smat.set_shader_parameter("ability_mode", 2)
	_spark_dome.material_override = smat
	_spark_dome.position = Vector3(0.0, 0.65, 0.0)
	_spark_dome.visible = false
	_spark_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual_root.add_child(_spark_dome)

	_spark_bolts_root = Node3D.new()
	_spark_bolts_root.position = Vector3(0.0, 0.65, 0.0)
	_spark_bolts_root.visible = false
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.95, 0.30)
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.92, 0.22)
	bmat.emission_energy_multiplier = 3.2
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(6):
		var a := i * TAU / 6.0
		var bolt := Node3D.new()
		bolt.rotation.y = a
		for seg_idx in range(3):
			var seg := MeshInstance3D.new()
			var bx := BoxMesh.new()
			bx.size = Vector3(0.11, 0.11, 1.05)
			bx.material = bmat
			seg.mesh = bx
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			seg.position = Vector3((0.28 if seg_idx % 2 == 0 else -0.22), sin(float(seg_idx) * 2.0) * 0.28, -0.95 - float(seg_idx) * 0.85)
			seg.rotation.y = 0.42 if seg_idx % 2 == 0 else -0.42
			bolt.add_child(seg)
		_spark_bolts_root.add_child(bolt)
	visual_root.add_child(_spark_bolts_root)

	# Shared dynamic glow light illuminating ground & targets during abilities (desktop only — zero mobile point lights!)
	if not _is_mobile:
		_ability_light = OmniLight3D.new()
		_ability_light.light_energy = 0.0
		_ability_light.omni_range = 10.5
		_ability_light.position = Vector3(0.0, 1.1, -1.5)
		visual_root.add_child(_ability_light)


func _build_car_mouth_rig() -> void:
	# Adorable Kirby-and-the-Forgotten-Land Car-Mouth Turbo accessories (bumper, headlights, spoiler, wheels)!
	_car_rig = Node3D.new()
	_car_rig.name = "CarMouthRig"
	_car_rig.visible = false

	var chrome_mat := StandardMaterial3D.new()
	chrome_mat.albedo_color = Color(0.92, 0.95, 1.0)
	chrome_mat.roughness = 0.22
	chrome_mat.metallic = 0.35

	var red_mat := StandardMaterial3D.new()
	red_mat.albedo_color = Color(0.96, 0.24, 0.34)
	red_mat.roughness = 0.28

	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_color = Color(0.14, 0.16, 0.20)
	tire_mat.roughness = 0.80

	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(1.0, 0.96, 0.65)
	head_mat.emission_enabled = true
	head_mat.emission = Color(1.0, 0.90, 0.35)
	head_mat.emission_energy_multiplier = 2.2

	# Glossy red mini-racer lower chassis hugging Bluppie so his cute face beams right above the hood!
	var chassis := MeshInstance3D.new()
	var chm := BoxMesh.new()
	chm.size = Vector3(1.22, 0.28, 1.48)
	chm.material = red_mat
	chassis.mesh = chm
	chassis.position = Vector3(0.0, 0.26, -0.02)
	chassis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_car_rig.add_child(chassis)

	# Glossy front chrome bumper
	var bumper := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.28, 0.16, 0.22)
	bm.material = chrome_mat
	bumper.mesh = bm
	bumper.position = Vector3(0.0, 0.22, -0.82)
	bumper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_car_rig.add_child(bumper)

	# Glowing twin Kirby-car headlights
	var hsp := SphereMesh.new()
	hsp.radius = 0.13
	hsp.height = 0.26
	hsp.radial_segments = 10
	hsp.rings = 6
	hsp.material = head_mat
	for sx_v in [-0.44, 0.44]:
		var hl := MeshInstance3D.new()
		hl.mesh = hsp
		hl.position = Vector3(float(sx_v), 0.36, -0.78)
		hl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_car_rig.add_child(hl)

	# Cute rear racing spoiler wing!
	var wing := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(1.20, 0.10, 0.28)
	wm.material = red_mat
	wing.mesh = wm
	wing.position = Vector3(0.0, 0.84, 0.68)
	wing.rotation_degrees = Vector3(14.0, 0.0, 0.0)
	wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_car_rig.add_child(wing)

	# 4 chunky mini wheels tucked under Bluppie's stretched body
	var wcy := CylinderMesh.new()
	wcy.top_radius = 0.20
	wcy.bottom_radius = 0.20
	wcy.height = 0.16
	wcy.radial_segments = 12
	wcy.material = tire_mat
	for wpos in [Vector3(-0.62, 0.20, -0.46), Vector3(0.62, 0.20, -0.46), Vector3(-0.62, 0.20, 0.46), Vector3(0.62, 0.20, 0.46)]:
		var wh := MeshInstance3D.new()
		wh.mesh = wcy
		wh.position = wpos
		wh.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		wh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_car_rig.add_child(wh)

	visual_root.add_child(_car_rig)


func _build_cone_mouth_hat() -> Node3D:
	# Stylized Kirby-and-the-Forgotten-Land giant bright orange traffic cone on Bluppie's head!
	var root := Node3D.new()
	var orange_mat := StandardMaterial3D.new()
	orange_mat.albedo_color = Color(1.0, 0.46, 0.08)
	orange_mat.roughness = 0.34

	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = Color(0.98, 0.98, 1.0)
	stripe_mat.roughness = 0.25
	stripe_mat.emission_enabled = true
	stripe_mat.emission = Color(0.95, 0.96, 1.0)
	stripe_mat.emission_energy_multiplier = 0.35

	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.86, 0.10, 0.86)
	bm.material = orange_mat
	base.mesh = bm
	base.position = Vector3(0.0, 0.02, 0.0)
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(base)

	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.07
	cm.bottom_radius = 0.36
	cm.height = 0.98
	cm.radial_segments = 14
	cm.material = orange_mat
	cone.mesh = cm
	cone.position = Vector3(0.0, 0.52, 0.0)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cone)

	var stripe := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.19
	sm.bottom_radius = 0.27
	sm.height = 0.22
	sm.radial_segments = 14
	sm.material = stripe_mat
	stripe.mesh = sm
	stripe.position = Vector3(0.0, 0.48, 0.0)
	stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(stripe)
	return root


func start_victory_dance() -> void:
	_victory_dance_mode = true
	_victory_dance_t = 0.0
	_victory_confetti_cd = 0.05
	playing_active = false
	is_inhaling = false
	_ability_active_timer = 0.0
	_cone_slam_state = 0
	_hide_ability_vfx()
	if suction_cone:
		suction_cone.visible = false
	if suction_particles:
		suction_particles.emitting = false
	if run_dust:
		run_dust.emitting = false
	velocity = Vector3.ZERO
	if burst_particles:
		burst_particles.restart()


func start_camera_glide_from(from_xform: Transform3D) -> void:
	_cam_glide_from = from_xform
	_cam_glide_t = 0.0
	if camera:
		camera.global_transform = from_xform


func trigger_spring_launch(pad_pos: Vector3) -> void:
	if _spring_cd > 0.0:
		return
	_spring_cd = 0.55
	velocity.y = 17.8 + (current_scale - 1.0) * 1.8
	_flutter_left = 4
	_joy_spin = TAU * 2.0
	_gulp_bounce = 0.9
	burst_particles.restart()
	puff_particles.restart()
	add_camera_shake(0.28)
	_rumble(0.45, 0.55, 0.20)
	if audio:
		audio.play_sfx("hole_launch", 1.25, -2.5)


func _enable_shadows(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var main_body := mi.name in ["BodyMesh", "Arm_L", "Arm_R", "Foot_L", "Foot_R"]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (main_body or not _is_mobile) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.name in ["EyeMesh_L", "EyeMesh_R", "Foot_L", "Foot_R", "MouthSmile", "MouthOpenMesh", "ScarfTail_L", "ScarfTail_R", "BodyDecor"] and EdibleItem.shared_prop_mat != null:
			mi.material_override = EdibleItem.shared_prop_mat
	for c in node.get_children():
		_enable_shadows(c)


func _bind_parts() -> void:
	body_mesh = bluppie_model.find_child("BodyMesh", true, false) as Node3D
	arm_l = bluppie_model.find_child("Arm_L", true, false) as Node3D
	arm_r = bluppie_model.find_child("Arm_R", true, false) as Node3D
	foot_l = bluppie_model.find_child("Foot_L", true, false) as Node3D
	foot_r = bluppie_model.find_child("Foot_R", true, false) as Node3D
	eye_l = bluppie_model.find_child("Eye_L", true, false) as Node3D
	eye_r = bluppie_model.find_child("Eye_R", true, false) as Node3D
	eye_hi_l = bluppie_model.find_child("EyeHi_L", true, false) as Node3D
	eye_hi_r = bluppie_model.find_child("EyeHi_R", true, false) as Node3D
	cheek_l = bluppie_model.find_child("Cheek_L", true, false) as Node3D
	cheek_r = bluppie_model.find_child("Cheek_R", true, false) as Node3D
	mouth_smile = bluppie_model.find_child("MouthSmile", true, false) as Node3D
	mouth_open = bluppie_model.find_child("MouthOpen", true, false) as Node3D
	hair_curl = bluppie_model.find_child("HairCurl", true, false) as Node3D
	scarf_tail_l = bluppie_model.find_child("ScarfTail_L", true, false) as Node3D
	scarf_tail_r = bluppie_model.find_child("ScarfTail_R", true, false) as Node3D

	if body_mesh:
		_body_base_scale = body_mesh.scale
	if arm_l:
		_arm_l_base_pos = arm_l.position
	if arm_r:
		_arm_r_base_pos = arm_r.position
	if foot_l:
		_foot_l_base_pos = foot_l.position
	if foot_r:
		_foot_r_base_pos = foot_r.position
	if eye_l:
		_eye_l_base_scale = eye_l.scale
	if eye_r:
		_eye_r_base_scale = eye_r.scale
	if hair_curl:
		_curl_base_pos = hair_curl.position
	if mouth_open:
		mouth_open.visible = false


func set_copy_ability(ability_id: String) -> void:
	current_ability = ability_id
	_cone_slam_state = 0
	_mouthful_timer = 0.0
	if _active_hat:
		_active_hat.queue_free()
		_active_hat = null
	if _car_rig:
		_car_rig.visible = (ability_id == "car")

	if ability_id == "cone":
		_active_hat = _build_cone_mouth_hat()
		_hat_mount.add_child(_active_hat)
		_mouthful_timer = 10.5
	elif ability_id == "car":
		_mouthful_timer = 10.5
	elif ability_id != "" and _hat_scenes.has(ability_id):
		var sc: PackedScene = _hat_scenes[ability_id]
		_active_hat = sc.instantiate()
		_active_hat.scale = Vector3.ONE * 1.12
		_hat_mount.add_child(_active_hat)
		for hc in _active_hat.get_children():
			if hc is MeshInstance3D:
				(hc as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if EdibleItem.shared_prop_mat != null:
					(hc as MeshInstance3D).material_override = EdibleItem.shared_prop_mat

	var title := ""
	match ability_id:
		"fire":
			title = "Vlammen-Adem"
		"ice":
			title = "IJs-Adem"
		"spark":
			title = "Bliksem-Koepel"
		"car":
			title = "Auto-Turbo"
		"cone":
			title = "Pion-Stamp"
	ability_changed.emit(ability_id, title)


func heal_heart(amount: int = 1) -> void:
	if hearts < max_hearts:
		hearts = mini(max_hearts, hearts + amount)
		hearts_changed.emit(hearts, max_hearts)


func _take_enemy_bump(from_pos: Vector3) -> void:
	if _hurt_invuln > 0.0 or _in_hole_rescue or not playing_active:
		return
	_hurt_invuln = 1.85
	hearts = maxi(0, hearts - 1)
	hearts_changed.emit(hearts, max_hearts)
	add_camera_shake(0.38)
	_rumble(0.45, 0.62, 0.22)
	if audio:
		audio.play_sfx("hurt_boing", randf_range(0.95, 1.10), -2.5)

	var away := global_position - from_pos
	away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else Vector3.BACK
	_hurt_knockback = away * 9.0
	velocity.y = 5.6
	_gulp_bounce = 0.65

	if current_ability != "":
		set_copy_ability("")

	if hearts <= 0:
		hearts = max_hearts
		hearts_changed.emit(hearts, max_hearts)
		global_position = Vector3(0.0, 2.2, 9.4)
		velocity = Vector3.ZERO
		_hurt_knockback = Vector3.ZERO
		_joy_spin = TAU
		burst_particles.restart()


func _build_suction_cone() -> void:
	suction_cone = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.bottom_radius = 0.22    # Narrow at Bluppie's mouth
	cyl.top_radius = 1.95       # Wide wind vortex ahead!
	cyl.height = 5.2
	cyl.radial_segments = 16
	cyl.rings = 4
	cyl.cap_top = false
	cyl.cap_bottom = false
	suction_cone.mesh = cyl

	var smat := ShaderMaterial.new()
	smat.shader = load("res://shaders/suction_vortex.gdshader")
	suction_cone.material_override = smat
	suction_cone.position = Vector3(0.0, 0.58, -3.15)
	suction_cone.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	suction_cone.visible = false
	suction_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual_root.add_child(suction_cone)


func _build_particles() -> void:
	# CRITICAL MOBILE OPTIMIZATION: 24-triangle low-poly particle spheres (vs default 4,224 tris!) + ZERO shadow casting!
	suction_particles = GPUParticles3D.new()
	suction_particles.amount = 12 if _is_mobile else 28
	suction_particles.lifetime = 0.45
	suction_particles.emitting = false
	suction_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	suction_particles.position = Vector3(0.0, 0.58, -3.6)
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pmat.emission_sphere_radius = 1.65
	pmat.direction = Vector3(0.0, 0.0, 1.0)
	pmat.spread = 15.0
	pmat.initial_velocity_min = 6.8
	pmat.initial_velocity_max = 10.0
	pmat.gravity = Vector3.ZERO
	pmat.scale_min = 0.07
	pmat.scale_max = 0.15
	suction_particles.process_material = pmat
	var spm := SphereMesh.new()
	spm.radius = 0.5
	spm.height = 1.0
	spm.radial_segments = 6
	spm.rings = 3
	var pmesh_mat := StandardMaterial3D.new()
	pmesh_mat.albedo_color = Color(0.86, 0.97, 1.0, 0.92)
	pmesh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spm.material = pmesh_mat
	suction_particles.draw_pass_1 = spm
	visual_root.add_child(suction_particles)

	run_dust = GPUParticles3D.new()
	run_dust.amount = 6 if _is_mobile else 14
	run_dust.lifetime = 0.42
	run_dust.emitting = false
	run_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	run_dust.position = Vector3(0.0, 0.12, 0.35)
	var dmat := ParticleProcessMaterial.new()
	dmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	dmat.emission_sphere_radius = 0.26
	dmat.direction = Vector3(0.0, 1.0, 0.6)
	dmat.spread = 38.0
	dmat.initial_velocity_min = 0.6
	dmat.initial_velocity_max = 1.6
	dmat.gravity = Vector3(0.0, 0.8, 0.0)
	dmat.scale_min = 0.10
	dmat.scale_max = 0.24
	run_dust.process_material = dmat
	var dsp := SphereMesh.new()
	dsp.radius = 0.5
	dsp.height = 1.0
	dsp.radial_segments = 6
	dsp.rings = 3
	var dsmat := StandardMaterial3D.new()
	dsmat.albedo_color = Color(0.96, 0.96, 0.92, 0.72)
	dsmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dsmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dsp.material = dsmat
	run_dust.draw_pass_1 = dsp
	visual_root.add_child(run_dust)

	burst_particles = GPUParticles3D.new()
	burst_particles.amount = 14 if _is_mobile else 30
	burst_particles.lifetime = 0.85
	burst_particles.one_shot = true
	burst_particles.explosiveness = 0.92
	burst_particles.emitting = false
	burst_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst_particles.position = Vector3(0.0, 0.85, 0.0)
	var bmat := ParticleProcessMaterial.new()
	bmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	bmat.emission_sphere_radius = 0.42
	bmat.direction = Vector3(0.0, 1.0, 0.0)
	bmat.spread = 125.0
	bmat.initial_velocity_min = 4.4
	bmat.initial_velocity_max = 9.4
	bmat.gravity = Vector3(0.0, -9.8, 0.0)
	bmat.scale_min = 0.12
	bmat.scale_max = 0.28
	burst_particles.process_material = bmat
	var bmesh := PrismMesh.new()
	bmesh.size = Vector3(0.6, 0.6, 0.6)
	var bsmat := StandardMaterial3D.new()
	bsmat.albedo_color = Color(1.0, 0.88, 0.22)
	bsmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmesh.material = bsmat
	burst_particles.draw_pass_1 = bmesh
	visual_root.add_child(burst_particles)

	puff_particles = GPUParticles3D.new()
	puff_particles.amount = 6 if _is_mobile else 14
	puff_particles.lifetime = 0.45
	puff_particles.one_shot = true
	puff_particles.explosiveness = 0.95
	puff_particles.emitting = false
	puff_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puff_particles.position = Vector3(0.0, 0.14, 0.0)
	var pfmat := ParticleProcessMaterial.new()
	pfmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pfmat.emission_ring_radius = 0.42
	pfmat.emission_ring_inner_radius = 0.12
	pfmat.emission_ring_height = 0.08
	pfmat.direction = Vector3(0.0, -0.2, 0.0)
	pfmat.spread = 85.0
	pfmat.initial_velocity_min = 2.2
	pfmat.initial_velocity_max = 3.8
	pfmat.gravity = Vector3(0.0, 0.5, 0.0)
	pfmat.scale_min = 0.16
	pfmat.scale_max = 0.30
	puff_particles.process_material = pfmat
	puff_particles.draw_pass_1 = dsp
	visual_root.add_child(puff_particles)

	# 5. Lively Water / Milkshake Splash Droplet Ring!
	splash_particles = GPUParticles3D.new()
	splash_particles.amount = 10 if _is_mobile else 22
	splash_particles.lifetime = 0.65
	splash_particles.one_shot = true
	splash_particles.explosiveness = 0.92
	splash_particles.emitting = false
	splash_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	splash_particles.position = Vector3(0.0, 0.12, 0.0)
	var spmat := ParticleProcessMaterial.new()
	spmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	spmat.emission_ring_radius = 0.55
	spmat.emission_ring_inner_radius = 0.20
	spmat.emission_ring_height = 0.08
	spmat.direction = Vector3(0.0, 1.0, 0.0)
	spmat.spread = 48.0
	spmat.initial_velocity_min = 3.2
	spmat.initial_velocity_max = 6.2
	spmat.gravity = Vector3(0.0, -14.0, 0.0)
	spmat.scale_min = 0.14
	spmat.scale_max = 0.28
	splash_particles.process_material = spmat
	var drop_m := SphereMesh.new()
	drop_m.radius = 0.45
	drop_m.height = 0.90
	drop_m.radial_segments = 6
	drop_m.rings = 3
	var drop_mat := StandardMaterial3D.new()
	drop_mat.albedo_color = Color(1.0, 0.72, 0.86, 0.92) if world_id == 1 else Color(0.58, 0.94, 1.0, 0.92)
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_m.material = drop_mat
	splash_particles.draw_pass_1 = drop_m
	visual_root.add_child(splash_particles)


func _set_input_mode(gamepad: bool) -> void:
	if using_gamepad != gamepad:
		using_gamepad = gamepad
		input_mode_changed.emit(using_gamepad)


func _rumble(weak: float, strong: float, duration: float) -> void:
	if settings and not settings.rumble_enabled:
		return
	var pads := Input.get_connected_joypads()
	if pads.size() > 0:
		Input.start_joy_vibration(pads[0], clampf(weak, 0.0, 1.0), clampf(strong, 0.0, 1.0), duration)


func add_camera_shake(amount: float) -> void:
	_cam_shake = minf(1.0, _cam_shake + amount)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.35):
		_set_input_mode(true)
	elif event is InputEventKey or event is InputEventMouseButton:
		_set_input_mode(false)
	if not playing_active:
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var sens := 0.0032 * (settings.camera_sensitivity if settings else 1.0)
		var inv_y := -1.0 if (settings and settings.invert_y) else 1.0
		_cam_yaw -= event.relative.x * sens
		_cam_pitch = clampf(_cam_pitch - event.relative.y * sens * inv_y, -0.78, 0.22)
		_cam_manual_cooldown = 1.6


func _read_gamepad_stick(pad: int, axis_x: JoyAxis, axis_y: JoyAxis, deadzone: float = 0.16) -> Vector2:
	var v := Vector2(Input.get_joy_axis(pad, axis_x), Input.get_joy_axis(pad, axis_y))
	var mag := v.length()
	if mag < deadzone:
		return Vector2.ZERO
	var scaled := (mag - deadzone) / (1.0 - deadzone)
	return v.normalized() * clampf(scaled, 0.0, 1.0)


func _update_ground_shadow() -> void:
	if not _shadow_blob:
		return
	var gy := global_position.y
	if terrain_height_fn.is_valid():
		gy = float(terrain_height_fn.call(global_position.x, global_position.z))
	gy = maxf(gy, WATER_LEVEL)
	var height_above := maxf(0.0, global_position.y - gy)
	_shadow_blob.global_position = Vector3(global_position.x, gy + 0.04, global_position.z)
	var s := current_scale * clampf(1.0 - height_above * 0.075, 0.35, 1.05)
	_shadow_blob.scale = Vector3(s, 1.0, s)


func _physics_process(delta: float) -> void:
	_idle_time += delta
	if _too_big_cd > 0.0:
		_too_big_cd -= delta
	if _boss_hint_cd > 0.0:
		_boss_hint_cd -= delta
	if _spit_cd > 0.0:
		_spit_cd -= delta
	if _dash_cd > 0.0:
		_dash_cd -= delta
	if _dash_timer > 0.0:
		_dash_timer -= delta
	if _spring_cd > 0.0:
		_spring_cd -= delta
	if _coyote_timer > 0.0:
		_coyote_timer -= delta
	if _jump_buffer > 0.0:
		_jump_buffer -= delta
	if _ability_sfx_cd > 0.0:
		_ability_sfx_cd -= delta
	if _ability_hit_cd > 0.0:
		_ability_hit_cd -= delta
	if _hurt_invuln > 0.0:
		_hurt_invuln -= delta
		if bluppie_model:
			bluppie_model.visible = int(_hurt_invuln * 16.0) % 2 == 0 or _hurt_invuln <= 0.0
	elif bluppie_model and not bluppie_model.visible:
		bluppie_model.visible = true
	if _cam_manual_cooldown > 0.0:
		_cam_manual_cooldown -= delta
	if _cam_shake > 0.0:
		_cam_shake = maxf(0.0, _cam_shake - delta * 2.8)

	if absf(current_scale - target_scale) > 0.001:
		current_scale = lerpf(current_scale, target_scale, minf(1.0, delta * 5.0))
		visual_root.scale = Vector3.ONE * current_scale
		_base_collider.scale = Vector3.ONE * current_scale
		_base_collider.position = Vector3(0.0, 0.58 * current_scale, 0.0)

	if _victory_dance_mode:
		_victory_dance_t += delta
		_victory_confetti_cd -= delta
		if _victory_confetti_cd <= 0.0:
			_victory_confetti_cd = 0.85
			if burst_particles:
				burst_particles.restart()
		velocity = Vector3.ZERO
		# Turn Bluppie toward the camera & do the signature joyful Kirby Victory Dance!
		var dance_spin := sin(_victory_dance_t * 2.2) * 0.35 + (TAU * clampf((_victory_dance_t - 0.35) * 1.4, 0.0, 1.0))
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, _cam_yaw + PI + dance_spin, minf(1.0, delta * 9.0))
		if bluppie_model:
			bluppie_model.position.y = absf(sin(_victory_dance_t * 7.2)) * 0.44
			bluppie_model.rotation.x = 0.0
			bluppie_model.rotation.y = 0.0
			bluppie_model.rotation.z = sin(_victory_dance_t * 7.2) * 0.16
		if mouth_smile:
			mouth_smile.visible = true
		if mouth_open:
			mouth_open.visible = false
		if arm_l and arm_r:
			var wave_h := 0.26 + sin(_victory_dance_t * 11.0) * 0.08
			arm_l.position = _arm_l_base_pos + Vector3(-0.02, wave_h, -0.04)
			arm_r.position = _arm_r_base_pos + Vector3(0.02, wave_h, -0.04)
			arm_l.rotation = Vector3(0.0, 0.0, 0.85 + sin(_victory_dance_t * 11.0) * 0.32)
			arm_r.rotation = Vector3(0.0, 0.0, -0.85 - sin(_victory_dance_t * 11.0) * 0.32)
		if body_mesh:
			var bsc := 1.0 + absf(sin(_victory_dance_t * 7.2)) * 0.08
			body_mesh.scale = _body_base_scale * Vector3(1.0 / sqrt(bsc), bsc, 1.0 / sqrt(bsc))
		_update_blink(delta)
		_update_ground_shadow()
		_update_kirby_camera(delta)
		return

	if menu_wave_mode and not playing_active:
		velocity = Vector3.ZERO
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, PI + 0.18, minf(1.0, delta * 4.0))
		_animate_bluppie_menu_wave(delta)
		_update_blink(delta)
		_update_ground_shadow()
		_update_kirby_camera(delta)
		return

	if _in_hole_rescue:
		_hole_rescue_timer -= delta
		velocity.y -= 18.0 * delta
		move_and_slide()
		if _hole_rescue_timer <= 0.0:
			_in_hole_rescue = false
			global_position = Vector3(HOLE_POS.x, -1.5, HOLE_POS.y)
			var to_plaza := Vector3(-HOLE_POS.x, 0.0, -HOLE_POS.y).normalized()
			velocity = to_plaza * 11.5 + Vector3.UP * 16.5
			_joy_spin = TAU
			add_camera_shake(0.55)
			_rumble(0.55, 0.80, 0.32)
			if audio:
				audio.play_sfx("hole_launch", 1.0, -2.0)
			burst_particles.restart()
			hole_rescued.emit()
		_update_ground_shadow()
		_update_kirby_camera(delta)
		return

	var d_hole := Vector2(global_position.x, global_position.z).distance_to(HOLE_POS)
	if d_hole < HOLE_RADIUS + 0.6 and global_position.y < -6.2:
		_in_hole_rescue = true
		_hole_rescue_timer = 0.55
		_rumble(0.3, 0.45, 0.3)
		if audio:
			audio.play_sfx("hole_fall", 1.08, -2.5)
		return

	# --- PURE 4-BUTTON XBOX KIRBY CONTROLS ---
	var move_in := Vector2.ZERO
	var want_inhale := false
	var jump_down := false
	var x_down := false
	var dash_down := false

	var pads := Input.get_connected_joypads()
	var has_pad := pads.size() > 0

	if playing_active:
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			move_in.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			move_in.y += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			move_in.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			move_in.x += 1.0

		var sens_mult := settings.camera_sensitivity if settings else 1.0
		var inv_y := -1.0 if (settings and settings.invert_y) else 1.0

		if Input.is_key_pressed(KEY_Z):
			_cam_yaw += 2.0 * sens_mult * delta
			_cam_manual_cooldown = 1.0
		if Input.is_key_pressed(KEY_C):
			_cam_yaw -= 2.0 * sens_mult * delta
			_cam_manual_cooldown = 1.0

		want_inhale = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_E)
		jump_down = Input.is_key_pressed(KEY_SPACE)
		x_down = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_key_pressed(KEY_Q)
		dash_down = Input.is_key_pressed(KEY_SHIFT)

		for pad_id in pads:
			var lstick := _read_gamepad_stick(pad_id, JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, 0.16)
			if lstick.length_squared() > 0.001:
				move_in = lstick
				_set_input_mode(true)
			if Input.is_joy_button_pressed(pad_id, JOY_BUTTON_DPAD_UP):
				move_in.y = -1.0
				_set_input_mode(true)
			if Input.is_joy_button_pressed(pad_id, JOY_BUTTON_DPAD_DOWN):
				move_in.y = 1.0
				_set_input_mode(true)
			if Input.is_joy_button_pressed(pad_id, JOY_BUTTON_DPAD_LEFT):
				move_in.x = -1.0
				_set_input_mode(true)
			if Input.is_joy_button_pressed(pad_id, JOY_BUTTON_DPAD_RIGHT):
				move_in.x = 1.0
				_set_input_mode(true)

			var rstick := _read_gamepad_stick(pad_id, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, 0.15)
			if rstick.length_squared() > 0.001:
				_cam_yaw -= rstick.x * 2.75 * sens_mult * delta
				_cam_pitch = clampf(_cam_pitch - rstick.y * 1.85 * sens_mult * inv_y * delta, -0.78, 0.22)
				_cam_manual_cooldown = 1.4
				_set_input_mode(true)

			if Input.is_joy_button_pressed(pad_id, JOY_BUTTON_A):
				jump_down = true
				_set_input_mode(true)
			if Input.is_joy_button_pressed(pad_id, JOY_BUTTON_B):
				want_inhale = true
				_set_input_mode(true)
			if Input.is_joy_button_pressed(pad_id, JOY_BUTTON_X):
				x_down = true
				_set_input_mode(true)
			if Input.is_joy_button_pressed(pad_id, JOY_BUTTON_Y):
				dash_down = true
				_set_input_mode(true)

		# Seamless Multi-Touch Tablet Controls (Virtual Stick + 4 Candy Buttons + Camera Swipe!)
		if touch_controls:
			if touch_controls.move_vector.length_squared() > 0.001:
				move_in = touch_controls.move_vector
			if touch_controls.jump_pressed:
				jump_down = true
			if touch_controls.inhale_pressed:
				want_inhale = true
			if touch_controls.ability_pressed:
				x_down = true
			if touch_controls.dash_pressed:
				dash_down = true
			var tdrag := touch_controls.consume_camera_drag()
			if tdrag.length_squared() > 0.01:
				_cam_yaw -= tdrag.x * 0.0062 * sens_mult
				_cam_pitch = clampf(_cam_pitch - tdrag.y * 0.0046 * sens_mult * inv_y, -0.78, 0.22)
				_cam_manual_cooldown = 1.6

	var want_jump := jump_down and not _prev_jump_down
	if want_jump:
		_jump_buffer = 0.14
	var x_just_pressed := x_down and not _prev_spit_down
	var want_dash := dash_down and not _prev_dash_down and _dash_cd <= 0.0
	_prev_jump_down = jump_down
	_prev_spit_down = x_down
	_prev_dash_down = dash_down

	# Mouthful Mode timer countdown (Car-Mouth Turbo & Cone Spike-Dive pop off naturally after 10.5s!)
	if _mouthful_timer > 0.0 and playing_active:
		_mouthful_timer -= delta
		if _mouthful_timer <= 0.0 and current_ability in ["car", "cone"]:
			burst_particles.restart()
			set_copy_ability("")

	# === DISTINCT 3D KIRBY ABILITY & MOUTHFUL MODE EXECUTION ON [X] ===
	var holding_channel := (x_down or force_ability_demo) and current_ability in ["fire", "ice", "spark"]
	if holding_channel:
		_ability_active_timer = 0.22
	elif x_just_pressed and current_ability == "car" and _spit_cd <= 0.0:
		# Car-Mouth Turbo Boost Hop!
		_spit_cd = 0.55
		_dash_timer = 0.42
		_dash_dir = -visual_root.global_transform.basis.z.normalized()
		velocity.y = maxf(velocity.y, 7.6)
		_gulp_bounce = 0.65
		burst_particles.restart()
		add_camera_shake(0.24)
		_rumble(0.40, 0.48, 0.16)
		if audio:
			audio.play_sfx("hole_launch", 1.28, -3.0)
	elif x_just_pressed and current_ability == "cone" and _cone_slam_state == 0 and _spit_cd <= 0.0:
		# Cone-Mouth Spike-Dive Ground Slam! (Hop -> Flip Cone Down -> Slam Shockwave!)
		_spit_cd = 0.65
		_cone_slam_state = 1
		_cone_slam_timer = 0.24
		velocity.y = maxf(velocity.y, 11.2)
		_gulp_bounce = 0.55
		puff_particles.restart()
		if audio:
			audio.play_sfx("jump", 1.22, -2.5)
	elif x_just_pressed and current_ability == "" and _spit_cd <= 0.0:
		_fire_sharp_star_shot()

	if _cone_slam_state == 1:
		_cone_slam_timer -= delta
		if _cone_slam_timer <= 0.0:
			_cone_slam_state = 2
			_cone_slam_timer = 0.85
			velocity.y = -24.5
			if audio:
				audio.play_sfx("dash_roll", 1.35, -3.0)
	elif _cone_slam_state == 2:
		_cone_slam_timer -= delta
		velocity.y = minf(velocity.y, -24.5)
		if is_on_floor() or _cone_slam_timer <= 0.0:
			_cone_slam_state = 0
			_execute_cone_slam_impact()

	if _ability_active_timer > 0.0:
		_ability_active_timer = maxf(0.0, _ability_active_timer - delta)
		_process_active_ability_channel(delta)
	else:
		_hide_ability_vfx()

	if want_dash:
		_dash_timer = 0.36
		_dash_cd = 0.62
		_dash_dir = -visual_root.global_transform.basis.z.normalized()
		_cam_yaw = visual_root.rotation.y
		_cam_pitch = -0.28
		_gulp_bounce = 0.55
		puff_particles.restart()
		if current_ability == "fire":
			_fire_particles.emitting = true
		_rumble(0.35, 0.28, 0.14)
		if audio:
			audio.play_sfx("fire_whoosh" if current_ability == "fire" else "dash_roll", 1.08, -3.2)

	var move_mag := clampf(move_in.length(), 0.0, 1.0)
	if move_mag > 1.0:
		move_in = move_in.normalized()

	var cam_basis := Basis(Vector3.UP, _cam_yaw)
	var cam_fwd := -cam_basis.z
	var cam_right := cam_basis.x
	var move_dir := (cam_right * move_in.x - cam_fwd * move_in.y)
	if move_dir.length() > 0.01:
		move_dir = move_dir.normalized()

	var slow_mult := 0.55 if (want_inhale or _ability_active_timer > 0.0) else 1.0
	var car_mult := 1.68 if current_ability == "car" else 1.0
	var base_speed := (8.8 + (current_scale - 1.0) * 3.0) * slow_mult * car_mult * maxf(0.35, move_mag)
	var accel := 14.0 if is_on_floor() else 6.8

	if _hurt_knockback.length_squared() > 0.25:
		velocity.x = _hurt_knockback.x
		velocity.z = _hurt_knockback.z
		_hurt_knockback = _hurt_knockback.lerp(Vector3.ZERO, minf(1.0, delta * 5.5))
	elif _dash_timer > 0.0:
		# Smooth ease-out steerable Kirby Roll-Boost (never abruptly freezes or locks direction!)
		var dash_t := clampf(_dash_timer / 0.36, 0.0, 1.0)
		var dash_speed := lerpf(9.6, 19.4, dash_t) + (current_scale - 1.0) * 4.2
		if move_mag > 0.15:
			_dash_dir = _dash_dir.lerp(move_dir, minf(1.0, delta * 3.8)).normalized()
			visual_root.rotation.y = lerp_angle(visual_root.rotation.y, atan2(-_dash_dir.x, -_dash_dir.z), minf(1.0, delta * 10.0))
		velocity.x = lerpf(velocity.x, _dash_dir.x * dash_speed, minf(1.0, delta * 16.0))
		velocity.z = lerpf(velocity.z, _dash_dir.z * dash_speed, minf(1.0, delta * 16.0))
	elif move_mag > 0.04:
		var turn_boost := 1.0 if is_on_floor() else 0.72
		velocity.x = lerpf(velocity.x, move_dir.x * base_speed, minf(1.0, delta * accel * turn_boost))
		velocity.z = lerpf(velocity.z, move_dir.z * base_speed, minf(1.0, delta * accel * turn_boost))
		var desired_yaw := atan2(-move_dir.x, -move_dir.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, desired_yaw, minf(1.0, delta * 13.5))
		# Gentle silky auto-follow camera when turning so kids rarely need to manually adjust camera!
		if _cam_manual_cooldown <= 0.0 and absf(move_in.x) > 0.18:
			_cam_yaw = lerp_angle(_cam_yaw, _cam_yaw - move_in.x * 1.15 * delta, 1.0)
	else:
		var decel := 12.5 if is_on_floor() else 4.2
		velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * decel))
		velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * decel))
		if want_inhale or _ability_active_timer > 0.0:
			visual_root.rotation.y = lerp_angle(visual_root.rotation.y, _cam_yaw, minf(1.0, delta * 11.0))

	# Track smooth yaw rate for playful Kirby turn-banking!
	var yaw_diff := wrapf(visual_root.rotation.y - _prev_facing_yaw, -PI, PI)
	_prev_facing_yaw = visual_root.rotation.y
	var target_bank := clampf(yaw_diff * 5.2, -0.26, 0.26) if move_mag > 0.1 else 0.0
	_turn_bank = lerpf(_turn_bank, target_bank, minf(1.0, delta * 10.0))

	var on_floor_now := is_on_floor()
	var in_water := d_hole > HOLE_RADIUS + 2.5 and global_position.y <= WATER_LEVEL + 0.14
	if in_water != _was_in_water and playing_active:
		if splash_particles:
			splash_particles.restart()
		if audio:
			audio.play_sfx("land_thump" if in_water else "jump", 1.32 if in_water else 1.20, -5.0)
	_was_in_water = in_water
	if on_floor_now or in_water:
		_coyote_timer = 0.14

	if on_floor_now and not _was_on_floor and velocity.y < -3.5 and not in_water:
		_land_squash = 1.0
		puff_particles.restart()
		if audio:
			audio.play_sfx("land_thump", randf_range(0.95, 1.08), -7.0)
		_rumble(0.16, 0.0, 0.08)

	if in_water:
		_flutter_left = 4
		_hover_puff = lerpf(_hover_puff, 0.0, minf(1.0, delta * 10.0))
		var target_y := WATER_LEVEL + 0.06
		if _jump_buffer > 0.0:
			_jump_buffer = 0.0
			_coyote_timer = 0.0
			velocity.y = 9.5 + (current_scale - 1.0) * 1.4
			_gulp_bounce = 0.30
			puff_particles.restart()
			if audio:
				audio.play_sfx("jump", 1.08, -3.5)
		else:
			if global_position.y < target_y:
				global_position.y = lerpf(global_position.y, target_y, minf(1.0, delta * 14.0))
			velocity.y = lerpf(velocity.y, (target_y - global_position.y) * 10.0, minf(1.0, delta * 12.0))
	elif on_floor_now or _coyote_timer > 0.0:
		if on_floor_now:
			_flutter_left = 4
			_hover_puff = lerpf(_hover_puff, 0.0, minf(1.0, delta * 10.0))
		if _jump_buffer > 0.0:
			_jump_buffer = 0.0
			_coyote_timer = 0.0
			velocity.y = 9.3 + (current_scale - 1.0) * 1.4
			_gulp_bounce = 0.32
			puff_particles.restart()
			if audio:
				audio.play_sfx("jump", 1.05 - (current_scale - 1.0) * 0.08, -3.5)
		elif not on_floor_now:
			velocity.y -= 21.0 * delta
	else:
		var grav := 20.5 if jump_down else 25.5
		if want_jump and _flutter_left > 0:
			_jump_buffer = 0.0
			_flutter_left -= 1
			velocity.y = 7.2 + (current_scale - 1.0) * 0.9
			_hover_puff = 1.0
			_gulp_bounce = 0.42
			puff_particles.restart()
			if audio:
				audio.play_sfx("flutter", 1.0 + (4 - _flutter_left) * 0.06, -4.5)
			_rumble(0.14, 0.0, 0.07)
		velocity.y -= grav * delta

	_was_on_floor = on_floor_now or in_water

	var r_world := Vector2(global_position.x, global_position.z).length()
	var max_pr := 54.0 if world_id == 2 else 64.0
	if r_world > max_pr:
		var inward := Vector2(-global_position.x, -global_position.z).normalized()
		velocity.x += inward.x * 20.0 * delta
		velocity.z += inward.y * 20.0 * delta

	move_and_slide()

	# Collisions with EdibleItems & KirbyEnemies (including Ice Cube kicking!)
	var free_eat := settings.free_eat_mode if settings else true
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if collider is EdibleItem:
			var ed := collider as EdibleItem
			var car_ram := current_ability == "car" and Vector2(velocity.x, velocity.z).length() > 4.5
			if free_eat or ed.tier <= current_tier + 1:
				if ed.freeze and (not ed.start_frozen or ((_dash_timer > 0.0 or car_ram) and ed.tier <= 2)):
					ed.unfreeze_dynamic()
				if not ed.freeze:
					var push_dir := -col.get_normal()
					push_dir.y = 0.34 if (_dash_timer > 0.0 or car_ram) else 0.22
					push_dir = push_dir.normalized()
					var mult := 1.15 if car_ram else (0.85 if _dash_timer > 0.0 else 0.24)
					var push_mag := (3.6 + velocity.length() * 0.65) * current_scale * minf(ed.mass, 12.0)
					ed.apply_central_impulse(push_dir * push_mag * mult)
		elif collider is KirbyEnemy:
			var en := collider as KirbyEnemy
			var car_ram := current_ability == "car" and Vector2(velocity.x, velocity.z).length() > 4.5
			if en.is_frozen():
				# Classic Ice Kirby: walking or rolling into a frozen Ice Cube kicks it sliding like a bowling ball!
				var kick_dir := -visual_root.global_transform.basis.z.normalized()
				en.kick_ice_cube(kick_dir)
				_spawn_impact_ring(en.global_position + Vector3(0, 0.6, 0), Color(0.45, 0.94, 1.0), 2.0)
				_rumble(0.35, 0.45, 0.14)
				if audio:
					audio.play_sfx("ice_chime", 1.25, -2.5)
			elif _dash_timer > 0.0 or car_ram:
				var dmg := 2 if (current_ability == "fire" or car_ram) else 1
				en.take_ability_hit(global_position, "fire" if current_ability == "fire" else "dash", dmg)
				_spawn_impact_ring(en.global_position + Vector3(0, 0.6, 0), Color(1.0, 0.52, 0.12) if current_ability == "fire" else Color(1.0, 0.86, 0.22), 2.4)
				add_camera_shake(0.28)
				_rumble(0.45, 0.55, 0.14)
				if audio:
					audio.play_sfx("spit", 1.15, -3.0)
			elif not en.is_harmless_right_now() and not is_inhaling and _ability_active_timer <= 0.0 and _cone_slam_state == 0:
				_take_enemy_bump(en.global_position)

	is_inhaling = (want_inhale or force_inhale) and _ability_active_timer <= 0.0
	if audio:
		audio.set_inhaling(is_inhaling, current_scale)
	if is_inhaling:
		if playing_active and has_pad:
			_rumble(0.14, 0.04, 0.08)
		_process_inhale(delta)

	_update_blink(delta)
	_animate_bluppie(delta, Vector2(velocity.x, velocity.z).length())
	_update_ground_shadow()
	_update_kirby_camera(delta)


func _hide_ability_vfx() -> void:
	if _fire_cone:
		_fire_cone.visible = false
	if _fire_particles and _dash_timer <= 0.0:
		_fire_particles.emitting = false
	if _ice_cone:
		_ice_cone.visible = false
	if _ice_particles:
		_ice_particles.emitting = false
	if _spark_dome:
		_spark_dome.visible = false
	if _spark_bolts_root:
		_spark_bolts_root.visible = false
	if _ability_light:
		_ability_light.light_energy = 0.0


func _process_active_ability_channel(delta: float) -> void:
	var forward := -visual_root.global_transform.basis.z.normalized()
	var origin := global_position + Vector3(0.0, 0.62 * current_scale, 0.0)
	var reach := 6.6 * current_scale

	if current_ability == "fire":
		# === 1. KIRBY FIRE BREATH (Roaring 3D Dragon Flame Cone!) ===
		_fire_cone.visible = true
		_fire_particles.emitting = true
		_ice_cone.visible = false
		_ice_particles.emitting = false
		_spark_dome.visible = false
		_spark_bolts_root.visible = false
		if _ability_light:
			_ability_light.light_color = Color(1.0, 0.48, 0.10)
			_ability_light.light_energy = 5.5 + sin(_idle_time * 32.0) * 1.2
			_ability_light.position = Vector3(0.0, 0.9, -2.5)
		if _ability_sfx_cd <= 0.0:
			_ability_sfx_cd = 0.55
			_rumble(0.32, 0.25, 0.16)
			if audio:
				audio.play_sfx("fire_whoosh", randf_range(0.94, 1.08), -2.5)
		if _ability_hit_cd <= 0.0:
			_ability_hit_cd = 0.14
			_apply_cone_ability(origin, forward, reach, cos(deg_to_rad(32.0)), "fire", 1, Color(1.0, 0.45, 0.10))

	elif current_ability == "ice":
		# === 2. KIRBY ICE BREATH (Sparkling Snowflake Blizzard Cone!) ===
		_ice_cone.visible = true
		_ice_particles.emitting = true
		_fire_cone.visible = false
		_fire_particles.emitting = false
		_spark_dome.visible = false
		_spark_bolts_root.visible = false
		if _ability_light:
			_ability_light.light_color = Color(0.36, 0.90, 1.0)
			_ability_light.light_energy = 4.6
			_ability_light.position = Vector3(0.0, 0.9, -2.5)
		if _ability_sfx_cd <= 0.0:
			_ability_sfx_cd = 0.62
			_rumble(0.18, 0.10, 0.15)
			if audio:
				audio.play_sfx("ice_chime", randf_range(0.96, 1.12), -2.5)
		if _ability_hit_cd <= 0.0:
			_ability_hit_cd = 0.14
			_apply_cone_ability(origin, forward, reach, cos(deg_to_rad(34.0)), "ice", 1, Color(0.45, 0.94, 1.0))

	elif current_ability == "spark":
		# === 3. KIRBY SPARK PLASMA DOME (Crackling 3D Electric Field + Rotating Jagged Bolts!) ===
		_spark_dome.visible = true
		_spark_bolts_root.visible = true
		_spark_bolts_root.rotate_y(delta * 12.0)
		_spark_bolts_root.rotation.z = sin(_idle_time * 28.0) * 0.16
		_fire_cone.visible = false
		_fire_particles.emitting = false
		_ice_cone.visible = false
		_ice_particles.emitting = false
		if _ability_light:
			_ability_light.light_color = Color(0.42, 0.94, 1.0)
			_ability_light.light_energy = 6.2 + sin(_idle_time * 42.0) * 1.8
			_ability_light.position = Vector3(0.0, 0.8, 0.0)
		if _ability_sfx_cd <= 0.0:
			_ability_sfx_cd = 0.50
			_rumble(0.40, 0.36, 0.16)
			if audio:
				audio.play_sfx("spark_zap", randf_range(0.95, 1.14), -2.2)
		if _ability_hit_cd <= 0.0:
			_ability_hit_cd = 0.16
			var rad := 4.4 * current_scale
			for en_node in get_tree().get_nodes_in_group("enemies"):
				if en_node is KirbyEnemy and is_instance_valid(en_node):
					var en := en_node as KirbyEnemy
					if en.global_position.distance_to(global_position) < rad + en.approx_radius:
						en.take_ability_hit(global_position, "spark", 1)
						_spawn_impact_ring(en.global_position + Vector3(0, 0.6, 0), Color(1.0, 0.94, 0.28), 2.4)
			for node in get_tree().get_nodes_in_group("edibles"):
				if node is EdibleItem and is_instance_valid(node):
					var it := node as EdibleItem
					var diff := it.global_position - global_position
					if diff.length() < rad + it.approx_radius and it.tier <= 2:
						var push := Vector3(diff.x, 0.35, diff.z).normalized()
						it.launch_by_impact(push * minf(it.mass, 8.0) * 11.0)


func _apply_cone_ability(origin: Vector3, forward: Vector3, reach: float, cone_cos: float, kind: String, dmg: int, ring_col: Color) -> void:
	for en_node in get_tree().get_nodes_in_group("enemies"):
		if en_node is KirbyEnemy and is_instance_valid(en_node):
			var en := en_node as KirbyEnemy
			var diff := en.global_position - origin
			var horiz := Vector3(diff.x, 0.0, diff.z)
			var dist_h := horiz.length()
			if dist_h <= reach + en.approx_radius and absf(diff.y) < 3.4:
				var dir := horiz.normalized() if dist_h > 0.05 else forward
				if dist_h < 1.6 or forward.dot(dir) >= cone_cos:
					en.take_ability_hit(origin, kind, dmg)
					_spawn_impact_ring(en.global_position + Vector3(0, 0.6, 0), ring_col, 2.0)

	for node in get_tree().get_nodes_in_group("edibles"):
		if node is EdibleItem and is_instance_valid(node):
			var it := node as EdibleItem
			if it.tier > 2:
				continue
			var diff := it.global_position - origin
			var horiz := Vector3(diff.x, 0.0, diff.z)
			var dist_h := horiz.length()
			if dist_h <= reach + it.approx_radius and absf(diff.y) < 3.0:
				var dir := horiz.normalized() if dist_h > 0.05 else forward
				if dist_h < 1.6 or forward.dot(dir) >= cone_cos:
					var push_force := 11.5 if kind == "fire" else 5.5
					it.launch_by_impact((forward + Vector3(0.0, 0.22, 0.0)).normalized() * minf(it.mass, 7.0) * push_force)


func _execute_cone_slam_impact() -> void:
	# Huge Kirby Cone-Mouth Spike-Dive shockwave — launches nearby props & knocks enemies flying!
	_land_squash = 1.0
	_gulp_bounce = 0.95
	add_camera_shake(0.50)
	_rumble(0.65, 0.85, 0.26)
	burst_particles.restart()
	puff_particles.restart()
	_spawn_impact_ring(global_position + Vector3(0.0, 0.25, 0.0), Color(1.0, 0.56, 0.12), 5.6)
	if audio:
		audio.play_sfx("boss_stomp", 1.12, -1.5)

	var blast_r := 6.2 * current_scale
	for en_node in get_tree().get_nodes_in_group("enemies"):
		if en_node is KirbyEnemy and is_instance_valid(en_node):
			var en := en_node as KirbyEnemy
			if en.global_position.distance_to(global_position) <= blast_r + en.approx_radius:
				en.take_ability_hit(global_position, "dash", 2)
				_spawn_impact_ring(en.global_position + Vector3(0.0, 0.6, 0.0), Color(1.0, 0.78, 0.18), 2.5)

	for node in get_tree().get_nodes_in_group("edibles"):
		if node is EdibleItem and is_instance_valid(node):
			var it := node as EdibleItem
			var diff := it.global_position - global_position
			if diff.length() <= blast_r + it.approx_radius and it.tier <= 3:
				var dir := Vector3(diff.x, 0.0, diff.z)
				dir = dir.normalized() if dir.length() > 0.1 else Vector3.FORWARD
				it.launch_by_impact((dir + Vector3(0.0, 0.78, 0.0)).normalized() * minf(it.mass, 10.0) * 13.5)


func _spawn_impact_ring(pos: Vector3, col: Color, max_r: float = 2.2) -> void:
	if not is_inside_tree() or get_parent() == null:
		return
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.35
	tm.outer_radius = 0.55
	tm.rings = 14
	tm.ring_segments = 6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.90)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.material = mat
	ring.mesh = tm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = pos
	get_parent().add_child(ring)

	var tw := get_tree().create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(max_r, 1.0, max_r), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.26)
	tw.chain().tween_callback(ring.queue_free)


func _fire_sharp_star_shot() -> void:
	"""Razor-sharp, 100% HORIZONTAL spinning 3D Golden Star shot with gentle controller soft-aim!
	Never floats upward — flies straight & crisp like Kirby's signature Star Spit!
	"""
	_spit_cd = 0.40
	_gulp_bounce = 0.65
	add_camera_shake(0.20)
	_rumble(0.38, 0.50, 0.14)
	if audio:
		audio.play_sfx("spit", 1.08 - (current_scale - 1.0) * 0.08, -2.5)

	var forward := -visual_root.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var spawn_pos := global_position + Vector3(0.0, 0.65 * current_scale, 0.0) + forward * (0.95 * current_scale)

	# Subtle smart horizontal soft-aim (±15 deg) toward nearest enemy or prop right ahead!
	var best_dir := forward
	var best_dot := cos(deg_to_rad(15.0))
	for en_node in get_tree().get_nodes_in_group("enemies"):
		if en_node is KirbyEnemy and is_instance_valid(en_node):
			var to_en := (en_node as Node3D).global_position - spawn_pos
			to_en.y = 0.0
			var d := to_en.length()
			if d > 0.5 and d < 18.0:
				var nd := to_en.normalized()
				var dp := forward.dot(nd)
				if dp > best_dot:
					best_dot = dp
					best_dir = nd

	var proj := Node3D.new()
	proj.position = spawn_pos

	if _star_scene:
		var s_inst := _star_scene.instantiate()
		s_inst.scale = Vector3.ONE * (1.05 * current_scale)
		proj.add_child(s_inst)
	else:
		var mesh_i := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.7, 0.7, 0.35) * current_scale
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.86, 0.18)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.82, 0.12)
		mat.emission_energy_multiplier = 2.6
		pm.material = mat
		mesh_i.mesh = pm
		proj.add_child(mesh_i)

	# Sparkling golden trail behind the flying star!
	var trail := GPUParticles3D.new()
	trail.amount = 8 if _is_mobile else 16
	trail.lifetime = 0.28
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tpm := ParticleProcessMaterial.new()
	tpm.direction = Vector3.ZERO
	tpm.spread = 180.0
	tpm.initial_velocity_min = 0.4
	tpm.initial_velocity_max = 1.4
	tpm.gravity = Vector3.ZERO
	tpm.scale_min = 0.08
	tpm.scale_max = 0.18
	trail.process_material = tpm
	var tsp := SphereMesh.new()
	tsp.radius = 0.4
	tsp.height = 0.8
	tsp.radial_segments = 6
	tsp.rings = 3
	var tsm := StandardMaterial3D.new()
	tsm.albedo_color = Color(1.0, 0.90, 0.28)
	tsm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tsp.material = tsm
	trail.draw_pass_1 = tsp
	proj.add_child(trail)

	if not _is_mobile:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.85, 0.22)
		light.light_energy = 3.0
		light.omni_range = 6.0
		proj.add_child(light)

	get_parent().add_child(proj)

	# Pure kinematic straight horizontal flight at 26 m/s (ZERO upward drift, ZERO gravity wobble!)
	var speed := 26.0
	var travel_dist := 18.0
	var flight_dur := travel_dist / speed
	var target_pos := spawn_pos + best_dir * travel_dist

	var tw := proj.create_tween().set_parallel(true)
	tw.tween_property(proj, "position", target_pos, flight_dur)
	tw.tween_property(proj, "rotation:y", TAU * 3.5, flight_dur)
	tw.chain().tween_callback(func():
		if is_instance_valid(proj):
			_spawn_impact_ring(proj.global_position, Color(1.0, 0.88, 0.22), 1.6)
			proj.queue_free()
	)

	var proj_ref: WeakRef = weakref(proj)
	var hit_timer := Timer.new()
	hit_timer.wait_time = 0.03
	hit_timer.autostart = true
	hit_timer.timeout.connect(func():
		var p: Node3D = proj_ref.get_ref() as Node3D
		if p == null or not is_instance_valid(p):
			return
		for en_node in get_tree().get_nodes_in_group("enemies"):
			if en_node is KirbyEnemy and is_instance_valid(en_node):
				var en := en_node as KirbyEnemy
				var edist := Vector2(en.global_position.x - p.global_position.x, en.global_position.z - p.global_position.z).length()
				if edist < (0.85 * current_scale + en.approx_radius) and absf(en.global_position.y + en.approx_radius - p.global_position.y) < 2.2:
					en.take_ability_hit(p.global_position, "star", 1)
					_spawn_impact_ring(p.global_position, Color(1.0, 0.88, 0.22), 2.3)
					p.queue_free()
					return
		for node in get_tree().get_nodes_in_group("edibles"):
			if node is EdibleItem and is_instance_valid(node):
				var it := node as EdibleItem
				if it.global_position.distance_to(p.global_position) < (0.95 * current_scale + it.approx_radius) and it.tier <= 2:
					var imp := (best_dir + Vector3(0.0, 0.22, 0.0)).normalized() * minf(it.mass, 9.0) * 14.5
					it.launch_by_impact(imp)
					_spawn_impact_ring(p.global_position, Color(1.0, 0.88, 0.22), 1.7)
					p.queue_free()
					return
	)
	proj.add_child(hit_timer)


func _process_inhale(delta: float) -> void:
	var forward := -visual_root.global_transform.basis.z.normalized()
	var mouth_pos := global_position + Vector3(0.0, 0.58 * current_scale, 0.0) + forward * (0.55 * current_scale)
	var max_range := 6.8 * current_scale
	var cone_cos := cos(deg_to_rad(38.0))
	var free_eat := settings.free_eat_mode if settings else true

	for en_node in get_tree().get_nodes_in_group("enemies"):
		if not (en_node is KirbyEnemy) or not is_instance_valid(en_node):
			continue
		var en := en_node as KirbyEnemy
		var to_en := en.global_position - mouth_pos
		var horiz := Vector3(to_en.x, 0.0, to_en.z)
		var dist_h := horiz.length()
		if dist_h > max_range + en.approx_radius * 1.4 or absf(to_en.y) > 4.5 + en.approx_radius:
			continue
		var check_dir := horiz.normalized() if dist_h > 0.05 else forward
		if dist_h > (1.8 * current_scale + en.approx_radius) and forward.dot(check_dir) < cone_cos:
			continue
		var en_pos := en.global_position
		en.mark_inhale_target()
		var eres := en.apply_suction(mouth_pos, current_scale, free_eat, delta)
		if eres == "swallowed":
			_on_swallowed_enemy(en, en_pos)
		elif eres == "boss_shielded" and _boss_hint_cd <= 0.0:
			_boss_hint_cd = 2.4
			boss_shielded_feedback.emit(en.display_name)

	var heavy_active := 0
	for node in get_tree().get_nodes_in_group("edibles"):
		if not (node is EdibleItem) or not is_instance_valid(node):
			continue
		var item := node as EdibleItem
		if item.is_consumed():
			continue
		var to_item := item.global_position - mouth_pos
		var effective_range := max_range + item.approx_radius * 1.15
		var dist_sq := to_item.x * to_item.x + to_item.z * to_item.z
		if dist_sq > effective_range * effective_range or absf(to_item.y) > (5.2 + item.approx_radius * 2.2):
			continue
		var near_range := 1.8 * current_scale + item.approx_radius
		if dist_sq > near_range * near_range:
			var horiz := Vector3(to_item.x, 0.0, to_item.z)
			if forward.dot(horiz.normalized()) < cone_cos:
				continue
		if item.is_heavy():
			if heavy_active >= 2:
				continue
			heavy_active += 1
		var item_pos := item.global_position
		item.mark_inhale_target()
		var res := item.apply_suction(mouth_pos, current_tier, current_scale, free_eat, delta)
		if res == "swallowed":
			_on_swallowed_item(item, item_pos)
		elif res == "straining":
			_rumble(0.22, 0.16, 0.08)
		elif res == "too_big" and _too_big_cd <= 0.0:
			_too_big_cd = 1.6
			var next_thresh: int = TIER_THRESHOLDS[mini(item.tier - 1, TIER_THRESHOLDS.size() - 1)]
			var left := maxi(1, next_thresh - growth_points)
			too_big_feedback.emit(item.item_name, item.tier, left)


func _on_swallowed_enemy(en: KirbyEnemy, world_pos: Vector3) -> void:
	_gulp_bounce = 1.25
	_joy_spin = TAU * (2.0 if en.is_boss else 1.0)
	add_camera_shake(0.55 if en.is_boss else 0.28)
	_rumble(0.60, 0.85, 0.30 if en.is_boss else 0.18)
	burst_particles.restart()
	_spawn_impact_ring(global_position + Vector3(0, 0.8 * current_scale, 0), Color(1.0, 0.88, 0.22), 2.8)
	add_growth(en.growth_value)
	heal_heart(2 if en.is_boss else 1)

	if en.copy_ability in ["fire", "ice", "spark"]:
		set_copy_ability(en.copy_ability)
		if audio:
			audio.play_sfx("ability_get", 1.0, -1.0)
	else:
		if audio:
			audio.play_gulp(true)
	ate_enemy.emit(en.display_name, en.points, en.copy_ability, en.is_boss, world_pos)


func _on_swallowed_item(item: EdibleItem, world_pos: Vector3) -> void:
	_gulp_bounce = 1.05
	if item.tier >= 3:
		_joy_spin = TAU
		add_camera_shake(0.38)
		_rumble(0.45, 0.72, 0.24)
		_spawn_impact_ring(global_position + Vector3(0, 0.7 * current_scale, 0), Color(0.38, 0.90, 1.0), 2.4)
	else:
		add_camera_shake(0.07)
		_rumble(0.24, 0.08, 0.09)
	if audio:
		audio.play_gulp(item.tier >= 3)
	burst_particles.restart()
	add_growth(item.growth_value)
	if item.tier == 1:
		heal_heart(1)
	# Kirby and the Forgotten Land Mouthful Mode triggers!
	if item.model_key in ["village_car", "tractor", "pirate_boat"]:
		set_copy_ability("car")
		if audio:
			audio.play_sfx("ability_get", 1.06, -1.5)
	elif item.model_key in ["cone", "ice_cream_cone_prop"]:
		set_copy_ability("cone")
		if audio:
			audio.play_sfx("ability_get", 1.14, -1.5)
	ate_item.emit(item.item_name, item.points, item.tier, world_pos, item.is_bonus_only)


func add_growth(amount: int) -> void:
	growth_points += amount
	var new_tier := 1
	for i in range(TIER_THRESHOLDS.size()):
		if growth_points >= TIER_THRESHOLDS[i]:
			new_tier = i + 1
	if new_tier > current_tier:
		current_tier = new_tier
		target_scale = TIER_SCALES[current_tier - 1]
		_gulp_bounce = 1.45
		_joy_spin = TAU * 2.0
		add_camera_shake(0.50)
		_rumble(0.70, 0.90, 0.38)
		burst_particles.restart()
		if audio:
			audio.play_sfx("tier_up", 1.0, -1.0)
		size_tier_changed.emit(current_tier, TIER_TITLES[current_tier - 1], TIER_UNLOCKS[current_tier - 1])


func get_next_tier_progress() -> Dictionary:
	if current_tier >= TIER_THRESHOLDS.size():
		return {"ratio": 1.0, "left": 0, "title": TIER_TITLES[-1]}
	var cur_min: int = TIER_THRESHOLDS[current_tier - 1]
	var nxt_min: int = TIER_THRESHOLDS[current_tier]
	var span := maxf(1.0, float(nxt_min - cur_min))
	return {
		"ratio": clampf(float(growth_points - cur_min) / span, 0.0, 1.0),
		"left": maxi(0, nxt_min - growth_points),
		"title": TIER_TITLES[current_tier - 1],
	}


func _update_blink(delta: float) -> void:
	if _blink_dur > 0.0:
		_blink_dur -= delta
	else:
		_blink_timer -= delta
		if _blink_timer <= 0.0:
			_blink_dur = 0.13
			_blink_timer = randf_range(2.2, 4.8)

	var eye_y_scale := 0.14 if (_blink_dur > 0.0 and not is_inhaling) else 1.0
	if eye_l:
		eye_l.scale = Vector3(_eye_l_base_scale.x, _eye_l_base_scale.y * eye_y_scale, _eye_l_base_scale.z)
	if eye_r:
		eye_r.scale = Vector3(_eye_r_base_scale.x, _eye_r_base_scale.y * eye_y_scale, _eye_r_base_scale.z)
	if eye_hi_l:
		eye_hi_l.visible = eye_y_scale > 0.5
	if eye_hi_r:
		eye_hi_r.visible = eye_y_scale > 0.5


func _animate_bluppie_menu_wave(delta: float) -> void:
	var t := _idle_time
	if suction_cone:
		suction_cone.visible = false
	if suction_particles:
		suction_particles.emitting = false
	if run_dust:
		run_dust.emitting = false
	_hide_ability_vfx()
	if mouth_smile:
		mouth_smile.visible = true
	if mouth_open:
		mouth_open.visible = false
	if bluppie_model:
		bluppie_model.position.y = absf(sin(t * 2.6)) * 0.09
		bluppie_model.rotation.z = sin(t * 2.1) * 0.06
	if arm_r:
		arm_r.position = _arm_r_base_pos + Vector3(0.02, 0.22 + sin(t * 7.5) * 0.06, -0.04)
		arm_r.rotation = Vector3(0.0, 0.0, -0.65 + sin(t * 7.5) * 0.36)
	if arm_l:
		arm_l.position = _arm_l_base_pos + Vector3(0.0, sin(t * 2.6) * 0.04, 0.0)
		arm_l.rotation = Vector3(0.0, 0.0, 0.12)
	if hair_curl:
		hair_curl.position = _curl_base_pos + Vector3(0.0, sin(t * 5.2) * 0.018, 0.0)
	if scarf_tail_l:
		scarf_tail_l.rotation.x = sin(t * 3.4) * 0.14
	if scarf_tail_r:
		scarf_tail_r.rotation.x = sin(t * 3.4 + 1.0) * 0.14


func _animate_bluppie(delta: float, horiz_speed: float) -> void:
	var blend_fast := minf(1.0, delta * 16.0)
	var blend_med := minf(1.0, delta * 12.0)

	if _gulp_bounce > 0.0:
		_gulp_bounce = maxf(0.0, _gulp_bounce - delta * 3.5)
	if _land_squash > 0.0:
		_land_squash = maxf(0.0, _land_squash - delta * 4.8)

	# Silky, wrap-free spin & forward roll interpolation (no gimbal snap!)
	if _joy_spin > 0.0:
		var step_s := minf(_joy_spin, delta * 11.5)
		_joy_spin -= step_s
		_smooth_spin_y += step_s
	else:
		_smooth_spin_y = lerp_angle(_smooth_spin_y, 0.0, blend_med)

	if _dash_timer > 0.0:
		_smooth_roll_x -= delta * 17.5
	else:
		_smooth_roll_x = lerp_angle(_smooth_roll_x, 0.0, blend_fast)

	var moving := horiz_speed > 0.45 and is_on_floor()
	if moving:
		_walk_phase += delta * clampf(horiz_speed * 1.48, 6.5, 16.5)
		_step_sfx_timer -= delta
		if _step_sfx_timer <= 0.0:
			_step_sfx_timer = clampf(0.30 - horiz_speed * 0.012, 0.15, 0.30)
			if audio:
				audio.play_sfx("footstep", randf_range(0.95, 1.18), -11.5)
	else:
		_step_sfx_timer = 0.08

	if run_dust:
		run_dust.emitting = (moving and horiz_speed > 3.2) or _dash_timer > 0.0

	var breathing_power := _ability_active_timer > 0.0 and current_ability in ["fire", "ice"]
	if suction_cone:
		suction_cone.visible = is_inhaling
	if suction_particles:
		suction_particles.emitting = is_inhaling
	if mouth_smile:
		mouth_smile.visible = not is_inhaling and not breathing_power
	if mouth_open:
		mouth_open.visible = is_inhaling or breathing_power
		if is_inhaling or breathing_power:
			var pulse := 1.0 + sin(_idle_time * 24.0) * 0.09
			mouth_open.scale = mouth_open.scale.lerp(Vector3(pulse, pulse, 1.0), blend_fast)

	# Smooth organic squash & stretch (including air jump stretch!)
	var bounce := sin(_gulp_bounce * PI) * 0.24
	var lsq := sin(_land_squash * PI) * 0.18
	var puff := _hover_puff * 0.18 + (0.08 if breathing_power else 0.0)
	var air_stretch := clampf(velocity.y * 0.018, -0.08, 0.14) if not is_on_floor() else 0.0
	var inhale_stretch := 0.08 if is_inhaling else 0.0
	var sx := 1.0 + bounce + lsq + puff - inhale_stretch * 0.5 - air_stretch * 0.45
	var sy := 1.0 - bounce * 0.50 - lsq + puff * 0.65 + air_stretch + (0.035 * sin(_idle_time * 3.0) if not moving else 0.0)
	var sz := 1.0 + bounce + lsq + puff + inhale_stretch - air_stretch * 0.45
	if body_mesh:
		body_mesh.scale = body_mesh.scale.lerp(_body_base_scale * Vector3(sx, sy, sz), blend_fast)
	if bluppie_model:
		var target_m_scale := Vector3(1.14, 0.92, 1.16) if current_ability == "car" else Vector3.ONE
		bluppie_model.scale = bluppie_model.scale.lerp(target_m_scale, blend_fast)

	if _hat_mount:
		var target_hy := 1.08 + (sy - 1.0) * 0.55 + (absf(sin(_walk_phase)) * 0.06 if moving else 0.0)
		var target_hz := (sin(_walk_phase) * 0.10 if moving else sin(_idle_time * 2.2) * 0.03) + _turn_bank * 0.55
		_hat_mount.position.y = lerpf(_hat_mount.position.y, target_hy, blend_fast)
		_hat_mount.rotation.z = lerpf(_hat_mount.rotation.z, target_hz, blend_med)

	if bluppie_model:
		var hop_y := absf(sin(_walk_phase)) * 0.095 if moving else 0.0
		var tilt_z := (sin(_walk_phase) * 0.10 if moving else sin(_idle_time * 2.0) * 0.02) + _turn_bank
		var forward_lean := clampf(horiz_speed * 0.014, 0.0, 0.13) if (moving and _dash_timer <= 0.0) else 0.0
		var slam_flip := PI if _cone_slam_state == 2 else (PI * 0.5 if _cone_slam_state == 1 else 0.0)
		bluppie_model.position.y = lerpf(bluppie_model.position.y, hop_y, blend_fast)
		bluppie_model.rotation.x = _smooth_roll_x - forward_lean + slam_flip
		bluppie_model.rotation.y = _smooth_spin_y
		bluppie_model.rotation.z = lerpf(bluppie_model.rotation.z, tilt_z, blend_med)

	if hair_curl:
		var curl_bounce := absf(sin(_walk_phase)) * 0.035 if moving else sin(_idle_time * 4.5) * 0.012
		hair_curl.position = hair_curl.position.lerp(_curl_base_pos + Vector3(0.0, curl_bounce, 0.0), blend_fast)
		hair_curl.rotation.x = lerpf(hair_curl.rotation.x, -clampf(horiz_speed * 0.032, 0.0, 0.38), blend_med)

	if scarf_tail_l and scarf_tail_r:
		var flap := clampf(horiz_speed * 0.08, 0.08, 0.78) + (0.22 if not is_on_floor() else 0.0)
		var wave := sin(_idle_time * (14.0 if moving else 4.2))
		scarf_tail_l.rotation.x = lerpf(scarf_tail_l.rotation.x, flap + wave * (0.24 if moving else 0.07), blend_med)
		scarf_tail_r.rotation.x = lerpf(scarf_tail_r.rotation.x, flap - wave * (0.24 if moving else 0.07), blend_med)

	if foot_l and foot_r:
		var stride := sin(_walk_phase) * 0.24 if moving else 0.0
		var lift_l := maxf(0.0, cos(_walk_phase)) * 0.12 if moving else (0.06 if not is_on_floor() else 0.0)
		var lift_r := maxf(0.0, -cos(_walk_phase)) * 0.12 if moving else (0.06 if not is_on_floor() else 0.0)
		foot_l.position = foot_l.position.lerp(_foot_l_base_pos + Vector3(0.0, lift_l, -stride), blend_fast)
		foot_r.position = foot_r.position.lerp(_foot_r_base_pos + Vector3(0.0, lift_r, stride), blend_fast)

	if arm_l and arm_r:
		var target_al_pos := _arm_l_base_pos
		var target_ar_pos := _arm_r_base_pos
		var target_al_rot := Vector3.ZERO
		var target_ar_rot := Vector3.ZERO
		if is_inhaling or _ability_active_timer > 0.0:
			var vibe := sin(_idle_time * 28.0) * 0.035
			target_al_pos = _arm_l_base_pos + Vector3(0.0, 0.14 + vibe, -0.14)
			target_ar_pos = _arm_r_base_pos + Vector3(0.0, 0.14 - vibe, -0.14)
			target_al_rot = Vector3(0.45, 0.0, 0.45)
			target_ar_rot = Vector3(0.45, 0.0, -0.45)
		elif not is_on_floor():
			var flap := sin(_idle_time * 18.0) * 0.45
			target_al_pos = _arm_l_base_pos + Vector3(0.0, 0.14, 0.0)
			target_ar_pos = _arm_r_base_pos + Vector3(0.0, 0.14, 0.0)
			target_al_rot = Vector3(0.0, 0.0, 0.52 + flap)
			target_ar_rot = Vector3(0.0, 0.0, -0.52 - flap)
		elif moving:
			var sw := sin(_walk_phase) * 0.36
			target_al_pos = _arm_l_base_pos + Vector3(0.0, 0.02, sw * 0.35)
			target_ar_pos = _arm_r_base_pos + Vector3(0.0, 0.02, -sw * 0.35)
			target_al_rot = Vector3(sw, 0.0, 0.0)
			target_ar_rot = Vector3(-sw, 0.0, 0.0)
		else:
			var sway := sin(_idle_time * 3.0) * 0.04
			target_al_pos = _arm_l_base_pos + Vector3(0.0, sway, 0.0)
			target_ar_pos = _arm_r_base_pos + Vector3(0.0, -sway, 0.0)

		arm_l.position = arm_l.position.lerp(target_al_pos, blend_fast)
		arm_r.position = arm_r.position.lerp(target_ar_pos, blend_fast)
		arm_l.rotation = arm_l.rotation.lerp(target_al_rot, blend_fast)
		arm_r.rotation = arm_r.rotation.lerp(target_ar_rot, blend_fast)


func _update_kirby_camera(delta: float) -> void:
	if not camera:
		return
	var dist := 6.8 + (current_scale - 1.0) * 3.5
	var height_off := 2.4 + (current_scale - 1.0) * 1.4
	var look_ahead := -visual_root.global_transform.basis.z * (1.25 * current_scale)
	var focus := global_position + Vector3(0.0, 0.95 * current_scale, 0.0) + look_ahead * 0.45

	var rot_basis := Basis(Vector3.UP, _cam_yaw) * Basis(Vector3.RIGHT, _cam_pitch)
	var desired_pos := focus + rot_basis * Vector3(0.0, height_off * 0.35, dist)

	# Keep camera gracefully above terrain hills/plateaus (never clips into ground!)
	var min_cam_y := global_position.y + 1.15
	if terrain_height_fn.is_valid():
		min_cam_y = maxf(min_cam_y, float(terrain_height_fn.call(desired_pos.x, desired_pos.z)) + 1.45)
	desired_pos.y = maxf(desired_pos.y, min_cam_y)

	if _cam_shake > 0.001:
		var s := _cam_shake * 0.24
		desired_pos += Vector3(randf_range(-s, s), randf_range(-s, s), randf_range(-s, s))

	var target_xform := Transform3D(Basis.IDENTITY, desired_pos).looking_at(focus, Vector3.UP)

	if _intro_duration > 0.0 and _intro_elapsed < _intro_duration:
		_intro_elapsed += delta
		var t := clampf(_intro_elapsed / _intro_duration, 0.0, 1.0)
		var sm := t * t * (3.0 - 2.0 * t)
		var start_xf := Transform3D(Basis.IDENTITY, _intro_from_pos).looking_at(_intro_from_look, Vector3.UP)
		camera.global_transform = start_xf.interpolate_with(target_xform, sm)
	elif _cam_glide_t < 1.0:
		_cam_glide_t = minf(1.0, _cam_glide_t + delta * 2.3)
		var sm := _cam_glide_t * _cam_glide_t * (3.0 - 2.0 * _cam_glide_t)
		camera.global_transform = _cam_glide_from.interpolate_with(target_xform, sm)
	elif camera.global_position.length_squared() < 0.01:
		camera.global_transform = target_xform
	else:
		camera.global_position = camera.global_position.lerp(desired_pos, minf(1.0, delta * 9.5))
		camera.look_at(focus, Vector3.UP)

	var target_fov := 61.0 if (is_inhaling or _dash_timer > 0.0 or _ability_active_timer > 0.0) else 55.0
	camera.fov = lerpf(camera.fov, target_fov, minf(1.0, delta * 7.0))
