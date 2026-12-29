extends CharacterBody3D
class_name KirbyEnemy

# Polished, friendly, readable Kirby-style Enemy & Landmark Mini-Boss:
# - Relaxed patrol pace with cute surprised '!' hop before gently approaching (never swarms!).
# - Can be inhaled (B) for Copy Abilities, roasted by Fire Breath, frozen into a kickable sliding
#   3D Ice Cube by Ice Breath, zapped by Spark Dome, or hit by a sharp Star Shot (X) / Roll-Boost (Y)!

signal swallowed(enemy: KirbyEnemy)
signal defeated(enemy: KirbyEnemy, by_hole: bool, by_ice_strike: bool)
signal boss_dropped_stars(pos: Vector3)

const HOLE_POS := Vector2(18.0, 12.0)
const HOLE_RADIUS := 6.2
const WATER_LEVEL := -0.34

var enemy_kind: String = "wobbel"
var display_name: String = "Wobbel"
var copy_ability: String = "star"
var is_boss: bool = false
var points: int = 120
var growth_value: int = 3
var max_hp: int = 1
var hp: int = 1
var approx_radius: float = 0.62

var visual_root: Node3D
var _base_visual_scale: Vector3 = Vector3.ONE
var _ice_block: MeshInstance3D
var _dizzy_ring: Node3D
var _hp_stars_node: Node3D
var _beacon_node: Node3D
var _shadow_blob: MeshInstance3D
var _world_ref: Node = null

var _home_pos: Vector3 = Vector3.ZERO
var _patrol_dir: Vector3 = Vector3.FORWARD
var _patrol_timer: float = 0.0
var _hop_phase: float = 0.0
var _noticed_player: bool = false
var _surprise_timer: float = 0.0
var _boss_jump_cd: float = 3.8
var _boss_in_air: bool = false

var _being_inhaled: bool = false
var _target_highlight: float = 0.0
var _inhale_strain: float = 0.0
var _inhale_progress: float = 0.0
var _frozen_timer: float = 0.0
var _ice_slide_vel: Vector3 = Vector3.ZERO
var _dizzy_timer: float = 0.0
var _hurt_flash: float = 0.0
var _knockback_vel: Vector3 = Vector3.ZERO
var _consumed: bool = false


func setup(cfg: Dictionary, model_scene: PackedScene, world_node: Node) -> void:
	enemy_kind = cfg.get("kind", "wobbel")
	display_name = cfg.get("name", "Wobbel")
	copy_ability = cfg.get("ability", "star")
	is_boss = cfg.get("boss", false)
	points = cfg.get("points", 120)
	growth_value = cfg.get("growth", 3)
	max_hp = cfg.get("hp", 3 if is_boss else 1)
	hp = max_hp
	approx_radius = cfg.get("radius", 1.35 if is_boss else 0.58)
	_world_ref = world_node

	collision_layer = 16
	collision_mask = 1 | 4
	floor_max_angle = deg_to_rad(52.0)

	visual_root = Node3D.new()
	visual_root.name = "VisualRoot"
	add_child(visual_root)

	if model_scene:
		var inst := model_scene.instantiate()
		var s: float = float(cfg.get("scale", 1.0))
		inst.scale = Vector3.ONE * s
		visual_root.add_child(inst)
		_enable_shadows(inst)
	_base_visual_scale = visual_root.scale

	var col := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = approx_radius
	col.shape = sp
	col.position = Vector3(0.0, approx_radius, 0.0)
	add_child(col)

	# Soft crisp ground contact shadow under every enemy!
	_shadow_blob = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = approx_radius * 0.95
	disc.bottom_radius = approx_radius * 0.95
	disc.height = 0.02
	disc.radial_segments = 12
	disc.rings = 1
	var shmat := StandardMaterial3D.new()
	shmat.albedo_color = Color(0.04, 0.08, 0.16, 0.30)
	shmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material = shmat
	_shadow_blob.mesh = disc
	_shadow_blob.position = Vector3(0.0, 0.03, 0.0)
	_shadow_blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow_blob)

	# Sparkling translucent 3D Ice Cube when frozen by Ice Kirby's Frost Breath!
	_ice_block = MeshInstance3D.new()
	var ibox := BoxMesh.new()
	var bsz := approx_radius * 2.35
	ibox.size = Vector3(bsz, bsz * 1.05, bsz)
	var imat := StandardMaterial3D.new()
	imat.albedo_color = Color(0.68, 0.95, 1.0, 0.62)
	imat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	imat.roughness = 0.06
	imat.metallic = 0.12
	imat.emission_enabled = true
	imat.emission = Color(0.40, 0.88, 1.0)
	imat.emission_energy_multiplier = 0.85
	ibox.material = imat
	_ice_block.mesh = ibox
	_ice_block.position = Vector3(0.0, approx_radius * 1.05, 0.0)
	_ice_block.visible = false
	_ice_block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ice_block)

	# Spinning dizzy stars ring for stunned Boss!
	_dizzy_ring = Node3D.new()
	_dizzy_ring.position = Vector3(0.0, approx_radius * 2.25, 0.0)
	_dizzy_ring.visible = false
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1.0, 0.88, 0.22)
	smat.emission_enabled = true
	smat.emission = Color(1.0, 0.82, 0.14)
	smat.emission_energy_multiplier = 2.0
	for i in range(4):
		var st := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.32, 0.32, 0.16)
		pm.material = smat
		st.mesh = pm
		st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := i * TAU / 4.0
		st.position = Vector3(cos(a) * (approx_radius * 0.9), 0.0, sin(a) * (approx_radius * 0.9))
		_dizzy_ring.add_child(st)
	add_child(_dizzy_ring)

	if is_boss:
		_hp_stars_node = Node3D.new()
		_hp_stars_node.position = Vector3(0.0, approx_radius * 2.55, 0.0)
		add_child(_hp_stars_node)
		_rebuild_boss_hp_stars()

	add_to_group("enemies")


