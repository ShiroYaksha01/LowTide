# LowTide World State and Signal API

**Task:** LT-017 · **Owner:** SRENG SOPHEAKANHA · **Revision:** v0.1, 2026-11-30
**Status:** Implemented and tested locally; not yet reviewed.
**Design:** [STATE_MODEL.md](STATE_MODEL.md) (LT-007)

## 1. Files

| File | Contents |
|---|---|
| `scripts/state/world_state.gd` | `WorldState` autoload: session state and signals |
| `scripts/state/ids.gd` | `Ids`: every shared ability, room, spawn and flag ID |
| `scripts/state/game_types.gd` | `GameTypes.Tide` (`LOW`, `HIGH`) |
| `scripts/tests/state/`, `scenes/tests/world_state_test.tscn` | Contract tests and test stand-ins |

## 2. `WorldState`

| Member | Meaning | Who may call or write it |
|---|---|---|
| `tide` | Current tide | Tide controller, room transitions, respawn |
| `has_flag(flag) -> bool` | Is the flag set? | Anyone |
| `set_flag(flag, value := true)` | Sets or clears a flag | Interactables, puzzle logic |
| `has_ability(ability) -> bool` | Is the ability owned? | Anyone |
| `gain_ability(ability)` | Grants an ability | Ability pickup |
| `checkpoint_room`, `checkpoint_spawn` | Active respawn point | Read only |
| `set_checkpoint(room_id, spawn_id)` | Changes the respawn point | Checkpoints |
| `new_game()` | Restores initial values | Game start or restart |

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

## 4. Using it

Read the current state in `_ready()`, then listen. Connect **methods**, so Godot disconnects them when the node is freed.

```gdscript
func _ready() -> void:
	WorldState.flag_changed.connect(_on_flag_changed)
	_apply()


func _on_flag_changed(flag: StringName, _value: bool) -> void:
	if flag == Ids.R3_LEVER_RELEASED:
		_apply()
```

Object interface (base class arrives in LT-028):

| Method | Rule |
|---|---|
| `can_interact() -> bool` | True only while using the object would do something |
| `interact()` | Takes no arguments; re-checks `can_interact()` itself |

## 5. ID registry

Add new IDs to `ids.gd` and this table in the same pull request.

| Constant | Value | Set by | Status |
|---|---|---|---|
| `DIVING_BELL` | `diving_bell` | Pickup | MVP scope (R5); LT-008 places it in R6 |
| `R2_TIDE_GATE_OPENED` | `r2.tide_gate.opened` | R2 Tide Gate | Provisional: LT-009 only |
| `R3_HANDLE_COLLECTED` | `r3.lift_handle.collected` | Chest; an open chest is derived from this | From LT-009 |
| `R3_HANDLE_INSTALLED` | `r3.lift_handle.installed` | Tide control | From LT-009 |
| `R3_LEVER_RELEASED` | `r3.release_lever.released` | Release lever | From plan (LT-028); not in LT-009 |
| `R4_SIGIL_COLLECTED` | `r4.tide_sigil.collected` | Pickup | Provisional: LT-008/009 only |
| `R4_SWITCH_LOW` | `r4.switch_low.activated` | Switch | Provisional: MVP scope only |
| `R4_SWITCH_HIGH` | `r4.switch_high.activated` | Switch | Provisional: MVP scope only |
| `R7_SWITCH_A`, `_B`, `_C` | `r7.switch_*.activated` | Switches | Provisional: MVP scope only |
| `ENDING_TRIGGERED` | `game.ending.triggered` | Ending | Provisional |

Room IDs are `r1`–`r7`. Spawn IDs are `checkpoint` and `from_r1`–`from_r7`.

## 6. Tests

From the repository root, with `godot` standing for your Godot executable. Import once after cloning or adding scripts:

```powershell
godot --headless --path . --import
```

```powershell
godot --headless --path . res://scenes/tests/world_state_test.tscn
```

Exit code 0 means pass.

**Result, 2026-11-30:** 65 checks, 0 failed, on Godot **4.6.1** (the project declares **4.7**; rerun on 4.7 before approval). In the earlier 58-check version, removing the duplicate guard in `set_flag` made 2 checks fail, as expected.

The suite also runs the LT-009 R3-to-R2 state sequence, using test stand-ins.

| LT-007 test case | Covered here |
|---|---|
| 1–3: no duplicate signals | Yes |
| 4: gate with two requirements | Yes, with a test stand-in |
| 5: reloaded object shows state | Yes, with a test stand-in; real rooms later |
| 6: respawn keeps state and applies entry tide | No: needs LT-039 |
| 7: `new_game()` restores values | Yes |
| 8: refused tide change leaves state unchanged | No: needs the tide controller (LT-016/027) |

## 7. Open items

- The R3 design in [LT-009](LT-009.md) uses an installable handle and a lever as the tide control; the plan describes a separate release lever. Level, puzzle and tide owners should pick one.
- The R4–R7 content differs between [MVP_SCOPE.md](MVP_SCOPE.md) and [LT-008](LT-008.md).
- The position of the R3 pushable box is not part of session state; it resets when the room reloads.
- The `[autoload]` entry in `project.godot` needs approval from TANG NAKRY.
