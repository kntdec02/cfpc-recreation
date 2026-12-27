class_name WorldSim
extends RefCounted
## Deterministic offline simulation of Switchyard servers, channels, rooms, and
## persistent bot participants. Zero networking, UI, or OS calls.
##
## Invariants:
## - Every bot occupies at most one location (one channel lobby OR one room).
## - Room occupancy is derived strictly from participant_ids.size().
## - Channel population = sum(room occupancies) + idle lobby bots in channel.
## - Server population = sum(channel populations) across that server's channels.
## - Community preferences influence bot room/map choices only, never access gates.

const SNAPSHOT_VERSION := 1

const CALLSIGN_PREFIXES := [
	"Ash", "Bolt", "Cipher", "Drift", "Echo", "Flint", "Gale", "Hawk",
	"Iron", "Jolt", "Kestrel", "Lark", "Moss", "Nova", "Onyx", "Pike",
	"Quarry", "Ridge", "Sable", "Torch", "Vektor", "Warden", "Zephyr", "Kite",
]
const CALLSIGN_SUFFIXES := [
	"07", "12", "19", "24", "31", "42", "55", "63", "78", "84", "91", "X",
	"One", "Two", "Six", "Red", "Blue", "Zero", "K", "M", "V", "N",
]
const ROOM_TITLES := [
	"Depot Warmup", "No Rush Mid", "Fast Rounds", "Tactical Practice",
	"Cross Yard 4v4", "Night Shift", "Steady Aim", "Close Quarters",
	"Friendly Scrim", "All Weapons", "Quiet Walk Drill", "Standard Elim",
]
const SKILL_TIERS := ["easy", "normal", "hard", "insane"]

var seed_value: int = 20261227
var catalog: Dictionary = {}
var sim_time: float = 0.0
var next_bot_num: int = 1
var next_room_num: int = 1
var bots: Dictionary = {}   ## bot_id -> Dictionary
var rooms: Dictionary = {}  ## room_id -> Dictionary
var _rng := RandomNumberGenerator.new()


func _init(p_catalog: Dictionary = {}, p_seed: int = 20261227) -> void:
	catalog = WorldCatalog.load_catalog() if p_catalog.is_empty() else p_catalog
	seed_value = p_seed
	_rng.seed = p_seed


## Builds a deterministic initial world matching every server's capacity and
## rank rules. Community preferences bias map/size distribution for bots.
func seed_world() -> void:
	_rng.seed = seed_value
	sim_time = 0.0
	next_bot_num = 1
	next_room_num = 1
	bots.clear()
	rooms.clear()

	for s: Dictionary in catalog.get("servers", []):
		var sid: String = s.id
		var min_r := 1 if s.min_rank == null else int(s.min_rank)
		var max_r := 10 if s.max_rank == null else int(s.max_rank)
		var channels: Array = s.get("channels", [])
		for ch_idx in channels.size():
			var ch: Dictionary = channels[ch_idx]
			var ch_id: String = ch.id
			var cap := int(ch.capacity)
			# Target occupancy 35%–78% so bars look alive while leaving joinable room.
			var target_pop := clampi(int(round(cap * _rng.randf_range(0.35, 0.78))), 6, maxi(cap - 2, 6))
			var pref: String = "" if ch.community_preference == null else str(ch.community_preference)
			var room_count := clampi(int(round(target_pop / 7.0)), 3, 6)
			var created_rooms: Array[Dictionary] = []
			for r_i in room_count:
				var room := _create_room(sid, ch_id, r_i + 1, pref)
				created_rooms.append(room)
			var placed := 0
			# Populate rooms first so counts feel natural, keeping a few bots idle in lobby.
			var idle_reserve := clampi(int(round(target_pop * 0.2)), 2, 8)
			var room_budget := maxi(target_pop - idle_reserve, 0)
			for room in created_rooms:
				if placed >= room_budget:
					break
				var max_slots := int(room.max_slots)
				var fill := _rng.randi_range(2, max_slots) if room.state == "playing" else _rng.randi_range(1, maxi(max_slots - 1, 1))
				fill = mini(fill, room_budget - placed)
				for k in fill:
					var b := _spawn_bot(sid, ch_id, min_r, max_r)
					_assign_bot_to_room(b, room, k % 2)
					placed += 1
				if (room.participant_ids as Array).is_empty():
					var host_b := _spawn_bot(sid, ch_id, min_r, max_r)
					_assign_bot_to_room(host_b, room, 0)
					placed += 1
				else:
					room.host_bot_id = room.participant_ids[0]
				if (room.participant_ids as Array).size() == max_slots and room.state == "waiting":
					# Keep full rooms mostly playing or ready.
					room.state = "playing" if _rng.randf() < 0.7 else "waiting"
				_sync_room_flags(room)
			while placed < target_pop:
				_spawn_bot(sid, ch_id, min_r, max_r)
				placed += 1


