class_name Rules
## Conditions derived from WorldState, so every consumer uses the same definition.
## Nothing here is stored. Source: docs/GDD.md sections 9 to 16.

const R4_LOCKS: Array[StringName] = [Ids.R4_SWITCH_LOW, Ids.R4_SWITCH_HIGH]


## R4: opens both the Floodgate to R5 and the R2 shortcut, in both directions.
static func are_r4_locks_open() -> bool:
	return R4_LOCKS.all(WorldState.has_flag)


## Checked only when leaving R2 for R6. The return from R6 has no condition.
static func can_depart_r2_to_r6() -> bool:
	return WorldState.has_ability(Ids.DIVING_BELL) \
			and WorldState.tide == GameTypes.Tide.HIGH


## R7: the completion interaction is available (it may already have been used).
static func is_engine_ready() -> bool:
	return WorldState.has_flag(Ids.R7_SWITCH_A) \
			and WorldState.has_flag(Ids.R7_SWITCH_B) \
			and WorldState.has_flag(Ids.R7_SWITCH_C)


## True only while using the Engine would fire the ending.
static func can_trigger_ending() -> bool:
	return is_engine_ready() and not WorldState.has_flag(Ids.ENDING_TRIGGERED)
