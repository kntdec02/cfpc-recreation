class_name DepotLayout
extends RefCounted
## Original map "Frozen Depot" — inspired by classic CrossFire PC Alaska
## Elimination spatial design (compact 42 × 34 m snowy courtyard flanked by
## concrete warehouse bays, crate stacks for crouch-jump peeks, flanking alley,
## and elevated loading docks). Pure deterministic layout shared by gameplay
## collision and visual presentation.

enum Kind { SNOW, CONCRETE, WALL, CRATE, METAL_CRATE, DOCK, RAMP, STEEL, BOUND }

const HALF_X := 21.0
const HALF_Z := 17.0
const DOCK_H := 2.5
const SLOPE_DEG := 26.56505  ## atan(0.5): 5 m run for 2.5 m rise
const RAMP_T := 0.4
const RAMP_LEN := 5.59017  ## sqrt(5^2 + 2.5^2)
const RAMP_SHIFT_X := 0.08944  ## sin(SLOPE) * RAMP_T * 0.5
const RAMP_SHIFT_Y := 0.17889  ## cos(SLOPE) * RAMP_T * 0.5


## Each box: [kind, center, size, rot_deg].
static func boxes() -> Array:
	var out := [
		# Ground snow courtyard + outer walls
		[Kind.SNOW, Vector3(0, -0.5, 0), Vector3(48, 1, 40), Vector3.ZERO],
		[Kind.BOUND, Vector3(-HALF_X - 0.5, 8, 0), Vector3(1, 16, 40), Vector3.ZERO],
		[Kind.BOUND, Vector3(HALF_X + 0.5, 8, 0), Vector3(1, 16, 40), Vector3.ZERO],
		[Kind.BOUND, Vector3(0, 8, -HALF_Z - 0.5), Vector3(48, 16, 1), Vector3.ZERO],
		[Kind.BOUND, Vector3(0, 8, HALF_Z + 0.5), Vector3(48, 16, 1), Vector3.ZERO],
		# Perimeter concrete warehouse walls
		[Kind.WALL, Vector3(-HALF_X + 0.3, 2.75, 0), Vector3(0.6, 5.5, 34), Vector3.ZERO],
		[Kind.WALL, Vector3(HALF_X - 0.3, 2.75, 0), Vector3(0.6, 5.5, 34), Vector3.ZERO],
		[Kind.WALL, Vector3(0, 2.75, -HALF_Z + 0.3), Vector3(42, 5.5, 0.6), Vector3.ZERO],
		[Kind.WALL, Vector3(0, 2.75, HALF_Z - 0.3), Vector3(42, 5.5, 0.6), Vector3.ZERO],
		# Center courtyard concrete pad
		[Kind.CONCRETE, Vector3(0, 0.015, 0), Vector3(18, 0.03, 14), Vector3.ZERO],
		# Central Alaska-style crate cluster (crouch-jump friendly 1.0 - 1.5 m tiers)
		[Kind.CRATE, Vector3(0, 0.75, 0), Vector3(2.2, 1.5, 2.2), Vector3.ZERO],
		[Kind.CRATE, Vector3(0, 1.95, 0), Vector3(1.1, 0.9, 1.1), Vector3.ZERO],
		[Kind.CRATE, Vector3(-4.2, 0.55, 2.8), Vector3(1.6, 1.1, 1.6), Vector3.ZERO],
		[Kind.CRATE, Vector3(4.2, 0.55, -2.8), Vector3(1.6, 1.1, 1.6), Vector3.ZERO],
		[Kind.METAL_CRATE, Vector3(-7.0, 1.0, -3.5), Vector3(2.2, 2.0, 1.4), Vector3.ZERO],
		[Kind.METAL_CRATE, Vector3(7.0, 1.0, 3.5), Vector3(2.2, 2.0, 1.4), Vector3.ZERO],
		# Opposing warehouse spawn bays (west = Team 0, east = Team 1)
		[Kind.CONCRETE, Vector3(-16.5, 0.015, 0), Vector3(8, 0.03, 22), Vector3.ZERO],
		[Kind.CONCRETE, Vector3(16.5, 0.015, 0), Vector3(8, 0.03, 22), Vector3.ZERO],
	]
	for sx in [-1.0, 1.0]:
		# Warehouse front facade walls with wide central doorway + side peek gap
		out.append([Kind.WALL, Vector3(12.2 * sx, 2.4, -7.2), Vector3(0.6, 4.8, 7.6), Vector3.ZERO])
		out.append([Kind.WALL, Vector3(12.2 * sx, 2.4, 7.2), Vector3(0.6, 4.8, 7.6), Vector3.ZERO])
		out.append([Kind.STEEL, Vector3(12.2 * sx, 4.4, 0), Vector3(0.7, 0.8, 6.8), Vector3.ZERO])
		# Covered warehouse bay roof + structural steel corner columns
		out.append([Kind.STEEL, Vector3(16.5 * sx, 4.95, 0), Vector3(8.2, 0.35, 22), Vector3.ZERO])
		out.append([Kind.STEEL, Vector3(12.6 * sx, 2.45, -10.8), Vector3(0.45, 4.9, 0.45), Vector3.ZERO])
		out.append([Kind.STEEL, Vector3(12.6 * sx, 2.45, 10.8), Vector3(0.45, 4.9, 0.45), Vector3.ZERO])
		# Corner supply crates inside bays & side alleys
		out.append([Kind.CRATE, Vector3(15.2 * sx, 0.6, -6.5), Vector3(1.6, 1.2, 1.6), Vector3.ZERO])
		out.append([Kind.CRATE, Vector3(15.2 * sx, 0.6, 6.5), Vector3(1.6, 1.2, 1.6), Vector3.ZERO])
		out.append([Kind.METAL_CRATE, Vector3(8.0 * sx, 0.9, 11.5), Vector3(3.0, 1.8, 1.5), Vector3.ZERO])
		# Low tactical concrete jersey barriers flanking center lane
		out.append([Kind.WALL, Vector3(5.8 * sx, 0.55, 0), Vector3(0.45, 1.1, 3.6), Vector3.ZERO])
	# North elevated loading dock (2.5 m) with clean twin ramps along X
	out.append([Kind.DOCK, Vector3(0, DOCK_H - 0.2, -13.2), Vector3(12.0, 0.4, 4.4), Vector3.ZERO])
	out.append([Kind.STEEL, Vector3(0, DOCK_H + 0.45, -11.1), Vector3(8.0, 0.9, 0.15), Vector3.ZERO])
	# West ramp rising +X from x=-11.0 to x=-6.0
	out.append([Kind.RAMP, Vector3(-8.5 + RAMP_SHIFT_X, 1.25 - RAMP_SHIFT_Y, -13.2), Vector3(RAMP_LEN, RAMP_T, 4.0), Vector3(0, 0, SLOPE_DEG)])
	# East ramp rising -X from x=+11.0 to x=+6.0
	out.append([Kind.RAMP, Vector3(8.5 - RAMP_SHIFT_X, 1.25 - RAMP_SHIFT_Y, -13.2), Vector3(RAMP_LEN, RAMP_T, 4.0), Vector3(0, 0, -SLOPE_DEG)])
	# South flanked concrete corridor wall (classic mid-cross peek lane)
	out.append([Kind.WALL, Vector3(0, 1.3, 12.2), Vector3(9.0, 2.6, 0.6), Vector3.ZERO])
	out.append([Kind.CRATE, Vector3(-3.0, 0.55, 14.5), Vector3(1.5, 1.1, 1.5), Vector3.ZERO])
	out.append([Kind.CRATE, Vector3(3.0, 0.55, 14.5), Vector3(1.5, 1.1, 1.5), Vector3.ZERO])
	return out


static func spawn_points() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for sx in [-1.0, 1.0]:
		var yaw := -PI * 0.5 if sx < 0.0 else PI * 0.5
		for z in [-7.5, -2.5, 2.5, 7.5]:
			out.append(Transform3D(Basis(Vector3.UP, yaw), Vector3(17.5 * sx, 0.05, z)))
		out.append(Transform3D(Basis(Vector3.UP, yaw), Vector3(15.0 * sx, 0.05, 0.0)))
	return out


static func pickup_spots() -> Array:
	return [
		{"weapon": &"rail_sniper", "position": Vector3(0, DOCK_H, -13.2), "respawn_ticks": 5400},
		{"weapon": &"scatter_gun", "position": Vector3(0, 0, 14.5), "respawn_ticks": 3600},
		{"weapon": &"grenade", "position": Vector3(-5.0, 0, 0), "respawn_ticks": 1200},
		{"weapon": &"grenade", "position": Vector3(5.0, 0, 0), "respawn_ticks": 1200},
	]


static func flag_bases() -> Array:
	return [Vector3(-17.0, 0, 0), Vector3(17.0, 0, 0)]


static func jump_pads() -> Array:
	return []
