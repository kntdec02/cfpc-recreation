class_name WorldCatalog
extends RefCounted
## Data-driven catalog of provisional Switchyard servers, channels, ranks,
## announcements and supported offline room rules. Zero UI/OS/Input references.

const CONFIG_PATH := "res://data/world_servers.json"

const SUPPORTED_MODES: PackedStringArray = ["elimination"]
const SUPPORTED_MAPS: PackedStringArray = ["depot", "junction"]

const PURPOSE_LABELS := {
	"general": "Public",
	"beginner": "Newcomer",
	"veteran": "Veteran",
	"squad": "Squad",
}

const COMMUNITY_PREF_LABELS := {
	"casual_rooms": "Casual / Mixed",
	"depot_focus": "Depot Preferred",
	"junction_focus": "Junction Preferred",
	"tactical_4v4": "4v4 Preferred",
}

static var _cache: Dictionary = {}


static func load_catalog(force_reload: bool = false) -> Dictionary:
	if not _cache.is_empty() and not force_reload:
		return _cache
	if FileAccess.file_exists(CONFIG_PATH):
		var text := FileAccess.get_file_as_string(CONFIG_PATH)
		var parsed: Variant = JSON.parse_string(text)
		if parsed is Dictionary and (parsed as Dictionary).has("servers"):
			_cache = _normalize_catalog(parsed)
			return _cache
	_cache = _normalize_catalog(_fallback_catalog())
	return _cache


static func _normalize_catalog(raw: Dictionary) -> Dictionary:
	var ranks: Array[Dictionary] = []
	for r: Variant in raw.get("ranks", []):
		if r is Dictionary:
			ranks.append({
				"rank": int(r.get("rank", 1)),
				"title": str(r.get("title", "Recruit")),
				"min_level": int(r.get("min_level", 1)),
				"max_level": null if r.get("max_level") == null else int(r.get("max_level")),
			})
	var servers: Array[Dictionary] = []
	for s: Variant in raw.get("servers", []):
		if not s is Dictionary:
			continue
		var sid := str(s.get("id", ""))
		var channels: Array[Dictionary] = []
		for ch: Variant in s.get("channels", []):
			if not ch is Dictionary:
				continue
			channels.append({
				"id": str(ch.get("id", "")),
				"server_id": sid,
				"label": str(ch.get("label", "Channel")),
				"capacity": maxi(int(ch.get("capacity", 40)), 1),
				"min_rank": null if ch.get("min_rank") == null else int(ch.get("min_rank")),
				"max_rank": null if ch.get("max_rank") == null else int(ch.get("max_rank")),
				"community_preference": null if ch.get("community_preference") == null else str(ch.get("community_preference")),
				"rule_source": str(ch.get("rule_source", raw.get("rule_source", "provisional_switchyard"))),
			})
		servers.append({
			"id": sid,
			"label": str(s.get("label", sid)),
			"description": str(s.get("description", "")),
			"purpose": str(s.get("purpose", "general")),
			"access_kind": str(s.get("access_kind", "open")),
			"min_rank": null if s.get("min_rank") == null else int(s.get("min_rank")),
			"max_rank": null if s.get("max_rank") == null else int(s.get("max_rank")),
			"gp_bonus_pct": int(s.get("gp_bonus_pct", 0)),
			"xp_bonus_pct": int(s.get("xp_bonus_pct", 0)),
			"capacity": maxi(int(s.get("capacity", 100)), 1),
			"channels": channels,
			"rule_source": str(s.get("rule_source", raw.get("rule_source", "provisional_switchyard"))),
		})
	var announcements: Array[Dictionary] = []
	for a: Variant in raw.get("announcements", []):
		if a is Dictionary:
			announcements.append({"title": str(a.get("title", "")), "body": str(a.get("body", ""))})
	return {
		"rule_source": str(raw.get("rule_source", "provisional_switchyard")),
		"ranks": ranks,
		"servers": servers,
		"announcements": announcements,
	}


static func servers() -> Array[Dictionary]:
	return load_catalog().servers


static func announcements() -> Array[Dictionary]:
	return load_catalog().announcements


static func ranks() -> Array[Dictionary]:
	return load_catalog().ranks


static func find_server(server_id: String) -> Dictionary:
	for s: Dictionary in servers():
		if s.id == server_id:
			return s
	return {}


