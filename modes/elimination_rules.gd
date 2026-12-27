class_name EliminationRules
extends RefCounted
## Pure deterministic round state machine for classic CrossFire PC Elimination
## mode (CF-MODE-001): no mid-round respawns, brief freeze time before each
## round, team-wipe win detection, timer expiry tiebreak (living count then
## total HP), and first-to-N rounds wins the match.

enum Phase { FREEZE, ACTIVE, ROUND_END, MATCH_END }

var phase: Phase = Phase.FREEZE
var round_number: int = 1
var phase_ends_tick: int = 0
var last_winner: int = -1  ## 0 or 1 team index, -1 for draw
var team_rounds := PackedInt32Array([0, 0])

var rounds_to_win: int = 7
var freeze_ticks: int = 180
var round_ticks: int = 9000
var round_end_ticks: int = 210


func reset(start_tick: int, cfg: ModeConfig = null) -> void:
	if cfg != null:
		rounds_to_win = cfg.elimination_rounds_to_win
		freeze_ticks = cfg.elimination_freeze_ticks
		round_ticks = cfg.elimination_round_ticks
		round_end_ticks = cfg.elimination_round_end_ticks
	round_number = 1
	last_winner = -1
	team_rounds = PackedInt32Array([0, 0])
	phase = Phase.FREEZE
	phase_ends_tick = start_tick + freeze_ticks


func is_frozen() -> bool:
	return phase == Phase.FREEZE


func allows_damage() -> bool:
	return phase == Phase.ACTIVE


## Steps the round state. Returns one of: "", "round_start", "round_end", "match_end".
func step(tick: int, alive_counts: PackedInt32Array, hp_sums: PackedFloat32Array) -> String:
	match phase:
		Phase.FREEZE:
			if tick >= phase_ends_tick:
				phase = Phase.ACTIVE
				phase_ends_tick = tick + round_ticks
				return "round_start"
		Phase.ACTIVE:
			var a0 := alive_counts[0] if alive_counts.size() > 0 else 0
			var a1 := alive_counts[1] if alive_counts.size() > 1 else 0
			if a0 == 0 or a1 == 0:
				var winner := -1
				if a0 > 0 and a1 == 0:
					winner = 0
				elif a1 > 0 and a0 == 0:
					winner = 1
				return _end_round(tick, winner)
			if tick >= phase_ends_tick:
				var winner := -1
				if a0 > a1:
					winner = 0
				elif a1 > a0:
					winner = 1
				else:
					var h0 := hp_sums[0] if hp_sums.size() > 0 else 0.0
					var h1 := hp_sums[1] if hp_sums.size() > 1 else 0.0
					if h0 > h1:
						winner = 0
					elif h1 > h0:
						winner = 1
				return _end_round(tick, winner)
		Phase.ROUND_END:
			if tick >= phase_ends_tick:
				if team_rounds[0] >= rounds_to_win or team_rounds[1] >= rounds_to_win:
					phase = Phase.MATCH_END
					return "match_end"
				round_number += 1
				phase = Phase.FREEZE
				phase_ends_tick = tick + freeze_ticks
				return "round_start"
	return ""


func match_winner() -> int:
	if team_rounds[0] >= rounds_to_win and team_rounds[0] > team_rounds[1]:
		return 0
	if team_rounds[1] >= rounds_to_win and team_rounds[1] > team_rounds[0]:
		return 1
	return -1


func _end_round(tick: int, winner: int) -> String:
	last_winner = winner
	if winner == 0 or winner == 1:
		team_rounds[winner] += 1
	phase = Phase.ROUND_END
	phase_ends_tick = tick + round_end_ticks
	if team_rounds[0] >= rounds_to_win or team_rounds[1] >= rounds_to_win:
		phase = Phase.MATCH_END
		return "match_end"
	return "round_end"
