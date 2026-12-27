class_name JunctionLayout
extends RefCounted
## Original map "Cross Junction" — inspired by classic CrossFire PC Crossroads
## Elimination spatial design (48 × 38 m concrete industrial yard with cross-
## shaped sniper alleys, raised central steel overpass, twin side bunkers, and
## clean flanking corridors). Pure deterministic layout shared by gameplay and
## presentation.

enum Kind { ASPHALT, CONCRETE, WALL, CRATE, METAL_CRATE, BRIDGE, RAMP, STEEL, BOUND }

const HALF_X := 24.0
const HALF_Z := 19.0
const BRIDGE_H := 2.5
const SLOPE_DEG := 26.56505  ## atan(0.5): 5 m run for 2.5 m rise
const RAMP_T := 0.4
const RAMP_LEN := 5.59017
const RAMP_SHIFT_X := 0.08944
const RAMP_SHIFT_Y := 0.17889


static func boxes() -> Array:
	var out := [
		# Asphalt yard base + outer bounds
		[Kind.ASPHALT, Vector3(0, -0.5, 0), Vector3(54, 1, 44), Vector3.ZERO],
		[Kind.BOUND, Vector3(-HALF_X - 0.5, 8, 0), Vector3(1, 16, 44), Vector3.ZERO],
		[Kind.BOUND, Vector3(HALF_X + 0.5, 8, 0), Vector3(1, 16, 44), Vector3.ZERO],
		[Kind.BOUND, Vector3(0, 8, -HALF_Z - 0.5), Vector3(54, 16, 1), Vector3.ZERO],
		[Kind.BOUND, Vector3(0, 8, HALF_Z + 0.5), Vector3(54, 16, 1), Vector3.ZERO],
		# Perimeter weathered concrete walls
		[Kind.WALL, Vector3(-HALF_X + 0.3, 2.75, 0), Vector3(0.6, 5.5, 38), Vector3.ZERO],
		[Kind.WALL, Vector3(HALF_X - 0.3, 2.75, 0), Vector3(0.6, 5.5, 38), Vector3.ZERO],
		[Kind.WALL, Vector3(0, 2.75, -HALF_Z + 0.3), Vector3(48, 5.5, 0.6), Vector3.ZERO],
		[Kind.WALL, Vector3(0, 2.75, HALF_Z - 0.3), Vector3(48, 5.5, 0.6), Vector3.ZERO],
		# Cross-shaped concrete lanes marking classic mid sightlines
		[Kind.CONCRETE, Vector3(0, 0.015, 0), Vector3(46, 0.03, 7.0), Vector3.ZERO],
		[Kind.CONCRETE, Vector3(0, 0.015, 0), Vector3(7.0, 0.03, 36), Vector3.ZERO],
		# Raised central industrial overpass (2.5 m) running east-west with ramps at both ends
		[Kind.BRIDGE, Vector3(0, BRIDGE_H - 0.2, 0), Vector3(10.0, 0.4, 4.4), Vector3.ZERO],
		[Kind.STEEL, Vector3(0, BRIDGE_H + 0.45, -2.1), Vector3(8.0, 0.9, 0.15), Vector3.ZERO],
		[Kind.STEEL, Vector3(0, BRIDGE_H + 0.45, 2.1), Vector3(8.0, 0.9, 0.15), Vector3.ZERO],
		# West ramp rising +X from x=-10.0 to x=-5.0
		[Kind.RAMP, Vector3(-7.5 + RAMP_SHIFT_X, 1.25 - RAMP_SHIFT_Y, 0), Vector3(RAMP_LEN, RAMP_T, 4.0), Vector3(0, 0, SLOPE_DEG)],
		# East ramp rising -X from x=+10.0 to x=+5.0
		[Kind.RAMP, Vector3(7.5 - RAMP_SHIFT_X, 1.25 - RAMP_SHIFT_Y, 0), Vector3(RAMP_LEN, RAMP_T, 4.0), Vector3(0, 0, -SLOPE_DEG)],
	]
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			# Four concrete corner monoliths forming Crossroads-style sniper alleys
			out.append([Kind.WALL, Vector3(10.5 * sx, 2.2, 10.5 * sz), Vector3(5.6, 4.4, 5.6), Vector3.ZERO])
			# Peek crates tucked cleanly along alley entrances
			out.append([Kind.CRATE, Vector3(6.2 * sx, 0.65, 5.8 * sz), Vector3(1.5, 1.3, 1.5), Vector3.ZERO])
			out.append([Kind.METAL_CRATE, Vector3(15.2 * sx, 0.85, 6.2 * sz), Vector3(2.2, 1.7, 1.6), Vector3.ZERO])
			out.append([Kind.CRATE, Vector3(16.0 * sx, 0.55, 14.0 * sz), Vector3(1.6, 1.1, 1.6), Vector3.ZERO])
		# Spawn bunker cover walls (west Team 0, east Team 1)
		out.append([Kind.WALL, Vector3(18.0 * sx, 1.5, 0), Vector3(0.6, 3.0, 7.0), Vector3.ZERO])
		out.append([Kind.STEEL, Vector3(20.5 * sx, 4.2, 0), Vector3(6.5, 0.35, 12.0), Vector3.ZERO])
	return out


static func spawn_points() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for sx in [-1.0, 1.0]:
		var yaw := -PI * 0.5 if sx < 0.0 else PI * 0.5
		for z in [-7.0, -3.5, 3.5, 7.0]:
			out.append(Transform3D(Basis(Vector3.UP, yaw), Vector3(20.5 * sx, 0.05, z)))
		out.append(Transform3D(Basis(Vector3.UP, yaw), Vector3(20.5 * sx, 0.05, 0.0)))
	return out


static func pickup_spots() -> Array:
	return [
		{"weapon": &"rail_sniper", "position": Vector3(0, BRIDGE_H, 0), "respawn_ticks": 5400},
		{"weapon": &"burst_rifle", "position": Vector3(0, 0, -13.5), "respawn_ticks": 3600},
		{"weapon": &"grenade", "position": Vector3(0, 0, 13.5), "respawn_ticks": 1200},
	]


static func flag_bases() -> Array:
	return [Vector3(-20.0, 0, 0), Vector3(20.0, 0, 0)]


static func jump_pads() -> Array:
	return []
