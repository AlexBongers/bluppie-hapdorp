extends RigidBody3D
class_name EdibleItem

signal swallowed(item: EdibleItem)
signal fell_into_hole(item: EdibleItem)
signal started_falling_in_hole(item: EdibleItem)
signal critter_panicked(item: EdibleItem)

const HOLE_POS := Vector2(18.0, 12.0)
const HOLE_RADIUS := 6.2
const WATER_LEVEL := -0.34

var item_name: String = "Voorwerp"
var model_key: String = "apple"
var tier: int = 1
var points: int = 10
var growth_value: int = 1
var approx_radius: float = 0.5
var is_critter: bool = false
var is_swimmer: bool = false
var is_bonus_only: bool = false     # True for temporary boss-dropped spit stars (not counted in total_edibles)
var wind_sway: float = 0.0
var start_frozen: bool = false
var world_id: int = 0
var swim_center: Vector2 = Vector2(-24.0, -10.0)

var visual_root: Node3D
var spin_node: Node3D
var spin_speed: float = 1.2
var spin_axis: String = "z"
var _beacon_node: Node3D

var _being_inhaled: bool = false
var _target_highlight: float = 0.0
var _uproot_strain: float = 0.0
var _inhale_progress: float = 0.0
var _base_visual_scale: Vector3 = Vector3.ONE
var _wobble_timer: float = 0.0
var _wobble_phase: float = 0.0
var _announced_fall: bool = false
var _consumed: bool = false
var _sway_seed: float = 0.0
var _is_mobile: bool = false

# Critter wandering / swimming state
var _wander_dir: Vector3 = Vector3.FORWARD
var _wander_timer: float = 0.0
var _hop_phase: float = 0.0
var _home_pos: Vector3 = Vector3.ZERO
var _panicking: float = 0.0
var _panic_sfx_cd: float = 0.0
var _swim_angle: float = 0.0
var _swim_radius: float = 2.8


static var shared_prop_mat: Material = null

