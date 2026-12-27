# LowTide World State and Signal API

**Task:** LT-017 · **Owner:** SRENG SOPHEAKANHA · **Revision:** v0.2, 2026-12-01
**Status:** Implemented and tested locally; not yet reviewed.
**Design:** [STATE_MODEL.md](STATE_MODEL.md) (LT-007) · [GDD v0.1](GDD.md) (LT-012, review draft)

## 1. Files

| File | Contents |
|---|---|
| `scripts/state/world_state.gd` | `WorldState` autoload: session state and signals |
| `scripts/state/rules.gd` | `Rules`: conditions derived from state |
| `scripts/state/ids.gd` | `Ids`: every shared ability, room, spawn and flag ID |
| `scripts/state/game_types.gd` | `GameTypes.Tide` (`LOW`, `HIGH`) |
| `scripts/tests/state/`, `scenes/tests/world_state_test.tscn` | Contract tests and test stand-ins |

## 2. `WorldState`

| Member | Meaning | Who may call or write it |
|---|---|---|
| `tide` | Current tide of the loaded room | Tide controller, room transitions, respawn |
| `has_flag(flag) -> bool` | Is the flag set? | Anyone |
| `set_flag(flag, value := true)` | Sets or clears a flag | Interactables, puzzle logic |
| `has_ability(ability) -> bool` | Is the ability owned? | Anyone |
| `gain_ability(ability)` | Grants an ability | Diving Bell pedestal or Tollkeeper defeat |
| `checkpoint_room`, `checkpoint_spawn` | Active respawn point | Read only |
| `set_checkpoint(room_id, spawn_id)` | Changes the respawn point | Checkpoints |
| `new_game()` | Restores initial values: no progress, R1 start, Low Tide | Game start or restart |

All registry flags are permanent during play. Clearing a flag (`value = false`) exists for tests and tools; gameplay code does not use it.

## 3. Signals

| Signal | Emitted when | Not emitted when |
|---|---|---|
| `tide_changed(tide)` | The tide changes | Set to the current value |
| `flag_changed(flag, value)` | A flag is set or cleared | Already in that state |
| `ability_gained(ability)` | A new ability is granted | Already owned |
| `checkpoint_changed(room_id, spawn_id)` | The respawn point changes | Same room and spawn |
| `state_reset` | `new_game()` finishes | Never otherwise |

Behaviour to rely on:
- State is already updated when a signal arrives.
- `new_game()` clears flags and abilities **without** emitting `flag_changed` for each. It may emit `tide_changed` first, then `state_reset`. The caller reloads the starting room.

## 4. Derived rules

Nothing in this table is stored. Call the rule instead of repeating its condition.

| Rule | True when | Re-check on | Used by |
|---|---|---|---|
| `Rules.are_r4_locks_open()` | Both R4 switches set | `flag_changed`, `state_reset` | Both ferry departures and the Market guide |
| `Rules.can_depart_r2_to_r6()` | Diving Bell owned **and** tide is High | `ability_gained`, `tide_changed` | R2 exit to R6 only |
| `Rules.is_engine_ready()` | All three R7 switches set | `flag_changed` | Engine appearance |
| `Rules.can_trigger_ending()` | Engine ready and ending not yet triggered | `flag_changed` | Engine interaction |

- [LT-061](LT-061.md) defines `Rules.R4_LOCKS` as the ordered flag IDs for SW1 and SW2. The Floodgate receives this list as `required_flags` before entering the tree. Both docks use the same list to decide which flag changes refresh their prompts. There is no separate shortcut flag.
- Departure conditions are checked in the source room, before the destination spawn's tide is applied.
- The return from R6 to R2 has no condition.

## 5. Using it

Read the current state in `_ready()`, then listen. Connect **methods**, so Godot disconnects them when the node is freed.

Every room is rebuilt from its scene file on each visit, so anything a player has opened, collected or solved must be a `WorldState` flag or ability, read back in `_ready()` (LT-051). Do not keep progress in a node variable, a room script variable or a `static var`: the first resets on revisit, and the last survives `new_game()` unless every caller remembers to clear it. Connect `state_reset` as well as `flag_changed`, because `new_game()` clears flags without emitting `flag_changed`. Example for the R2 passage, which depends on two kinds of change:

```gdscript
func _ready() -> void:
	WorldState.ability_gained.connect(_on_ability_gained)
	WorldState.tide_changed.connect(_on_tide_changed)
	_apply()


func _on_ability_gained(_ability: StringName) -> void:
	_apply()


func _on_tide_changed(_tide: GameTypes.Tide) -> void:
	_apply()


func _apply() -> void:
	var open := Rules.can_depart_r2_to_r6()
```

Object interface (base class arrives in LT-028):

| Method | Rule |
|---|---|
| `can_interact() -> bool` | True only while using the object would do something |
| `interact()` | Takes no arguments; re-checks `can_interact()` itself |

The Engine's interaction uses `Rules.can_trigger_ending()` for `can_interact()` and sets `Ids.ENDING_TRIGGERED`. The ending presentation starts from that `flag_changed` signal, so re-entering the room does not replay it.

