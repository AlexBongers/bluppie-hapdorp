extends SceneTree

# Run with --fixed-fps 60 so every build gets the same number of physics steps.
# _start_game saves settings: use a disposable data directory (see README).
const WARMUP := 120
const SAMPLES := 600


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var data := OS.get_environment("XDG_DATA_HOME")
	if not OS.get_cmdline_user_args().has("--simulate-mobile") or not data.begins_with("/tmp/") or not OS.get_user_data_dir().begins_with(data + "/"):
		printerr("Use --simulate-mobile and an isolated XDG_DATA_HOME as described in README.md")
		quit(1)
		return
	seed(12345)
	# Desktop doesn't apply project.godot's .mobile overrides automatically.
	# Use a fixed render target even if the desktop tiles/resizes the window.
	var view := SubViewport.new()
	view.size = Vector2i(1920, 1200)
	view.size_2d_override = Vector2i(1280, 800)
	view.size_2d_override_stretch = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_DISABLED
	root.add_child(view)
	var rid := view.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	RenderingServer.directional_shadow_atlas_set_size(1024, false)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
	var world := load("res://scenes/main.tscn").instantiate() as VillageWorld
	view.add_child(world)
	world.settings.high_quality = OS.get_cmdline_user_args().has("--quality")
	world.settings.party_time_mode = false
	world.touch_controls.set_force_preview(true)
	world._start_game(true)
	Engine.max_fps = 0
	var controls := world.touch_controls
	for i in WARMUP:
		controls.inhale_pressed = i >= 96
		await process_frame
	var draws := 0.0
	var gpu_ms := 0.0
	var primitives := 0.0
	var times := PackedInt64Array()
	var start := Time.get_ticks_usec()
	var last := start
	for i in SAMPLES:
		controls.move_vector = Vector2.UP if i < 240 or i >= 420 else Vector2.ZERO
		controls.inhale_pressed = i < 210 or i >= 480
		controls.camera_drag_delta.x = 5.6 if i >= 240 and i < 420 else 0.0
		controls.jump_pressed = i == 360
		await process_frame
		var now := Time.get_ticks_usec()
		times.append(now - last)
		last = now
		gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		primitives += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	times.sort()
	var mean_ms := (last - start) / (1000.0 * SAMPLES)
	print("[ROUTE] W%d size=%s scale=%.2f shadows=%s frames=%d mean=%.3fms p95=%.3fms gpu=%.3fms draws=%.1f primitives=%.0f eaten=%d remaining=%d" % [
		VillageWorld.current_world_id, view.size, view.scaling_3d_scale, world._sun.shadow_enabled,
		SAMPLES, mean_ms, times[ceili(SAMPLES * 0.95) - 1] / 1000.0, gpu_ms / SAMPLES, draws / SAMPLES,
		primitives / SAMPLES, world.eaten_count, world._count_remaining_targets()])
	# Allow the audio thread to release any looping streams before exit.
	view.queue_free()
	var end := Time.get_ticks_msec() + 250
	while Time.get_ticks_msec() < end:
		await process_frame
	quit(0 if draws > 0 and primitives > 0 else 1)