func setup(cfg: Dictionary, model_scene: PackedScene, blades_scene: PackedScene = null) -> void:
	_is_mobile = GameSettings.is_mobile_device()
	item_name = cfg.get("name", "Voorwerp")
	model_key = cfg.get("key", "apple")
	tier = cfg.get("tier", 1)
	points = cfg.get("points", 10)
	growth_value = cfg.get("growth", 1)
	approx_radius = cfg.get("radius", 0.55)
	is_critter = cfg.get("critter", false)
	is_swimmer = cfg.get("swimmer", false)
	is_bonus_only = cfg.get("bonus_only", false)
	wind_sway = cfg.get("sway", 0.0)
	start_frozen = cfg.get("frozen", tier >= 3)
	world_id = cfg.get("world_id", 0)
	if cfg.has("swim_center"):
		swim_center = cfg["swim_center"]

	mass = cfg.get("mass", maxf(0.8, approx_radius * approx_radius * 2.0))
	linear_damp = 0.85
	angular_damp = 1.25
	can_sleep = true
	collision_layer = 2
	collision_mask = 1 | 2 | 4
	continuous_cd = false

	var half_h: float = cfg.get("height", approx_radius * 1.6) * 0.5
	visual_root = Node3D.new()
	visual_root.name = "VisualRoot"
	visual_root.position = Vector3(0.0, -half_h, 0.0)
	add_child(visual_root)

	if model_scene:
		var inst := model_scene.instantiate()
		var s: float = cfg.get("scale", 1.0)
		inst.scale = Vector3.ONE * s
		visual_root.add_child(inst)
		_enable_shadows(inst)
		if model_key == "pinwheel":
			spin_node = inst.find_child("WheelSpin", true, false) as Node3D
			spin_speed = 3.8

	if blades_scene and model_key == "windmill":
		var blades := blades_scene.instantiate()
		blades.name = "WindmillBlades"
		var s: float = cfg.get("scale", 1.0)
		blades.position = Vector3(0.0, 6.95 * s, -2.25 * s)
		blades.scale = Vector3.ONE * s
		visual_root.add_child(blades)
		_enable_shadows(blades)
		spin_node = blades
		spin_speed = 1.25
		spin_axis = "z"
	elif blades_scene and model_key == "ferris_wheel":
		var ring := blades_scene.instantiate()
		ring.name = "FerrisRing"
		var s: float = cfg.get("scale", 1.0)
		ring.position = Vector3(0.0, 5.75 * s, 0.0)
		ring.scale = Vector3.ONE * s
		visual_root.add_child(ring)
		_enable_shadows(ring)
		spin_node = ring
		spin_speed = 0.55
		spin_axis = "z"
	elif blades_scene and model_key == "carousel":
		var top := blades_scene.instantiate()
		top.name = "CarouselTop"
		var s: float = cfg.get("scale", 1.0)
		top.scale = Vector3.ONE * s
		visual_root.add_child(top)
		_enable_shadows(top)
		spin_node = top
		spin_speed = 0.95
		spin_axis = "y"

	if model_key == "fountain":
		_add_fountain_water_particles()
	elif not _is_mobile and model_key == "cottage_red":
		_add_chimney_smoke(Vector3(1.35, 6.15, 0.75))
	elif not _is_mobile and model_key == "cottage_blue":
		_add_chimney_smoke(Vector3(-1.20, 6.25, 0.90))
	elif not _is_mobile and model_key == "bakery":
		_add_chimney_smoke(Vector3(-1.75, 6.60, 0.80))
	elif not _is_mobile and model_key == "tree_blossom":
		_add_blossom_petals()

	_base_visual_scale = visual_root.scale

	var col := CollisionShape3D.new()
	var shape_type: String = cfg.get("shape", "box")
	var h_val: float = cfg.get("height", approx_radius * 1.6)
	if shape_type == "sphere":
		var sp := SphereShape3D.new()
		sp.radius = approx_radius
		col.shape = sp
	elif shape_type == "cylinder":
		var cy := CylinderShape3D.new()
		cy.radius = approx_radius
		cy.height = h_val
		col.shape = cy
	else:
		var bx := BoxShape3D.new()
		var wx: float = cfg.get("width", approx_radius * 1.8)
		var wz: float = cfg.get("depth", approx_radius * 1.8)
		bx.size = Vector3(wx, h_val, wz)
		col.shape = bx
	add_child(col)

	if start_frozen or is_swimmer or not is_critter:
		# Keep stationary loose items kinematically frozen until Bluppie bumps, inhales, or blasts them!
		freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		freeze = true
	if is_swimmer:
		collision_layer = 0
		collision_mask = 0

	add_to_group("edibles")


func is_heavy() -> bool:
	return tier >= 3


func is_consumed() -> bool:
	return _consumed


func mark_inhale_target() -> void:
	set_physics_process(true)
	_target_highlight = 0.16


func set_beacon_active(active: bool) -> void:
	if active and not _beacon_node and not _consumed:
		_beacon_node = Node3D.new()
		var beam := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.24
		cy.bottom_radius = 0.12
		cy.height = 14.0
		cy.radial_segments = 10
		cy.rings = 1
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color(1.0, 0.88, 0.22, 0.42)
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.emission_enabled = true
		bm.emission = Color(1.0, 0.84, 0.16)
		bm.emission_energy_multiplier = 2.4
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cy.material = bm
		beam.mesh = cy
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.position = Vector3(0.0, 7.2, 0.0)
		_beacon_node.add_child(beam)
		add_child(_beacon_node)
	elif not active and _beacon_node:
		_beacon_node.queue_free()
		_beacon_node = null