func _create_room(server_id: String, channel_id: String, room_no: int, pref: String) -> Dictionary:
	var rid := "room_%04d" % next_room_num
	next_room_num += 1
	var map_id := _pick_map_for_pref(pref)
	var max_slots: int = 8 if (pref == "tactical_4v4" or _rng.randf() < 0.55) else int([4, 6][_rng.randi() % 2])
	var state := "playing" if _rng.randf() < 0.45 else "waiting"
	var title: String = ROOM_TITLES[_rng.randi() % ROOM_TITLES.size()]
	var room := {
		"id": rid,
		"number": room_no,
		"server_id": server_id,
		"channel_id": channel_id,
		"title": title,
		"mode_id": "elimination",
		"map_id": map_id,
		"max_slots": max_slots,
		"participant_ids": [],
		"state": state,
		"can_join": false,
		"host_bot_id": "",
		"target_rounds": 7,
		"sim_time": _rng.randf_range(0.0, 120.0),
		"match_summary": _default_summary(state),
	}
	_sync_room_flags(room)
	rooms[rid] = room
	return room


func _pick_map_for_pref(pref: String) -> String:
	var roll := _rng.randf()
	match pref:
		"depot_focus":
			return "depot" if roll < 0.78 else "junction"
		"junction_focus":
			return "junction" if roll < 0.78 else "depot"
		_:
			return "depot" if roll < 0.5 else "junction"


func _default_summary(state: String) -> String:
	if state == "playing":
		return "Round %d · %d-%d" % [_rng.randi_range(2, 10), _rng.randi_range(1, 6), _rng.randi_range(0, 5)]
	return "Waiting for players"


func _spawn_bot(server_id: String, channel_id: String, min_rank: int, max_rank: int) -> Dictionary:
	var bid := "bot_%05d" % next_bot_num
	var callsign := "%s%s" % [CALLSIGN_PREFIXES[_rng.randi() % CALLSIGN_PREFIXES.size()], CALLSIGN_SUFFIXES[_rng.randi() % CALLSIGN_SUFFIXES.size()]]
	# Ensure readable uniqueness per world without losing determinism.
	if _callsign_taken(callsign):
		callsign = "%s_%d" % [CALLSIGN_PREFIXES[next_bot_num % CALLSIGN_PREFIXES.size()], next_bot_num]
	next_bot_num += 1
	var rank := _rng.randi_range(maxi(min_rank, 1), maxi(max_rank, min_rank))
	var bot := {
		"id": bid,
		"callsign": callsign,
		"skill_tier": SKILL_TIERS[clampi(rank / 3, 0, SKILL_TIERS.size() - 1)],
		"rank": rank,
		"team": _rng.randi() % 2,
		"location_kind": "lobby",
		"server_id": server_id,
		"channel_id": channel_id,
		"room_id": "",
	}
	bots[bid] = bot
	return bot


func _callsign_taken(callsign: String) -> bool:
	for b: Dictionary in bots.values():
		if b.callsign == callsign:
			return true
	return false