## 6. ID registry

Add new IDs to `ids.gd` and this table in the same pull request.

| Constant | Value | Set by |
|---|---|---|
| `DIVING_BELL` | `diving_bell` | R5 pedestal |
| `LANTERN_DASH` | `lantern_dash` | Optional reward for defeating the R4 Tollkeeper |
| `R3_LEVER_RELEASED` | `r3.release_lever.released` | R3 release lever |
| `R4_SWITCH_LOW` | `r4.switch_low.activated` | R4 SW1, at Low Tide |
| `R4_SWITCH_HIGH` | `r4.switch_high.activated` | R4 SW2, at High Tide |
| `R5_VAULT_OPENED` | `r5.vault.opened` | Opening the archive chest lights the vault socket and extends the return bridge. Both restore on revisit. |
| `R4_TOLLKEEPER_DEFEATED` | `r4.tollkeeper.defeated` | [Tollkeeper defeat](COMBAT_DESIGN.md) removes the encounter for the session. Both R4 routes depend only on the switches. |
| `R7_SWITCH_A` | `r7.switch_a.activated` | R7 SW1, Low Tide route |
| `R7_SWITCH_B` | `r7.switch_b.activated` | R7 SW2, High Tide platforming |
| `R7_SWITCH_C` | `r7.switch_c.activated` | R7 SW3, Diving Bell route |
| `ENDING_TRIGGERED` | `game.ending.triggered` | Engine completion interaction |
| `R1_LAMP_STAIR`, `R1_LAMP_LEDGE` | `r1.lamp.stair`, `r1.lamp.ledge` | R1 stair lamps; both open the exit door, proposed ([STORY.md](STORY.md)) |
| `R2_HOIST_SOLVED` | `r2.hoist.solved` | R2 cargo hoists left as a stair to the loft, proposed ([STORY.md](STORY.md)) |
| `R2_CHEST_OPENED` | `r2.chest.opened` | R2 hub chest, optional (LT-051) |
| `R1_PAGE` to `R7_PAGE` | `r1.page.found` to `r7.page.found` | Keeper's pages, optional and proposed ([PAGES_AND_FINALE.md](PAGES_AND_FINALE.md)) |

The LT-020 workshop uses `Ids.R3_HANDLE_COLLECTED` for the opened maintenance chest and `Ids.R3_HANDLE_INSTALLED` for the repaired socket. The movable box resets on room entry.

Rooms are `r1`–`r7`. Checkpoints use spawn `checkpoint`: R1 start, then CP1 in R2, CP2 in R5 and CP3 in R6. Door spawns are `from_<room>`.

The R4 `arena` marker locates the encounter. The Market has no `checkpoint` spawn and never changes the active lamp.

## 7. Arrival tides (reference for LT-018)

From GDD section 9. Each destination spawn declares its `entry_tide`; the
complete contract, including reset order and R6-to-R2 recovery, is specified in
[LT-018](LT-018.md). Transition code does not exist yet.

| Room | Spawn: entry tide |
|---|---|
| R1 | `checkpoint`: Low · `from_r2`: Low |
| R2 | `checkpoint`: Low · `from_r1`, `from_r3`, `from_r4`: Low · `from_r6`: **High** |
| R3 | `from_r2`: Low · `from_r4`: **High** |
| R4 | `from_r3`, `from_r5`, `from_r2`: Low |
| R5 | `checkpoint`: Low · `from_r4`: Low |
| R6 | `checkpoint`: **High** · `from_r2`, `from_r7`: **High** |
| R7 | `from_r6`: Low |

## 8. Tests

From the repository root, with `godot` standing for your Godot executable. Import once after cloning or adding scripts:

```powershell
godot --headless --path . --import
```

```powershell
godot --headless --path . res://scenes/tests/world_state_test.tscn
```

Exit code 0 means pass.

**Result, 2026-12-01:** 94 checks, 0 failed, on Godot **4.6.1** (the project declares **4.7**; rerun on 4.7 before approval). Removing the High Tide condition from `can_depart_r2_to_r6` made 2 checks fail, as expected.

| Covered | Not covered |
|---|---|
| Signals fire only on real changes | Respawn applying the entry tide (LT-039) |
| `new_game()` restores initial values | Refused tide changes (LT-016, LT-027) |
| R4 locks in both orders | Room transitions and spawns (LT-018, LT-029) |
| R2 to R6 truth table (4 cases) | Real gates, levers and Engine (LT-028, 050, 072, 082) |
| R7 combinations (8) and once-only ending | Physics, collision and reachability |
| GDD walkthrough as state changes | |

## 9. Open items

- The GDD is a review draft (LT-012). IDs and rules may change at the December 4 review.
- [STATE_MODEL.md](STATE_MODEL.md) section 7 shows gates reading flags and abilities only; the R2 passage also reads the tide, as in section 4 here.
- Checkpoint activation by touch is the GDD's proposed default, pending review.
- The `[autoload]` entry in `project.godot` needs approval from TANG NAKRY.