func _rebuild_boss_hp_stars() -> void:
	if not _hp_stars_node:
		return
	for c in _hp_stars_node.get_children():
		c.queue_free()
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1.0, 0.32, 0.42)
	smat.emission_enabled = true
	smat.emission = Color(1.0, 0.28, 0.38)
	smat.emission_energy_multiplier = 1.6
	for i in range(hp):
		var m := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.20
		sp.height = 0.40
		sp.radial_segments = 8
		sp.rings = 4
		sp.material = smat
		m.mesh = sp
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3((float(i) - float(hp - 1) * 0.5) * 0.56, 0.0, 0.0)
		_hp_stars_node.add_child(m)


func _enable_shadows(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if EdibleItem.shared_prop_mat != null:
			mi.material_override = EdibleItem.shared_prop_mat
	for c in node.get_children():
		_enable_shadows(c)


func _ready() -> void:
	_home_pos = global_position
	_patrol_timer = randf_range(1.4, 3.2)
	_pick_patrol_dir()


func is_frozen() -> bool:
	return _frozen_timer > 0.0


func mark_inhale_target() -> void:
	_target_highlight = 0.16


func kick_ice_cube(dir: Vector3) -> void:
	if _frozen_timer <= 0.0 or _consumed:
		return
	var flat := Vector3(dir.x, 0.0, dir.z)
	flat = flat.normalized() if flat.length() > 0.05 else Vector3.FORWARD
	_ice_slide_vel = flat * 19.0
	_frozen_timer = maxf(_frozen_timer, 3.2)


func set_beacon_active(active: bool) -> void:
	if active and not _beacon_node:
		_beacon_node = Node3D.new()
		var beam := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.28
		cy.bottom_radius = 0.14
		cy.height = 14.0
		cy.radial_segments = 10
		cy.rings = 1
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color(1.0, 0.88, 0.24, 0.42)
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.emission_enabled = true
		bm.emission = Color(1.0, 0.84, 0.18)
		bm.emission_energy_multiplier = 2.2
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


func is_harmless_right_now() -> bool:
	return _consumed or _being_inhaled or _frozen_timer > 0.0 or _dizzy_timer > 0.0 or _hurt_flash > 0.0 or _surprise_timer > 0.0


func _physics_process(delta: float) -> void:
	if _consumed:
		return

	var now := Time.get_ticks_msec() * 0.001
	if _target_highlight > 0.0:
		_target_highlight = maxf(0.0, _target_highlight - delta)
	if _hurt_flash > 0.0:
		_hurt_flash -= delta
		if visual_root:
			visual_root.visible = int(_hurt_flash * 22.0) % 2 == 0 or _hurt_flash <= 0.0
	elif visual_root and not visual_root.visible:
		visual_root.visible = true

	if _frozen_timer > 0.0:
		_frozen_timer -= delta
		if _frozen_timer <= 0.0:
			if _ice_block:
				_ice_block.visible = false
			_ice_slide_vel = Vector3.ZERO
	if _dizzy_timer > 0.0:
		_dizzy_timer -= delta
		if _dizzy_ring:
			_dizzy_ring.visible = true
			_dizzy_ring.rotate_y(delta * 5.2)
		if _dizzy_timer <= 0.0:
			if _dizzy_ring:
				_dizzy_ring.visible = false
			if is_boss and hp <= 0:
				hp = 1
				_rebuild_boss_hp_stars()
	elif _dizzy_ring:
		_dizzy_ring.visible = false

	if _hp_stars_node:
		_hp_stars_node.position.y = approx_radius * 2.55 + sin(now * 4.0) * 0.12

	# Check Giant Hole drop!
	var pos := global_position
	var d_hole := Vector2(pos.x, pos.z).distance_to(HOLE_POS)
	if d_hole < HOLE_RADIUS + 0.6 and pos.y < -15.5:
		_consumed = true
		defeated.emit(self, true, _frozen_timer > 0.0)
		queue_free()
		return

	# Release from suction -> smoothly restore scale
	if not _being_inhaled:
		if _inhale_progress > 0.0:
			_inhale_progress = maxf(0.0, _inhale_progress - delta * 3.0)
			if visual_root:
				visual_root.scale = _base_visual_scale * lerpf(1.0, 0.25, _inhale_progress)
		_inhale_strain = maxf(0.0, _inhale_strain - delta * 2.5)

	if _being_inhaled:
		_being_inhaled = false
		move_and_slide()
		return

	# Sliding Frozen Ice Cube bowling physics! (Classic Ice Kirby!)
	if _frozen_timer > 0.0:
		if _ice_slide_vel.length() > 0.5:
			velocity.x = _ice_slide_vel.x
			velocity.z = _ice_slide_vel.z
			_ice_slide_vel = _ice_slide_vel.lerp(Vector3.ZERO, minf(1.0, delta * 1.15))
			# Bowl over dynamic props & other enemies while sliding!
			for node in get_tree().get_nodes_in_group("edibles"):
				if node is EdibleItem and is_instance_valid(node):
					var it := node as EdibleItem
					if it.global_position.distance_to(global_position) < approx_radius + it.approx_radius + 0.5 and it.tier <= 2:
						it.launch_by_impact((_ice_slide_vel.normalized() + Vector3(0, 0.35, 0)) * minf(it.mass, 8.0) * 14.0)
			for en_node in get_tree().get_nodes_in_group("enemies"):
				if en_node is KirbyEnemy and en_node != self and is_instance_valid(en_node):
					var other := en_node as KirbyEnemy
					if other.global_position.distance_to(global_position) < approx_radius + other.approx_radius + 0.4:
						other.take_ability_hit(global_position, "ice_strike", 2)
			# Pull smoothly into Hole lip when sliding close!
			if d_hole < HOLE_RADIUS + 2.4:
				var into := Vector3(HOLE_POS.x - pos.x, -0.5, HOLE_POS.y - pos.z).normalized()
				_ice_slide_vel = into * 14.0
		else:
			velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 3.5))
			velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 3.5))
		velocity.y -= 20.0 * delta
		move_and_slide()
		return

	# Knockback decay
	if _knockback_vel.length_squared() > 0.05:
		velocity.x = _knockback_vel.x
		velocity.z = _knockback_vel.z
		_knockback_vel = _knockback_vel.lerp(Vector3.ZERO, minf(1.0, delta * 3.8))
		velocity.y -= 20.0 * delta
		move_and_slide()
		return

	# Dizzy -> wobbles in place waiting to be inhaled!
	if _dizzy_timer > 0.0:
		velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 8.0))
		velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 8.0))
		velocity.y -= 20.0 * delta
		if visual_root:
			visual_root.rotation.z = sin(now * 9.0) * 0.20
		move_and_slide()
		return

	var player_pos := Vector3.ZERO
	var has_player := false
	if _world_ref and _world_ref.get("player") != null:
		var pl: Node3D = _world_ref.get("player")
		if is_instance_valid(pl) and pl.get("playing_active"):
			player_pos = pl.global_position
			has_player = true

	var dist_to_player := pos.distance_to(player_pos) if has_player else 999.0

	if is_boss:
		_update_boss_ai(delta, now, player_pos, dist_to_player, d_hole)
	else:
		_update_minion_ai(delta, now, player_pos, dist_to_player, d_hole)

	if global_position.y < WATER_LEVEL + 0.05 and d_hole > HOLE_RADIUS + 2.0:
		velocity.y = maxf(velocity.y, 4.8)
		var to_dry := _home_pos - global_position
		to_dry.y = 0.0
		if to_dry.length() > 0.5:
			var dn := to_dry.normalized()
			_patrol_dir = dn
			velocity.x = lerpf(velocity.x, dn.x * 4.2, minf(1.0, delta * 6.0))
			velocity.z = lerpf(velocity.z, dn.z * 4.2, minf(1.0, delta * 6.0))
	var r_world := Vector2(global_position.x, global_position.z).length()
	var max_r := 40.0 if (_world_ref and int(_world_ref.get("current_world_id")) == 2) else 48.0
	if r_world > max_r:
		var inward := Vector2(-global_position.x, -global_position.z).normalized()
		_patrol_dir = Vector3(inward.x, 0.0, inward.y)
		velocity.x = lerpf(velocity.x, inward.x * 3.2, delta * 5.0)
		velocity.z = lerpf(velocity.z, inward.y * 3.2, delta * 5.0)

	if not is_on_floor():
		velocity.y -= 20.0 * delta
	move_and_slide()


