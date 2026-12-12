class_name Ids
## Every shared ID. Use these constants; never type an ID string in a scene script.
## Registry: docs/STATE_API.md. Source: docs/GDD.md section 13.

# Abilities
const DIVING_BELL := &"diving_bell"

# Rooms
const R1 := &"r1"
const R2 := &"r2"
const R3 := &"r3"
const R4 := &"r4"
const R5 := &"r5"
const R6 := &"r6"
const R7 := &"r7"

# Spawn points. SPAWN_CHECKPOINT is the R1 start and the lamp spawn in R2, R5 and R6.
const SPAWN_CHECKPOINT := &"checkpoint"
const SPAWN_FROM_R1 := &"from_r1"
const SPAWN_FROM_R2 := &"from_r2"
const SPAWN_FROM_R3 := &"from_r3"
const SPAWN_FROM_R4 := &"from_r4"
const SPAWN_FROM_R5 := &"from_r5"
const SPAWN_FROM_R6 := &"from_r6"
const SPAWN_FROM_R7 := &"from_r7"

# Flags. All are permanent for the session.
const R3_LEVER_RELEASED := &"r3.release_lever.released"
const R3_HANDLE_COLLECTED := &"r3.lift_handle.collected"
const R3_HANDLE_INSTALLED := &"r3.lift_handle.installed"
const R4_SWITCH_LOW := &"r4.switch_low.activated"
const R4_SWITCH_HIGH := &"r4.switch_high.activated"
const R7_SWITCH_A := &"r7.switch_a.activated"
const R7_SWITCH_B := &"r7.switch_b.activated"
const R7_SWITCH_C := &"r7.switch_c.activated"
const ENDING_TRIGGERED := &"game.ending.triggered"
