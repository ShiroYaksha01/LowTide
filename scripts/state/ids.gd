class_name Ids
## Every shared ID. Use these constants; never type an ID string in a scene script.
## Registry: docs/STATE_API.md. Source: docs/GDD.md section 13.

# Abilities
const DIVING_BELL := &"diving_bell"
## Won from the Tollkeeper (docs/COMBAT_DESIGN.md).
const LANTERN_DASH := &"lantern_dash"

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
## Just outside the Tollkeeper's gate: the fight sets this so a defeat costs seconds, not a room.
const SPAWN_ARENA := &"arena"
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
const R4_TOLLKEEPER_DEFEATED := &"r4.tollkeeper.defeated"
const R7_SWITCH_A := &"r7.switch_a.activated"
const R7_SWITCH_B := &"r7.switch_b.activated"
const R7_SWITCH_C := &"r7.switch_c.activated"
const ENDING_TRIGGERED := &"game.ending.triggered"
const R1_LAMP_STAIR := &"r1.lamp.stair"
const R1_LAMP_LEDGE := &"r1.lamp.ledge"
const R1_LAMP_CELLS := &"r1.lamp.cells"
const R2_HOIST_SOLVED := &"r2.hoist.solved"
const R2_CHEST_OPENED := &"r2.chest.opened"
const R1_PAGE := &"r1.page.found"
const R2_PAGE := &"r2.page.found"
const R3_PAGE := &"r3.page.found"
const R4_PAGE := &"r4.page.found"
const R5_PAGE := &"r5.page.found"
const R5_VAULT_OPENED := &"r5.vault.opened"
const R6_PAGE := &"r6.page.found"
const R7_PAGE := &"r7.page.found"