func _update_minion_ai(delta: float, now: float, player_pos: Vector3, dist_p: float, d_hole: float) -> void:
	# Gentle, cozy Nintendo Kirby pace! Only notices Bluppie up close (< 7.2m) with a cute '!' hop first!
	if dist_p < 7.2:
		if not _noticed_player:
			_noticed_player = true
			_surprise_timer = 0.55
			if is_on_floor():
				velocity.y = 4.6
	elif dist_p > 10.5:
		_noticed_player = false

	if _surprise_timer > 0.0:
		_surprise_timer -= delta
		velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 10.0))
		velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 10.0))
		var to_p := player_pos - global_position
		if to_p.length() > 0.2:
			visual_root.rotation.y = lerp_angle(visual_root.rotation.y, atan2(-to_p.x, -to_p.z), minf(1.0, delta * 12.0))
		visual_root.scale = _base_visual_scale * Vector3(0.92, 1.15, 0.92)
		return

	_patrol_timer -= delta
	if _patrol_timer <= 0.0:
		_patrol_timer = randf_range(2.2, 4.4)
		_pick_patrol_dir()

	var move_spd := 1.25
	if d_hole < HOLE_RADIUS + 4.8:
		_patrol_dir = Vector3(global_position.x - HOLE_POS.x, 0.0, global_position.z - HOLE_POS.y).normalized()
		move_spd = 2.4
	elif _noticed_player and dist_p < 8.5:
		var to_p := player_pos - global_position
		to_p.y = 0.0
		if to_p.length() > 0.5:
			_patrol_dir = to_p.normalized()
		move_spd = 1.75

	velocity.x = lerpf(velocity.x, _patrol_dir.x * move_spd, minf(1.0, delta * 4.0))
	velocity.z = lerpf(velocity.z, _patrol_dir.z * move_spd, minf(1.0, delta * 4.0))

	_hop_phase += delta * (6.2 if _noticed_player else 4.6)
	if is_on_floor() and sin(_hop_phase) > 0.95:
		velocity.y = 3.2 if (enemy_kind == "vlammetje" or enemy_kind == "vonkje") else 2.0

	var yaw := atan2(-_patrol_dir.x, -_patrol_dir.z)
	visual_root.rotation.y = lerp_angle(visual_root.rotation.y, yaw, minf(1.0, delta * 7.0))
	visual_root.rotation.z = lerpf(visual_root.rotation.z, sin(_hop_phase) * 0.12, minf(1.0, delta * 12.0))
	var bounce_s := 1.0 + sin(_hop_phase * 2.0) * 0.05
	var target_sc := _base_visual_scale * Vector3(1.0 / sqrt(bounce_s), bounce_s, 1.0 / sqrt(bounce_s))
	visual_root.scale = visual_root.scale.lerp(target_sc, minf(1.0, delta * 12.0))