func _assign_bot_to_room(bot: Dictionary, room: Dictionary, team: int) -> void:
	# Always remove from any prior room first to guarantee single occupancy.
	_remove_bot_from_current_room(bot)
	var pids: Array = room.participant_ids
	if pids.size() >= int(room.max_slots):
		return
	bot.location_kind = "room"
	bot.server_id = room.server_id
	bot.channel_id = room.channel_id
	bot.room_id = room.id
	bot.team = team
	pids.append(bot.id)
	if str(room.host_bot_id).is_empty():
		room.host_bot_id = bot.id
	_sync_room_flags(room)


func _remove_bot_from_current_room(bot: Dictionary) -> void:
	var old_rid := str(bot.get("room_id", ""))
	if old_rid.is_empty():
		bot.location_kind = "lobby"
		return
	if rooms.has(old_rid):
		var old_room: Dictionary = rooms[old_rid]
		var pids: Array = old_room.participant_ids
		pids.erase(bot.id)
		if old_room.host_bot_id == bot.id:
			old_room.host_bot_id = pids[0] if not pids.is_empty() else ""
		_sync_room_flags(old_room)
	bot.room_id = ""
	bot.location_kind = "lobby"


func _sync_room_flags(room: Dictionary) -> void:
	var pids: Array = room.participant_ids
	var supported := WorldCatalog.is_room_supported(room)
	room["supported"] = supported
	room["can_join"] = supported and str(room.state) == "waiting" and pids.size() < int(room.max_slots)


## Advances simulated world state smoothly on Refresh while keeping IDs and
## participant continuity intact.
func advance(delta_seconds: float = 8.0) -> void:
	sim_time += maxf(delta_seconds, 0.0)
	for s: Dictionary in catalog.get("servers", []):
		for ch: Dictionary in s.get("channels", []):
			var ch_id: String = ch.id
			var ch_rooms := rooms_in_channel(ch_id)
			for room: Dictionary in ch_rooms:
				room.sim_time = float(room.sim_time) + delta_seconds
				var pids: Array = room.participant_ids
				var max_slots := int(room.max_slots)
				# Occasionally let an idle lobby bot join a waiting room.
				if room.state == "waiting" and pids.size() < max_slots and _rng.randf() < 0.35:
					var idle := _idle_bots_in_channel(ch_id)
					if not idle.is_empty():
						var pick: Dictionary = idle[_rng.randi() % idle.size()]
						_assign_bot_to_room(pick, room, pids.size() % 2)
				# Occasionally let one bot return to lobby (keep >= 1 host bot).
				elif pids.size() > 2 and _rng.randf() < 0.2:
					var leaving_id := str(pids[pids.size() - 1])
					if bots.has(leaving_id):
						_remove_bot_from_current_room(bots[leaving_id])
				# Transition waiting <-> playing cleanly.
				if room.state == "waiting" and pids.size() >= 2 and float(room.sim_time) > 45.0 and _rng.randf() < 0.35:
					room.state = "playing"
					room.sim_time = 0.0
					room.match_summary = _default_summary("playing")
				elif room.state == "playing" and float(room.sim_time) > 150.0:
					room.state = "waiting"
					room.sim_time = 0.0
					room.match_summary = "Waiting for players"
				elif room.state == "playing" and _rng.randf() < 0.25:
					room.match_summary = _default_summary("playing")
				_sync_room_flags(room)


# --- Queries (all counts derived strictly from actual records) ---

func _idle_bots_in_channel(channel_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Dictionary in bots.values():
		if b.channel_id == channel_id and b.location_kind == "lobby":
			out.append(b)
	return out


func rooms_in_channel(channel_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Dictionary in rooms.values():
		if r.channel_id == channel_id:
			out.append(r)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.number) < int(b.number))
	return out


func room_population(room_id: String) -> int:
	if not rooms.has(room_id):
		return 0
	return (rooms[room_id].participant_ids as Array).size()


