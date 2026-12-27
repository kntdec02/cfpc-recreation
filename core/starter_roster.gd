class_name StarterRoster
extends RefCounted
## Data-driven registry of original starter characters for first-time onboarding.
## Adding a new starter character later only requires appending an entry here
## (and exporting its CharacterRig assets) — the onboarding UI adapts automatically.

const ENTRIES: Array[Dictionary] = [
	{
		"id": "sentinel",
		"name_key": "CHAR_SENTINEL",
		"label": "Sentinel",
		"role": "Assault / Point",
		"blurb": "Balanced combat frame with clean amber-slate visor markings and high contrast silhouette.",
		"default_color": 1,
		"starter_price_gp": 0,
		"starter_items": ["pulse_rifle", "mag_pistol", "frag_grenade", "melee"],
	},
	{
		"id": "vanguard",
		"name_key": "CHAR_VANGUARD",
		"label": "Vanguard",
		"role": "Heavy / Anchor",
		"blurb": "Plated tactical trooper built for clear sightline readability in indoor and yard lanes.",
		"default_color": 2,
		"starter_price_gp": 0,
		"starter_items": ["pulse_rifle", "mag_pistol", "frag_grenade", "melee"],
	},
]


## Returns every configured starter entry whose rig assets actually exist in
## this build (offline APK excludes operative/spacer, leaving sentinel/vanguard).
static func available() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in ENTRIES:
		var cid: String = entry.id
		if CharacterRig.available_style(cid) == cid:
			out.append(entry)
	if out.is_empty() and not ENTRIES.is_empty():
		out.append(ENTRIES[0])
	return out


static func find(id: String) -> Dictionary:
	for entry: Dictionary in ENTRIES:
		if entry.id == id:
			return entry
	return {}


static func is_valid_starter(id: String) -> bool:
	for entry: Dictionary in available():
		if entry.id == id:
			return true
	return false


static func default_id() -> String:
	var list := available()
	return str(list[0].id) if not list.is_empty() else "sentinel"