func _update_boss_ai(delta: float, now: float, player_pos: Vector3, dist_p: float, d_hole: float) -> void:
	# Boss peacefully guards his own landmark arena until Bluppie approaches (< 13m)!
	var from_home := global_position - _home_pos
	from_home.y = 0.0
	var in_arena := dist_p < 13.5 and from_home.length() < 15.0

	_boss_jump_cd -= delta
	if in_arena:
		var to_p := player_pos - global_position
		to_p.y = 0.0
		if to_p.length() > 1.0:
			_patrol_dir = to_p.normalized()
	elif from_home.length() > 9.0:
		_patrol_dir = (-from_home).normalized()
	elif _patrol_timer <= 0.0:
		_patrol_timer = 3.0
		_pick_patrol_dir()
	else:
		_patrol_timer -= delta

	if d_hole < HOLE_RADIUS + 5.5:
		_patrol_dir = Vector3(global_position.x - HOLE_POS.x, 0.0, global_position.z - HOLE_POS.y).normalized()

	var spd := 2.2 if in_arena else 1.2
	velocity.x = lerpf(velocity.x, _patrol_dir.x * spd, minf(1.0, delta * 3.5))
	velocity.z = lerpf(velocity.z, _patrol_dir.z * spd, minf(1.0, delta * 3.5))

	if is_on_floor():
		if _boss_in_air:
			_boss_in_air = false
			boss_dropped_stars.emit(global_position)
		if _boss_jump_cd <= 0.0 and in_arena:
			_boss_jump_cd = randf_range(3.8, 5.2)
			velocity.y = 10.2
			_boss_in_air = true

	var yaw := atan2(-_patrol_dir.x, -_patrol_dir.z)
	visual_root.rotation.y = lerp_angle(visual_root.rotation.y, yaw, minf(1.0, delta * 4.8))
	visual_root.rotation.z = sin(now * 4.5) * 0.09


