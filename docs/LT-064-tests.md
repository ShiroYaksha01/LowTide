# LT-064 · Sunken Archive and pickup pedestal

**Final pickup integration passed on 2026-12-27.** Tested the [playable archive](../scenes/rooms/r5_sunken_archive.tscn) with [dev at f6bff49](https://github.com/ShiroYaksha01/LowTide/commit/f6bff49e1ba09401ffa0b4a3c47bf4403ea7ccdb) on Windows with Godot 4.8 stable at 60 physics ticks per second. The [CP2 lamp](../scenes/props/checkpoint_lamp.tscn) and [Diving Bell pedestal](../scenes/props/diving_bell_pedestal.tscn) satisfy the [LT-064 pickup criteria](../plan.md#L282-L284).

## Checkpoint and pickup regression

Run the [checkpoint test](../scripts/tests/checkpoint_route_test.gd) from the project root. Replace `godot` with the path to the Godot 4.8 executable if it is outside your PATH.

```powershell
godot --headless --fixed-fps 60 --path . res://scenes/tests/checkpoint_route_test.tscn
```

**74 checks passed, 0 failed, 0 warnings.** The test uses the hub's R5 registration and checks the loaded scene path. CP1 and CP2 use the playable rooms. CP3 still uses the R6 fixture. R5 has a solid floor and no spikes, so the test adds a temporary collision zone below the floor to exercise hazard and out-of-bounds recovery.

- Before pickup, reset returned the player to CP2 at Low Tide with the Bell available. Interact granted deep diving, hid the Bell and changed the pedestal status to `Collected`. A second interaction could not grant it again.
- After pickup, reset, hazard recovery and a fall all returned the player to CP2 with deep diving available. Leaving for R4 and re-entering R5 in the keyboard run below also preserved the empty pedestal and the ability.
- With the Bell and both switches active, only the anchor prompt appeared at R2 x = 1216.166. One press raised the tide without leaving R2. At the dock only the ferry prompt appeared and one press took the player to R4.

## Reproduce the keyboard check

A separate local run starting in R4 passed **54/54 checks** with simulated keyboard input. It used the room doors, switches and pickup without injecting progression flags. The [Diving Bell traversal test](../scenes/tests/diving_bell_traversal_test.tscn) also passed.

| Action | Result observed |
| --- | --- |
| Enter from the [R4 Floodgate](LT-053.md), then take the left door before pickup. | The player arrived dry at Low Tide and could return without the Bell. |
| Walk past the lamp. Press R before pickup, then walk left and take the door to R4. | CP2 activated. Reset returned the player to the lamp with the Bell available. The dry return to R4 remained accessible. |
| Walk down to the Bell and back up to the door. Pass the pedestal and enter the pool. | The ramp was walkable in both directions before and after pickup. Without the Bell, diving stayed limited near the surface. W and A returned the player to the dry west bank. |
| Return to the pedestal, press E twice, then hold S in the pool. Swim right with D under the stone divider. | The first press collected the Bell. The second left the pedestal empty. The player could now pass under the divider and surface on the east bank. |
| Use W and D to exit on the east bank. Read the [Keeper's page](../scenes/interactables/keeper_page.tscn) with E. Jump onto the stone ledge and press E at the [chest](../scenes/interactables/chest.tscn). | The page stayed collected after reset. A pearl rose into the arch and a wooden bridge extended from the divider. A second press did not repeat the interaction. |
| Jump left with Right Shift via the two ledges to the top of the divider and cross the bridge. | The player returned to the dry west bank. |
| Reset, walk back to R4 and re-enter R5. Check the pedestal, then return through R4, ride the ferry to R2 and reset again. | The Bell remained collected on the revisit and in R2. Reset from R2 returned the player to CP2. |
