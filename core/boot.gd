extends Node
## Entry scene: routes to the dedicated-server bootstrap or the client menu
## (PLAN §3.5.2: server mode comes from the `dedicated_server` feature tag or
## the `--server` user argument, never from `--headless` alone).

const MAIN_MENU := "res://ui/main_menu/main_menu.tscn"
const SWITCHYARD_BOOT := "res://ui/startup/boot_screen.tscn"
const SERVER_MAIN := "res://server/server_main.tscn"
const TEST_CLIENTS := "res://game/test_clients.tscn"


func _ready() -> void:
	if Platform.user_args.has("--pseudoloc"):
		_pseudolocalize()
	if Platform.user_args.has("--replay-check"):
		var check := ReplayCheck.new()
		check.finished.connect(func(_s: String) -> void: get_tree().quit())
		add_child(check)
		return
	if Platform.user_args.has("--native-parity"):
		var parity := NativeParityCheck.new()
		parity.finished.connect(func(_s: String) -> void: get_tree().quit())
		add_child(parity)
		return
	if Platform.user_args.has("--lighting-test"):
		get_tree().change_scene_to_file.call_deferred("res://maps/lighting_test/lighting_test.tscn")
		return
	var client_entry := SWITCHYARD_BOOT if (Platform.is_offline_product() and not _has_legacy_quick_flag()) else MAIN_MENU
	var target := SERVER_MAIN if Platform.is_dedicated_server() else client_entry
	if not Platform.is_dedicated_server() and Platform.user_args.has("--test-clients"):
		target = TEST_CLIENTS
	get_tree().change_scene_to_file.call_deferred(target)


func _has_legacy_quick_flag() -> bool:
	for f: String in ["--play", "--host", "--lobby", "--join", "--open-settings", "--open-profile", "--open-stats", "--legacy-menu"]:
		if Platform.user_args.has(f):
			return true
	return false


## Release check (PLAN §3.16): every translated string accented, 40% longer
## and bracketed, so clipped or untranslated text shows up on screenshots.
func _pseudolocalize() -> void:
	var base := "internationalization/pseudolocalization/"
	ProjectSettings.set_setting(base + "expansion_ratio", 0.4)
	ProjectSettings.set_setting(base + "replace_with_accents", true)
	ProjectSettings.set_setting(base + "double_vowels", false)
	ProjectSettings.set_setting(base + "fake_bidi", false)
	ProjectSettings.set_setting(base + "override", false)
	ProjectSettings.set_setting(base + "skip_placeholders", true)
	ProjectSettings.set_setting(base + "prefix", "[")
	ProjectSettings.set_setting(base + "suffix", "]")
	TranslationServer.pseudolocalization_enabled = true
	TranslationServer.reload_pseudolocalization()