func channel_idle_population(channel_id: String) -> int:
	var n := 0
	for b: Dictionary in bots.values():
		if b.channel_id == channel_id and b.location_kind == "lobby":
			n += 1
	return n


func channel_population(channel_id: String) -> int:
	var total := channel_idle_population(channel_id)
	for r: Dictionary in rooms.values():
		if r.channel_id == channel_id:
			total += (r.participant_ids as Array).size()
	return total


func server_population(server_id: String) -> int:
	var total := 0
	for s: Dictionary in catalog.get("servers", []):
		if s.id == server_id:
			for ch: Dictionary in s.get("channels", []):
				total += channel_population(str(ch.id))
			return total
	return total


func bot_callsign(bot_id: String) -> String:
	return str(bots[bot_id].callsign) if bots.has(bot_id) else "Unknown"


## Returns empty array if every world invariant holds, else human-readable errors.
func validate_invariants() -> PackedStringArray:
	var errors := PackedStringArray()
	var seen_in_rooms := {}
	for rid: String in rooms:
		var room: Dictionary = rooms[rid]
		var pids: Array = room.participant_ids
		if pids.size() > int(room.max_slots):
			errors.append("Room %s exceeds max_slots (%d/%d)" % [rid, pids.size(), int(room.max_slots)])
		for pid_v: Variant in pids:
			var pid := str(pid_v)
			if seen_in_rooms.has(pid):
				errors.append("Bot %s occupies two rooms: %s and %s" % [pid, seen_in_rooms[pid], rid])
			seen_in_rooms[pid] = rid
			if not bots.has(pid):
				errors.append("Room %s references missing bot %s" % [rid, pid])
			else:
				var b: Dictionary = bots[pid]
				if b.location_kind != "room" or b.room_id != rid:
					errors.append("Bot %s location mismatch for room %s" % [pid, rid])
	for bid: String in bots:
		var b: Dictionary = bots[bid]
		if b.location_kind == "room":
			if not seen_in_rooms.has(bid):
				errors.append("Bot %s claims room %s but is absent from participant_ids" % [bid, b.room_id])
		elif not str(b.room_id).is_empty():
			errors.append("Lobby bot %s has stale room_id %s" % [bid, b.room_id])
	return errors


# --- Serialization ---

func to_snapshot() -> Dictionary:
	return {
		"version": SNAPSHOT_VERSION,
		"seed": seed_value,
		"sim_time": sim_time,
		"next_bot_num": next_bot_num,
		"next_room_num": next_room_num,
		"bots": bots.duplicate(true),
		"rooms": rooms.duplicate(true),
	}


func to_text() -> String:
	return JSON.stringify(to_snapshot(), "", true)


static func from_text(text: String, p_catalog: Dictionary = {}) -> WorldSim:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return null
	var d: Dictionary = json.data
	if int(d.get("version", -1)) != SNAPSHOT_VERSION:
		return null
	if not (d.get("bots") is Dictionary) or not (d.get("rooms") is Dictionary):
		return null
	var sim := WorldSim.new(p_catalog, int(d.get("seed", 20261227)))
	sim.sim_time = float(d.get("sim_time", 0.0))
	sim.next_bot_num = int(d.get("next_bot_num", 1))
	sim.next_room_num = int(d.get("next_room_num", 1))
	sim.bots = (d.bots as Dictionary).duplicate(true)
	sim.rooms = (d.rooms as Dictionary).duplicate(true)
	for r: Dictionary in sim.rooms.values():
		r["number"] = int(r.get("number", 1))
		r["max_slots"] = int(r.get("max_slots", 8))
		r["target_rounds"] = int(r.get("target_rounds", 7))
		sim._sync_room_flags(r)
	for b: Dictionary in sim.bots.values():
		b["rank"] = int(b.get("rank", 1))
		b["team"] = int(b.get("team", 0))
	if not sim.validate_invariants().is_empty():
		return null
	return sim