func _add_fountain_water_particles() -> void:
	var spray := GPUParticles3D.new()
	spray.amount = 10 if _is_mobile else 32
	spray.lifetime = 1.25
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.position = Vector3(0.0, 3.62, 0.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.16
	pm.direction = Vector3.UP
	pm.spread = 32.0
	pm.initial_velocity_min = 3.1
	pm.initial_velocity_max = 4.6
	pm.gravity = Vector3(0.0, -9.8, 0.0)
	pm.scale_min = 0.09
	pm.scale_max = 0.20
	spray.process_material = pm
	var drop := SphereMesh.new()
	drop.radius = 0.45
	drop.height = 0.9
	drop.radial_segments = 6
	drop.rings = 3
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.74, 0.96, 1.0, 0.85)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = dm
	spray.draw_pass_1 = drop
	visual_root.add_child(spray)


func _add_chimney_smoke(local_pos: Vector3) -> void:
	var smoke := GPUParticles3D.new()
	smoke.amount = 12
	smoke.lifetime = 3.2
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.position = local_pos
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.22
	pm.direction = Vector3(0.35, 1.0, 0.15)
	pm.spread = 18.0
	pm.initial_velocity_min = 0.9
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0.25, 0.22, 0.0)
	pm.scale_min = 0.35
	pm.scale_max = 0.95
	smoke.process_material = pm
	var puff := SphereMesh.new()
	puff.radius = 0.45
	puff.height = 0.9
	puff.radial_segments = 6
	puff.rings = 3
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.97, 0.97, 0.99, 0.48)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = sm
	smoke.draw_pass_1 = puff
	visual_root.add_child(smoke)


