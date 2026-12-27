extends Node
## Captures rendered screenshots of every Switchyard classic startup, onboarding,
## server/channel/lobby, and Training Camp screen (fresh & returning flows).
## Run:
##   godot --rendering-method gl_compatibility --rendering-driver opengl3 \
##         --resolution 1280x720 -s tools/look_capture/startup_capture.gd

var out_dir := "res://docs/media/switchyard_startup"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	_run.call_deferred()


func _shot(file_name: String, wait_frames: int = 8) -> void:
	for i in wait_frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(file_name)
	var err := img.save_png(ProjectSettings.globalize_path(path))
	print("CAPTURED %s (%dx%d, err=%d)" % [file_name, img.get_width(), img.get_height(), err])


func _run() -> void:
	# Save existing profile in memory so screenshots never corrupt user data.
	var saved_profile: Dictionary = Profile.data.data.duplicate(true)
	var saved_ro := Profile.read_only
	Profile.read_only = true

	# 1. Boot / Local loading frame
	var boot := (load("res://ui/startup/boot_screen.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(boot)
	boot._running = true  # hold screen cleanly to inspect loading UI
	boot._step(65.0, "Loading server and channel definitions…")
	await _shot("01_boot_loading.png", 6)
	boot.queue_free()
	await get_tree().process_frame

	# 2. Fresh profile -> Server Select + Nickname modal overlay (REF-01 hierarchy)
	WorldService.reset_for_tests()
	var fresh := ProfileData.fresh()
	Profile.data = fresh
	var srv_fresh := (load("res://ui/startup/server_select.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(srv_fresh)
	await _shot("02_fresh_nickname_modal.png", 8)

	# 3. Fresh profile -> Character selection modal (REF-02 hierarchy, 3D rig preview!)
	Profile.data.set_nickname("Switch01")
	WorldService.active_server_id = "harbor"
	Profile.data.set_last_location("harbor", "")
	srv_fresh._modals.show_for_stage("character")
	await _shot("04_fresh_character_modal.png", 14)

	# 4. Fresh profile -> Training decision modal
	Profile.data.select_starter_character("sentinel")
	Profile.data.grant_starter_kit_once()
	srv_fresh._modals.show_for_stage("training")
	await _shot("05_fresh_training_modal.png", 8)
	srv_fresh.queue_free()
	await get_tree().process_frame

	# 5. Returning profile -> Server Select (no onboarding modals, shows rank gates + bonuses)
	Profile.data.finish_training(true)
	var srv_ret := (load("res://ui/startup/server_select.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(srv_ret)
	await _shot("03_server_select_returning.png", 8)
	srv_ret.queue_free()
	await get_tree().process_frame

	# 6. Channel Select (REF-03 hierarchy)
	WorldService.active_server_id = "harbor"
	var ch := (load("res://ui/startup/channel_select.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(ch)
	await _shot("06_channel_select.png", 8)
	ch.queue_free()
	await get_tree().process_frame

	# 7. Channel Lobby / Public Room Browser (REF-04 / REF-06 hierarchy)
	WorldService.active_channel_id = "harbor-1"
	var lobby := (load("res://ui/startup/channel_lobby.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(lobby)
	await _shot("07_channel_lobby.png", 8)
	lobby.queue_free()
	await get_tree().process_frame

	# 8. Training Camp (desktop HUD + radar + prompt + weapon view)
	var tr_scene := (load("res://ui/startup/training_camp.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(tr_scene)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _shot("08_training_camp_desktop.png", 12)

	# 9. Training Camp with dedicated Mobile Touch Controls visible
	tr_scene.touch.visible = true
	tr_scene.touch.queue_redraw()
	await _shot("09_training_camp_mobile_touch.png", 10)
	tr_scene.queue_free()

	# Restore user profile
	Profile.data.data = saved_profile
	Profile.read_only = saved_ro
	print("ALL STARTUP SCREENSHOTS DONE")
	get_tree().quit()