static func find_channel(server_id: String, channel_id: String) -> Dictionary:
	var s := find_server(server_id)
	if s.is_empty():
		return {}
	for ch: Dictionary in s.channels:
		if ch.id == channel_id:
			return ch
	return {}


static func rank_for_level(level: int) -> Dictionary:
	var lv := maxi(level, 1)
	var list := ranks()
	for r: Dictionary in list:
		var hi: Variant = r.max_level
		if lv >= int(r.min_level) and (hi == null or lv <= int(hi)):
			return r
	return list[-1] if not list.is_empty() else {"rank": 1, "title": "Recruit", "min_level": 1, "max_level": null}


static func rank_title(rank_num: int) -> String:
	for r: Dictionary in ranks():
		if int(r.rank) == rank_num:
			return str(r.title)
	return "Rank %d" % rank_num


static func format_rank_range(min_rank: Variant, max_rank: Variant) -> String:
	if min_rank == null and max_rank == null:
		return "All ranks"
	if min_rank != null and max_rank != null:
		if int(min_rank) == int(max_rank):
			return "%s only" % rank_title(int(min_rank))
		return "%s – %s" % [rank_title(int(min_rank)), rank_title(int(max_rank))]
	if min_rank != null:
		return "%s+" % rank_title(int(min_rank))
	return "Up to %s" % rank_title(int(max_rank))


static func format_bonuses(server: Dictionary) -> String:
	var parts := PackedStringArray()
	var gp := int(server.get("gp_bonus_pct", 0))
	var xp := int(server.get("xp_bonus_pct", 0))
	if gp > 0:
		parts.append("+%d%% GP" % gp)
	if xp > 0:
		parts.append("+%d%% XP" % xp)
	return " · ".join(parts) if not parts.is_empty() else "Standard"


static func purpose_label(purpose: String) -> String:
	return str(PURPOSE_LABELS.get(purpose, purpose.capitalize()))


static func community_pref_label(pref: Variant) -> String:
	if pref == null or str(pref).is_empty():
		return ""
	return str(COMMUNITY_PREF_LABELS.get(str(pref), str(pref)))


## Enforced inclusive [min_rank, max_rank] and strict capacity check.
static func check_access(rule_holder: Dictionary, player_rank: int, population: int) -> Dictionary:
	var min_r: Variant = rule_holder.get("min_rank", null)
	var max_r: Variant = rule_holder.get("max_rank", null)
	var cap := int(rule_holder.get("capacity", 0))
	if min_r != null and player_rank < int(min_r):
		return {"allowed": false, "reason": "Requires %s+ (%s)" % [rank_title(int(min_r)), rank_title(player_rank)], "code": "rank_low"}
	if max_r != null and player_rank > int(max_r):
		return {"allowed": false, "reason": "Max %s (%s)" % [rank_title(int(max_r)), rank_title(player_rank)], "code": "rank_high"}
	if cap > 0 and population >= cap:
		return {"allowed": false, "reason": "Full (%d / %d)" % [population, cap], "code": "full"}
	return {"allowed": true, "reason": "", "code": "ok"}


static func is_mode_supported(mode_id: String) -> bool:
	return mode_id in SUPPORTED_MODES


static func is_map_supported(map_id: String) -> bool:
	return map_id in SUPPORTED_MAPS


static func is_room_supported(room: Dictionary) -> bool:
	return is_mode_supported(str(room.get("mode_id", ""))) and is_map_supported(str(room.get("map_id", "")))


static func _fallback_catalog() -> Dictionary:
	return {
		"rule_source": "provisional_switchyard",
		"ranks": [
			{"rank": 1, "title": "Recruit", "min_level": 1, "max_level": 1},
			{"rank": 2, "title": "Private", "min_level": 2, "max_level": 2},
			{"rank": 3, "title": "Corporal", "min_level": 3, "max_level": 3},
			{"rank": 4, "title": "Sergeant", "min_level": 4, "max_level": null},
		],
		"servers": [
			{
				"id": "harbor", "label": "Harbor", "description": "General public rooms.",
				"purpose": "general", "access_kind": "open", "min_rank": 1, "max_rank": null,
				"gp_bonus_pct": 0, "xp_bonus_pct": 0, "capacity": 120,
				"channels": [
					{"id": "harbor-1", "label": "Channel 1", "capacity": 60, "community_preference": "casual_rooms"},
					{"id": "harbor-2", "label": "Channel 2", "capacity": 60, "community_preference": "depot_focus"},
				],
			},
		],
		"announcements": [],
	}
