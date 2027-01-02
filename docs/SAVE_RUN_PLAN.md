# Save and continue a run

**Proposal for review · 2027-01-02 · One local run per OS user**

Players should be able to leave through the pause menu, close LowTide, and resume their progress the next time they launch it. One slot gives the title screen a single clear action, **Continue**. A future slot picker could reuse the same file format.

## Player experience

| Situation | Proposed behavior |
|---|---|
| First launch | Focus **New Game**. Show **Continue** first and focus it only when a valid run exists. |
| New Game | Start in The Shallows with the opening story. If a run exists, ask “Replace your saved run?” with **Cancel** focused. Cancel leaves the run intact. |
| New run begins | Create the initial save at the R1 start. Stage the new file and confirm the start scene is ready before replacing an existing run. |
| Touch a checkpoint lamp | Autosave after the lamp activates and refills health. Touching the same lamp again also saves new progress. |
| Pause → **Save & Quit to Title** | Save all current permanent progress, including changes since the last lamp. Return to the title only after a successful write. |
| Continue | Resume at the last lamp, or the R1 start before the first lamp. Show the destination alongside the action. Skip the opening story. |
| Close the app during gameplay | The last successful save remains available. Explain the save points in the pause menu. |

For example, activate the R2 lamp, open both Market locks in R4, then save and quit. After relaunch, Continue places the player at the R2 lamp with the ferry unlocked. Leaving by closing the window before saving would restore the earlier lamp save.

## Implementation order

| Step | Proposed lead | Estimate | Work and completion check |
|---|---|---|---|
| 1. Define the run snapshot | Sopheakanha | 2–3 h | Add typed snapshot and restore methods to [WorldState](../scripts/state/world_state.gd) and [Health](../scripts/state/health.gd). Round-trip a run with puzzles, collectibles, abilities and oil. |
| 2. Write and validate the file | Sopheakanha | 3–4 h | Implement a small local save service with an injectable file path, a versioned format and explicit error results. Exercise interrupted writes and invalid files. |
| 3. Resume from a fresh launch | Sopheakanha | 2–3 h | Share production room registration between the title and playable rooms. Restore a checkpoint in a new process without visiting R1 first. |
| 4. Connect menus and lamps | Tek | 3–4 h | Integrate [title](../scripts/ui/title_menu.gd), [pause](../scripts/ui/pause_menu.gd), [shared menu](../scripts/ui/game_menu.gd) and [lamp](../scripts/props/checkpoint_lamp.gd). Verify focus, confirmations, repeat lamp visits, and save errors. |
| 5. Verify and document | Sana and Nakry with independent review | 3–5 h | Exercise the scenarios below in Godot and the Windows export. Record evidence and update the state contract and player guide. |

**Estimated effort is 13–19 person-hours** for the current playable route, including verification. These are planning estimates and suggested owners. Team availability and later room integration need separate confirmation. Steps 2 and 3 can proceed together once step 1 defines the snapshot.

### Save data and recovery

- Store one versioned record at `user://run.json` with `version`, `checkpoint_room`, `checkpoint_spawn`, `flags`, `abilities` and `oil`. Store stable IDs from [Ids](../scripts/state/ids.gd) as strings. Keep controls and sound in their existing files.
- Restore all permanent flags, including pages, opened chests, switches and defeated bosses. Restore Diving Bell and Lantern Dash ownership. Derive gates and shortcuts through existing rules. Resume with full flames and the saved oil count, consistent with lamp recovery.
- Rebuild the room at the named spawn using its entry tide. Leave player coordinates, room-local puzzles in progress, enemy health, animations and developer settings out of the file.
- Validate the whole record before changing live state. Check the version, types, known IDs, legal checkpoint pairs, oil bounds and progression dependencies. Distinguish a missing file from a damaged file or an unsupported version. Preserve unreadable files and explain the problem before offering explicit replacement.
- Write to a temporary file in the same directory, close it, read it back and validate it before replacement. Keep the previous verified save recoverable until replacement succeeds. If startup detects an interrupted replacement, offer explicit recovery of the verified previous run. Never silently start over.
- Allow only one save or load at a time. On manual save failure, keep the run paused with **Retry** and **Resume**. On autosave failure, show a visible warning and allow retry. Never show a success message until the write succeeds.

### Integration details

1. Production rooms currently register in [ShallowsRoom._enter_tree](../scripts/rooms/shallows_room.gd). Extract that list into one shared registration function available from the title before Continue. Preserve direct room launches and test fixtures. The current production list covers R1–R5. Support R1 start, R2 CP1 and R5 CP2 first. Enable R6 CP3 when its production scene and safe High Tide arrival are wired.
2. Load from disk on Continue, even in the same process. Apply the validated state before the destination room reads it in `_ready()`. Restore silently so pickups, rewards and the ending cannot fire again. Keep `state_reset` specific to New Game. Clear transient health timers and refresh the HUD.
3. Use [RoomTransitions.go_to](../scripts/world/room_transitions.gd) with the checkpoint IDs. Handle both immediate rejection and deferred cancellation. If either occurs, roll back staged state, restore title focus and show the error. Keep the save available for retry.
4. Enable writes only for runs started or continued through the title. Suppress writes during loading, death and transitions. Save after the active player's lamp interaction completes. The current `checkpoint_changed` signal skips repeat visits and fires before the health refill.
5. For replacement, stage a fresh R1 snapshot separately. If startup or the initial save fails, retain the previous file and offer retry or return to title. Keep confirmation and saving screens responsive to keyboard, controller and mouse.

## Acceptance scenarios

Use isolated save paths for every automated test. Run script checks, main-scene startup, GUT, and the menu, world-state, checkpoint and transition scene suites. Repeat the fresh-launch path in an exported Windows build.

- Start with an empty save directory. Start a run, save before the first lamp, quit the application and relaunch. Continue returns to R1 with progress intact and the intro skipped.
- Complete the R2 → R4 ferry example above. Verify both switch orders. Revisit the same lamp after collecting a page, close the app and verify that the repeated touch saved the page.
- Continue at R5 with the vault open and the Diving Bell acquired. Verify the bridge, ability, oil and full flames. Check that the optional Tollkeeper defeat and Dash persist together. Test death and Back to Lamp after loading.
- Cancel New Game replacement and verify the original file still loads. Confirm replacement and verify a clean run with the normal intro, starting oil and no prior unlocks. Check that control and sound settings survive.
- Simulate an unwritable directory, interrupted replacement, malformed data, a newer version, invalid checkpoint, failed transition and repeated button presses. Verify visible errors, usable menus, and preservation of the previous valid save.
- When R6 and the ending are integrated, verify CP3 at High Tide with the Bell, safe return to R2, and once-only ending behavior. Decide whether completed runs remain resumable before enabling finale saves.

## Scope decision

Disk saves are excluded by [MVP scope §5](MVP_SCOPE.md#5-conditional-and-excluded-features) and the [project plan](../plan.md). Treat this as new scope affecting M05, M06, M08, M11 and M12. Existing work covers state and arrivals (LT-017/018/029), checkpoints and progress (LT-039/051/061/062), and regression coverage (LT-093). R6 and finale checks depend on LT-071/073/082/084.

Tek would coordinate agreement on the single slot, lamp-based recovery, save triggers and available hours under [scope change control](MVP_SCOPE.md#8-change-control). The forecast already exceeds conservative capacity. Schedule this after the MVP unless the team can identify the hours to trade before the January 15 feature freeze. If approved, assign a new task ID and reconcile the scope, GDD, project plan and course tracker.