func _pick_patrol_dir() -> void:
	var to_home := _home_pos - global_position
	to_home.y = 0.0
	if to_home.length() > 7.5:
		_patrol_dir = to_home.normalized()
	else:
		var a := randf() * TAU
		_patrol_dir = Vector3(cos(a), 0.0, sin(a))


func take_ability_hit(from_pos: Vector3, power_kind: String, damage: int = 1) -> void:
	if _consumed or _hurt_flash > 0.0:
		return
	var push := (global_position - from_pos)
	push.y = 0.0
	push = push.normalized() if push.length() > 0.05 else Vector3.FORWARD

	# Ice Breath freezes minions into a gleaming kickable 3D Ice Cube!
	if power_kind == "ice" and not is_boss:
		if _frozen_timer <= 0.0:
			_frozen_timer = 7.5
			if _ice_block:
				_ice_block.visible = true
			_hurt_flash = 0.25
			_knockback_vel = push * 3.2
			velocity.y = 2.6
		return

	# If ALREADY frozen and hit by Star/Dash/Fire -> kick the Ice Cube sliding!
	if _frozen_timer > 0.0 and (power_kind == "dash" or power_kind == "star"):
		kick_ice_cube(push)
		return

	_hurt_flash = 0.36
	if is_boss:
		hp = maxi(0, hp - damage)
		_rebuild_boss_hp_stars()
		_knockback_vel = push * 7.5
		velocity.y = 5.2
		if hp <= 0:
			_dizzy_timer = 12.0
		return

	hp -= damage
	if hp <= 0:
		_consumed = true
		defeated.emit(self, false, power_kind == "ice_strike")
		queue_free()
	else:
		_knockback_vel = push * 10.0
		velocity.y = 4.5


func apply_suction(mouth_pos: Vector3, player_scale: float, free_eat: bool, delta: float) -> String:
	if _consumed:
		return "swallowed"

	if is_boss and _dizzy_timer <= 0.0:
		if not free_eat or hp > 1:
			if visual_root:
				visual_root.rotation.z = sin(Time.get_ticks_msec() * 0.04) * 0.14
			return "boss_shielded"

	_being_inhaled = true
	var to_mouth := mouth_pos - (global_position + Vector3(0.0, approx_radius * 0.85, 0.0))
	var dist := to_mouth.length()

	var resist_dur := 0.72 if is_boss else (0.12 if _frozen_timer > 0.0 else 0.22)
	_inhale_strain = minf(1.0, _inhale_strain + delta / resist_dur)
	if _inhale_strain < 1.0:
		if visual_root:
			visual_root.rotation.z = sin(Time.get_ticks_msec() * 0.05) * 0.22
		velocity = to_mouth.normalized() * 1.4
		return "pulling"

	var dir := to_mouth.normalized()
	var swirl := dir.cross(Vector3.UP)
	swirl = swirl.normalized() if swirl.length_squared() > 0.01 else Vector3.RIGHT

	var pull_spd := lerpf(10.0, 5.2, clampf(dist / (7.5 * player_scale + approx_radius), 0.0, 1.0)) * (0.88 + 0.20 * player_scale)
	if is_boss:
		pull_spd *= 0.72
	velocity = dir * pull_spd + swirl * clampf(dist * 0.28, 0.0, 1.6)
	if visual_root:
		visual_root.rotate_y(delta * 8.0)

	var shrink_start := maxf(2.4 * player_scale, approx_radius * 2.1)
	if dist < shrink_start:
		_inhale_progress = clampf(1.0 - (dist / shrink_start), 0.0, 1.0)
		if visual_root:
			visual_root.scale = _base_visual_scale * lerpf(1.0, 0.12, _inhale_progress)

	var gulp_dist := maxf(1.05 * player_scale, 0.85) + approx_radius * 0.24
	if dist < gulp_dist:
		_consumed = true
		swallowed.emit(self)
		queue_free()
		return "swallowed"

	return "pulling"
