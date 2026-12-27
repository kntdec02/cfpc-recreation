class_name WorldService
extends RefCounted
## Lazy singleton wrapper managing the local offline WorldSim and its separate
## versioned snapshot (`user://world_snapshot.json`). Zero autoload churn.

const SNAPSHOT_PATH := "user://world_snapshot.json"

static var _sim: WorldSim = null
## Session-only navigation context (cleared on fresh launch so Server Select
## is always shown first, even if Profile stores last_server_id).
static var active_server_id: String = ""
static var active_channel_id: String = ""
static var training_return_scene: String = "res://ui/startup/channel_select.tscn"


static func current() -> WorldSim:
	if _sim == null:
		load_or_seed()
	return _sim


static func load_or_seed(force_seed: bool = false) -> WorldSim:
	var cat := WorldCatalog.load_catalog()
	if not force_seed:
		var text := AtomicFile.read_text(SNAPSHOT_PATH, func(t: String) -> bool:
			return WorldSim.from_text(t, cat) != null)
		if not text.is_empty():
			var loaded := WorldSim.from_text(text, cat)
			if loaded != null:
				_sim = loaded
				Log.i("world", "loaded snapshot (%d bots, %d rooms)" % [_sim.bots.size(), _sim.rooms.size()])
				return _sim
		if FileAccess.file_exists(SNAPSHOT_PATH):
			Log.w("world", "corrupt world snapshot ignored; re-seeding deterministically")
	_sim = WorldSim.new(cat)
	_sim.seed_world()
	save()
	Log.i("world", "seeded fresh offline world (%d bots, %d rooms)" % [_sim.bots.size(), _sim.rooms.size()])
	return _sim


static func refresh(delta_seconds: float = 8.0) -> void:
	current().advance(delta_seconds)
	save()


static func save() -> Error:
	if _sim == null or not Platform.storage_available:
		return ERR_UNAVAILABLE
	return AtomicFile.write_text(SNAPSHOT_PATH, _sim.to_text())


static func reset_for_tests() -> void:
	_sim = null
