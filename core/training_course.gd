class_name TrainingCourse
extends RefCounted
## Pure-logic state machine for the Switchyard Training Camp (4 verified classic
## stages mapped onto Switchyard's movement allowlist and weapon systems).
## Zero rendering/UI/OS calls — fully testable headless.

enum Stage { LOOK_MOVE, OBSTACLES, WEAPONS, GRENADE, COMPLETE }

const STAGE_TITLES := [
	"Look & Movement",
	"Navigation Course",
	"Weapon Range",
	"Grenade Zone",
	"Complete",
]

var stage: int = Stage.LOOK_MOVE
var yaw_accum: float = 0.0
var _last_yaw: float = 0.0
var _yaw_init: bool = false
var quiet_walk_seen: bool = false
var crate_jumped: bool = false
var crouch_passed: bool = false
var window_exited: bool = false
var melee_hits: int = 0
var rifle_hits: int = 0
var grenade_hits: int = 0
var elapsed_seconds: float = 0.0
var reward_xp_awarded: int = 0


func reset() -> void:
	stage = Stage.LOOK_MOVE
	yaw_accum = 0.0
	_last_yaw = 0.0
	_yaw_init = false
	quiet_walk_seen = false
	crate_jumped = false
	crouch_passed = false
	window_exited = false
	melee_hits = 0
	rifle_hits = 0
	grenade_hits = 0
	elapsed_seconds = 0.0
	reward_xp_awarded = 0


func is_complete() -> bool:
	return stage == Stage.COMPLETE


func stage_title() -> String:
	return STAGE_TITLES[clampi(stage, 0, STAGE_TITLES.size() - 1)]


func prompt_text() -> String:
	match stage:
		Stage.LOOK_MOVE:
			if yaw_accum < 1.2:
				return "Look around with Mouse / Drag right side"
			return "Walk forward into the Navigation Gate (WASD / Joystick)"
		Stage.OBSTACLES:
			if not crate_jumped:
				return "Jump onto the marked crate (Space / Jump)"
			if not crouch_passed:
				return "Crouch under the low barrier (Ctrl / Crouch)"
			return "Climb the steps and exit through the window"
		Stage.WEAPONS:
			if melee_hits < 1:
				return "Strike the close dummy with Melee (V / F or Knife button)"
			return "Shoot the range targets (%d / 2) — R to reload" % mini(rifle_hits, 2)
		Stage.GRENADE:
			return "Throw a Grenade into the Target House (G / Grenade button)"
		_:
			return "Training Complete! +%d XP" % reward_xp_awarded


func hint_text() -> String:
	match stage:
		Stage.LOOK_MOVE:
			return "Hold Shift (or Walk button) for quiet movement. Pushing joystick forward runs normally."
		Stage.OBSTACLES:
			return "Note: Classic ladder physics remain pending footage verification; stepped crate jump used."
		Stage.WEAPONS:
			return "Use Q (or Switch button) to swap weapons. Same movement & spread rules as matches."
		Stage.GRENADE:
			return "Aim slightly above the wall opening. Practice grenades replenish automatically here."
		_:
			return "Press Enter / Continue to proceed to the Channel Lobby."


func goal_counter() -> String:
	return "%d / 4" % mini(stage, 4)


func update_player(pos: Vector3, yaw: float, stance: int, quiet_walking: bool, dt: float) -> void:
	if is_complete():
		return
	elapsed_seconds += maxf(dt, 0.0)
	if not _yaw_init:
		_yaw_init = true
		_last_yaw = yaw
	else:
		yaw_accum += absf(wrapf(yaw - _last_yaw, -PI, PI))
		_last_yaw = yaw
	if quiet_walking:
		quiet_walk_seen = true

	match stage:
		Stage.LOOK_MOVE:
			# Gate sits around z <= -5.5 after walking forward from spawn (0, 0, 2).
			if yaw_accum >= 1.0 and pos.z <= -5.5:
				stage = Stage.OBSTACLES
		Stage.OBSTACLES:
			# Crate top >= 0.75 m in the navigation lane (z between -13 and -6).
			if pos.y >= 0.72 and pos.z <= -6.0 and pos.z >= -14.5:
				crate_jumped = true
			# Low beam zone (z between -16.5 and -13.5).
			if crate_jumped and stance == PlayerSimState.Stance.CROUCH and pos.z <= -13.5 and pos.z >= -19.5:
				crouch_passed = true
			# Elevated window exit leads into the weapon range (z <= -21.0).
			if crate_jumped and crouch_passed and pos.z <= -21.0:
				window_exited = true
				stage = Stage.WEAPONS
		_:
			pass


func record_melee_hit() -> void:
	if stage != Stage.WEAPONS:
		return
	melee_hits += 1


func record_rifle_hit() -> void:
	if stage != Stage.WEAPONS:
		return
	rifle_hits += 1
	if melee_hits >= 1 and rifle_hits >= 2:
		stage = Stage.GRENADE


func record_grenade_hit() -> void:
	if stage != Stage.GRENADE:
		return
	grenade_hits += 1
	stage = Stage.COMPLETE


func waypoint_for(stage_override: int = -1) -> Vector3:
	var st := stage if stage_override < 0 else stage_override
	match st:
		Stage.LOOK_MOVE:
			return Vector3(0.0, 1.0, -6.5)
		Stage.OBSTACLES:
			if not crate_jumped:
				return Vector3(0.0, 1.2, -9.5)
			if not crouch_passed:
				return Vector3(0.0, 1.0, -15.5)
			return Vector3(0.0, 1.6, -22.0)
		Stage.WEAPONS:
			return Vector3(-3.0, 1.2, -26.0) if melee_hits < 1 else Vector3(3.0, 1.2, -33.0)
		Stage.GRENADE:
			return Vector3(0.0, 1.2, -45.0)
		_:
			return Vector3.ZERO