func _add_blossom_petals() -> void:
	var petals := GPUParticles3D.new()
	petals.amount = 16
	petals.lifetime = 3.6
	petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	petals.position = Vector3(0.0, 3.3, 0.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 1.7
	pm.direction = Vector3(0.8, -0.5, 0.3)
	pm.spread = 35.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.3
	pm.gravity = Vector3(0.25, -0.65, 0.12)
	pm.scale_min = 0.07
	pm.scale_max = 0.14
	petals.process_material = pm
	var pmesh := BoxMesh.new()
	pmesh.size = Vector3(0.6, 0.14, 0.45)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(1.0, 0.72, 0.86)
	pmat.emission_enabled = true
	pmat.emission = Color(1.0, 0.66, 0.84)
	pmat.emission_energy_multiplier = 0.35
	pmesh.material = pmat
	petals.draw_pass_1 = pmesh
	visual_root.add_child(petals)


func _enable_shadows(node: Node) -> void:
	# Share ONE single Lambert zero-specular vertex-color material across ALL world props -> massive batching win!
	# And skip real-time shadow casting on small Tier-1/2 props on mobile!
	var cast_sh: bool = (tier >= 3) if _is_mobile else (tier >= 2 or is_critter)
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if shared_prop_mat != null:
			mi.material_override = shared_prop_mat
	for c in node.get_children():
		_enable_shadows(c)


func _ready() -> void:
	_home_pos = global_position
	_sway_seed = randf() * TAU
	_swim_angle = randf() * TAU
	_swim_radius = randf_range(2.2, 4.2)
	_wander_timer = randf_range(0.5, 2.5)
	_pick_wander_dir()


func _physics_process(delta: float) -> void:
	if _consumed:
		return

	# Fast mobile & desktop early-out for stationary frozen or sleeping props (~90% of all items!)
	if (freeze or sleeping) and not is_critter and not is_swimmer and not _being_inhaled and _target_highlight <= 0.0 and _wobble_timer <= 0.0 and _uproot_strain <= 0.0 and _inhale_progress <= 0.0:
		# Frozen props only move through suction or unfreeze_dynamic(). A sleeping
		# body can also wake on collision, so keep its physics callback enabled.
		if freeze and not spin_node and wind_sway <= 0.0:
			set_physics_process(false)
			return
		if spin_node:
			if spin_axis == "y":
				spin_node.rotate_y(delta * spin_speed)
			else:
				spin_node.rotate_z(delta * spin_speed)
		if wind_sway > 0.0 and visual_root:
			var now_s := Time.get_ticks_msec() * 0.001
			var sw := sin(now_s * 1.9 + _sway_seed) * wind_sway
			var sw2 := cos(now_s * 1.45 + _sway_seed * 1.3) * wind_sway * 0.7
			visual_root.rotation = Vector3(sw2, 0.0, sw)
		return

	var now := Time.get_ticks_msec() * 0.001
	if _panic_sfx_cd > 0.0:
		_panic_sfx_cd -= delta
	if _target_highlight > 0.0:
		_target_highlight = maxf(0.0, _target_highlight - delta)
		if visual_root and _inhale_progress <= 0.01:
			var pulse := 1.0 + sin(now * 26.0) * 0.075
			visual_root.scale = _base_visual_scale * pulse
	elif visual_root and not _being_inhaled and _inhale_progress <= 0.01 and not is_critter:
		visual_root.scale = visual_root.scale.lerp(_base_visual_scale, minf(1.0, delta * 12.0))

	if spin_node:
		if spin_axis == "y":
			spin_node.rotate_y(delta * spin_speed)
		else:
			spin_node.rotate_z(delta * spin_speed)

	if wind_sway > 0.0 and freeze and _wobble_timer <= 0.0 and _uproot_strain <= 0.01 and visual_root:
		var sw := sin(now * 1.9 + _sway_seed) * wind_sway
		var sw2 := cos(now * 1.45 + _sway_seed * 1.3) * wind_sway * 0.7
		visual_root.rotation = Vector3(sw2, 0.0, sw)
	elif _wobble_timer > 0.0:
		_wobble_timer -= delta
		_wobble_phase += delta * 36.0
		if visual_root:
			var w := sin(_wobble_phase) * 0.10 * clampf(_wobble_timer * 4.0, 0.0, 1.0)
			visual_root.rotation = Vector3(w, 0.0, cos(_wobble_phase * 0.8) * w)
	elif visual_root and not _being_inhaled:
		visual_root.rotation = visual_root.rotation.lerp(Vector3.ZERO, minf(1.0, delta * 12.0))

	if is_swimmer and freeze and not _being_inhaled:
		_swim_angle += delta * 0.38
		var target_x := swim_center.x + cos(_swim_angle) * _swim_radius
		var target_z := swim_center.y + sin(_swim_angle) * (_swim_radius * 0.75)
		var bob := sin(now * 4.2 + _sway_seed) * 0.055
		global_position = Vector3(target_x, -0.06 + bob, target_z)
		var tangent := Vector2(-sin(_swim_angle), cos(_swim_angle) * 0.75).normalized()
		rotation.y = atan2(-tangent.x, -tangent.y)
		if visual_root:
			visual_root.rotation.z = sin(now * 4.2 + _sway_seed) * 0.08

	if is_critter and not _being_inhaled and not freeze:
		_update_critter(delta)

	if not _being_inhaled:
		if not is_swimmer and (collision_layer == 0 or (collision_mask & 4) == 0):
			collision_layer = 2
			collision_mask = 1 | 2 | 4
		if _uproot_strain > 0.0:
			_uproot_strain = maxf(0.0, _uproot_strain - delta * 1.8)
		if _inhale_progress > 0.0:
			_inhale_progress = maxf(0.0, _inhale_progress - delta * 2.8)
			if visual_root:
				visual_root.scale = _base_visual_scale * lerpf(1.0, 0.25, _inhale_progress)
			gravity_scale = 1.0

	_being_inhaled = false

	# === VICTORY-SAFE PHYSICS: Buoyancy in water + Soft arena containment + Hole drop ===
	var pos := global_position
	var d_hole := Vector2(pos.x, pos.z).distance_to(HOLE_POS)

	# 1. Float buoyantly if a dynamic item drops into water — NEVER sink invisibly underwater!
	if not freeze and d_hole > HOLE_RADIUS + 2.6 and pos.y < WATER_LEVEL + 0.02 and pos.y > -5.5:
		var buoyancy := (WATER_LEVEL + 0.18 - pos.y) * 26.0
		apply_central_force(Vector3(0.0, mass * buoyancy, 0.0))
		linear_velocity.y *= 0.90

	# 2. Keep dynamic items inside playable bounds so nothing ever rolls lost behind outer hills or off-island!
	var r_world := Vector2(pos.x, pos.z).length()
	var max_r := 44.0 if world_id == 2 else 53.0
	if not freeze and r_world > max_r and d_hole > HOLE_RADIUS + 2.0:
		var inward := Vector2(-pos.x, -pos.z).normalized()
		apply_central_force(Vector3(inward.x, 0.15, inward.y) * mass * 22.0)

	# 3. Giant Hole funnel & pit drop!
	if not freeze and d_hole < HOLE_RADIUS + 0.95 and pos.y < 3.5:
		var inward := Vector3(HOLE_POS.x - pos.x, -0.45, HOLE_POS.y - pos.z).normalized()
		var pull_strength := 8.8 if d_hole < HOLE_RADIUS + 0.35 else 4.5
		apply_central_force(inward * mass * pull_strength)

	if not _announced_fall and d_hole < HOLE_RADIUS + 1.2 and pos.y < -2.3:
		_announced_fall = true
		if freeze:
			unfreeze_dynamic()
		started_falling_in_hole.emit(self)

	if pos.y < -17.5:
		_consumed = true
		fell_into_hole.emit(self)
		queue_free()


func _update_critter(delta: float) -> void:
	var pos := global_position
	var d_hole := Vector2(pos.x, pos.z).distance_to(HOLE_POS)
	if pos.y < -1.5:
		return

	_wander_timer -= delta
	if _panicking > 0.0:
		_panicking -= delta
	if _wander_timer <= 0.0:
		_wander_timer = randf_range(1.6, 3.8)
		_pick_wander_dir()

	if d_hole < HOLE_RADIUS + 4.2:
		var away := Vector3(pos.x - HOLE_POS.x, 0.0, pos.z - HOLE_POS.y).normalized()
		_wander_dir = away

	var speed := 3.2 if _panicking > 0.0 else 1.4
	linear_velocity.x = lerpf(linear_velocity.x, _wander_dir.x * speed, delta * 3.5)
	linear_velocity.z = lerpf(linear_velocity.z, _wander_dir.z * speed, delta * 3.5)

	_hop_phase += delta * (11.0 if _panicking > 0.0 else 5.8)
	if absf(linear_velocity.y) < 0.25 and sin(_hop_phase) > 0.90:
		linear_velocity.y = 2.9 if _panicking > 0.0 else 1.55

	if visual_root:
		var waddle := sin(_hop_phase)
		visual_root.rotation.z = waddle * (0.16 if _panicking > 0.0 else 0.09)
		var stretch := maxf(0.0, linear_velocity.y) * 0.05
		visual_root.scale = _base_visual_scale * Vector3(1.0 - stretch * 0.4, 1.0 + stretch, 1.0 - stretch * 0.4)

	var target_yaw := atan2(-_wander_dir.x, -_wander_dir.z)
	var cur_euler := rotation
	rotation = Vector3(
		lerpf(cur_euler.x, 0.0, delta * 6.0),
		lerp_angle(cur_euler.y, target_yaw, delta * 5.0),
		lerpf(cur_euler.z, 0.0, delta * 6.0)
	)
	angular_velocity *= 0.85


func _pick_wander_dir() -> void:
	var to_home := _home_pos - global_position
	to_home.y = 0.0
	if to_home.length() > 8.5:
		_wander_dir = to_home.normalized()
	else:
		var a := randf() * TAU
		_wander_dir = Vector3(cos(a), 0.0, sin(a))


func unfreeze_dynamic() -> void:
	if freeze:
		set_physics_process(true)
		is_swimmer = false
		freeze = false
		sleeping = false


func apply_suction(mouth_pos: Vector3, player_tier: int, player_scale: float, free_eat: bool, delta: float) -> String:
	"""Tactile, weighty Kirby-style inhale!
	Light snacks pull cleanly in ~0.5s; medium props wiggle briefly (~0.9s);
	big buildings & landmarks visibly strain & lean (~0.75s) before tearing loose & compressing!
	"""
	if _consumed:
		return "swallowed"

	set_physics_process(true)
	var to_mouth := mouth_pos - global_position
	var dist := to_mouth.length()

	if not free_eat and tier > player_tier:
		_wobble_timer = 0.22
		if is_critter:
			_trigger_panic()
		if not freeze and tier == player_tier + 1:
			apply_central_force(to_mouth.normalized() * mass * 5.5)
		return "too_big"

	_being_inhaled = true
	if is_critter:
		_trigger_panic()

	# Weight-based uproot strain! Makes sucking up crates, trees & houses feel delightfully tactile, not instant!
	var strain_time := 0.0
	match tier:
		1:
			strain_time = 0.04
		2:
			strain_time = 0.24
		3:
			strain_time = 0.48
		_:
			strain_time = 0.78

	if strain_time > 0.05 and _uproot_strain < 1.0:
		_uproot_strain = minf(1.0, _uproot_strain + delta / strain_time)
		if visual_root:
			var t_ms := Time.get_ticks_msec() * 0.045
			var shake_amp := lerpf(0.04, 0.14, _uproot_strain)
			visual_root.rotation = Vector3(sin(t_ms) * shake_amp, 0.0, cos(t_ms * 1.15) * shake_amp)
		return "straining"

	if freeze:
		unfreeze_dynamic()

	gravity_scale = 0.10
	collision_mask = 1
	collision_layer = 0

	var dir := to_mouth.normalized()
	var swirl_tangent := dir.cross(Vector3.UP)
	if swirl_tangent.length_squared() < 0.01:
		swirl_tangent = Vector3.RIGHT
	else:
		swirl_tangent = swirl_tangent.normalized()

	# Controlled, juicy Kirby suction speed scaled by weight tier (no hyper-vacuum teleport!)
	var far_spd := 5.6
	var near_spd := 10.6
	match tier:
		2:
			far_spd = 4.6
			near_spd = 9.0
		3:
			far_spd = 3.7
			near_spd = 7.4
		4:
			far_spd = 2.9
			near_spd = 6.2

	var max_span := 8.5 * player_scale + approx_radius
	var prox := clampf(1.0 - dist / max_span, 0.0, 1.0)
	var pull_speed := lerpf(far_spd, near_spd, prox * prox) * (0.88 + 0.18 * player_scale)
	var swirl_strength := clampf(dist * 0.26, 0.0, 1.8)
	var desired_vel := dir * pull_speed + swirl_tangent * swirl_strength
	desired_vel.y += clampf((mouth_pos.y - global_position.y) * 2.4, -3.5, 4.5)
	linear_velocity = linear_velocity.lerp(desired_vel, minf(1.0, delta * 6.5))
	angular_velocity = angular_velocity.lerp(Vector3(2.2, 3.8, 1.8), delta * 4.5)

	var shrink_start := maxf(2.6 * player_scale, approx_radius * 2.05)
	if dist < shrink_start:
		_inhale_progress = clampf(1.0 - (dist / shrink_start), 0.0, 1.0)
		if visual_root:
			visual_root.scale = _base_visual_scale * lerpf(1.0, 0.10, _inhale_progress)

	var gulp_dist := maxf(1.05 * player_scale, 0.82) + approx_radius * 0.24
	if dist < gulp_dist:
		_consumed = true
		swallowed.emit(self)
		queue_free()
		return "swallowed"

	return "pulling"


func _trigger_panic() -> void:
	_panicking = 1.4
	if _panic_sfx_cd <= 0.0:
		_panic_sfx_cd = 2.4
		critter_panicked.emit(self)


func launch_by_impact(impulse: Vector3) -> void:
	if _consumed:
		return
	if freeze:
		unfreeze_dynamic()
	if is_critter:
		_trigger_panic()
	apply_central_impulse(impulse)
	apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * impulse.length() * 0.25)
