# LT-034 — R3 Tutorial Playtest Report & Issue Capture (SOK SANA)

**Task:** `LT-034` (4 h · `2026-12-17` · P1 · 3 SP · *Transferred from Tek*)  
**Owner:** SOK SANA  
**Reviewer / Handoff:** TEK CHANSETHA (`LT-036`)  
**Depends on:** [LT-024](../../LT-024.md) and LT-042

**Weekly review decision · 2026-12-20.** [Automated Review 03](LT-034-review-03/Review.md) is accepted for this week's review and LT-035 issue triage. Starting directly in R1, the scripted run reached the R4 entrance. The reviewer also checked the return route and showed how missing CP1 changes recovery after the R3 spikes.

The [LT-034 acceptance criteria](https://github.com/ShiroYaksha01/LowTide/blob/7e7e966/plan.md#L262) still call for three observed testers and Tek's review of the findings. [Section 4](#4-human-playtest-follow-up) records the outstanding work.

---

## 1. Test Build & Environment

| Field | Value |
|---|---|
| **Build** | Pre-check on `4d2367b` (2026-12-13). Reviews 02 and 03 on `07aa34f` (2026-12-20). |
| **Godot version** | Windows 4.7.2 for the pre-check and Review 03. Local 4.8 for Review 02. |
| **Route in Reviews 02 and 03** | Direct R1 Shallows Tutorial launch → R2 Ferry Hall → R3 Flooded Street → R4 Market Entrance |
| **Keyboard controls** | `A/D` move, `Space` sprint, `E` interact, `F` grab, `R` reset. Jump uses `W` on `4d2367b` and `Right Shift` on `07aa34f`. |

---

## 2. Pre-Playtest Readiness (Completed Prerequisites)

- [x] **Movement & Tile Collision (`LT-026`):** Verified 12/12 PASS in `scenes/tests/movement_tile_test.tscn` (jump rise `110.49 px`, landing error `0.017 px`, coyote time, jump buffer, ceiling/wall/ledge/fall-cap checks).
- [x] **Placeholder Tiles & Props (`LT-032`):** Verified 13/13 PASS in `scenes/tests/placeholder_props_test.tscn` (`placeholder_tileset.tres`, `CheckpointLamp`, `PuzzleSwitch`, `DivingBellPedestal`, `PlaceholderGate`).
- [x] **Tide-Switch Softlock Guards (`LT-038`):** Verified 14/14 PASS in `scenes/tests/tide_softlock_test.tscn` (`TideBlocker`, `TideRaft` underside/ceiling-crush refusal, `change_refused` signal, mid-transition lockout).

### Automated Build Pre-Check (`4d2367b`, Godot `4.7.2`)

The pre-check loaded all four room scenes. R1 started grounded at Low Tide. R2 contained the player, checkpoint lamp and R6 gate. Normal startup failed the [LT-024 setup check](../../LT-024.md#2-setup) on the pre-check machine (issues #1 and #2). The table below separates individual observations from full test cases.

---

## 3. Directed checks on `4d2367b`

| [LT-013](../../LT-013.md) / [LT-024](../../LT-024.md) case | Pre-check result | Evidence and limits |
|---|---|---|
| R12-01 / R12-02 | Not run | The startup checks did not exercise missed jumps, gate feedback or retreat. |
| R3-01 / S1 | Partial | R3 started at Low Tide with `R3_LEVER_RELEASED` unset and the log at `y = 648`. Route access and cue readability were not assessed. |
| R3-01 / S2 | Blocked | The empty socket refused a tide change. The build requires the handle and lacks independent tide control before release (issue #3). The three required crossing attempts remain unverified. |
| R3-01 / S3 | Partial | Collecting and fitting the handle set the release flag. High Tide raised the log from `y = 648` to `384`. The pre-check did not document both jumps or the R4 landing. |
| R3-03 / S4–S5 | Not run | No directed misses on the forward or return crossing were recorded. |
| R3-02 / S6 | Partial | Handle and release flags survived a Low Tide reload. The log could rise again without collecting the handle. The full R3 → R2 → R3 route and crossing were not recorded. |
| R3-02 / S7 | Not run | The pre-check did not cover resetting to CP1 after release and completing the crossing. |
| T-01–T-04 | Not run | Loading scenes did not verify door arrivals, entry tide or velocity. |
| S-01 / S8 | Partial | With the player in the log's lower destination, `request_toggle()` returned `false` and the tide stayed High. Rapid input, rider safety, feedback and retry remain unverified on this build. |

---

## Playtest feedback for LT-035 and LT-036

Three reports are recorded below. Review 01 is feedback from a human playtester, with session details unavailable. Review 02 combines automated input with human jumps. Review 03 uses scripted input throughout. None provides a complete unassisted session record for [LT-024 §3](../../LT-024.md#3-first-run-observation).

### Human playtest feedback 01

One human playtester submitted a comment. Their identity, build, date, route, timing and any hints are unknown. The comment cannot yet be matched to a coded session log below.

> what's the point of LowTide and HighTide mechanic, if all that's need is high tide in order to get to the higher platform. what's the purpose of low tide?

**Review finding.** The player could explain why they would raise the water but saw no reason to lower it. A player who starts at Low Tide may finish the lower part of a puzzle without realizing what the water level made possible.

**Suggested next check.** After the unassisted run, ask “What changed when the water moved?” Then observe whether the player chooses to lower the water when returning to a lower objective. Record what they try and whether they can still reach it at High Tide. This helps distinguish a missed cue from a route that works at either tide. See [LT-024, S2–S3](../../LT-024.md) and the route discrepancy in Issue #3.

| Topic | Player feedback (paraphrase) | Suggested follow-up |
|---|---|---|
| Sprinting | Movement stuttered while sprinting. | Walk and sprint over the same stretch. Check whether the character, camera or both stutter. |
| Swimming | The swimming animation looked awkward. | Ask which part looked awkward and compare the stroke timing with movement through the water. |
| Puzzles | There were too few puzzles. | Record where the player stopped and which obstacles they recognized as puzzles. |
| Special ability | The special ability felt weaker and shorter than the normal attack. | Identify the ability and ask whether “shorter” means reach or duration before comparing attacks. |
| Tools and items | The player found no tools or items. | Ask what they expected to use and where they looked for it. |
| Menus and navigation | The player found no menu, settings or map like the one in *Hollow Knight*. | Ask where they wanted a map and which settings they tried to change. |

Under the [proposed MVP scope](../../MVP_SCOPE.md), movement and tide puzzles are core requirements. Combat is conditional, menu requirements remain open, and the feedback adds no new feature commitments.

### Playtest review 02

On 2026-12-20, a reviewer reached the R4 entrance from a direct R1 launch and took the boat back to R2. Normal launch opened the developer test room. The reviewer combined automated inputs with human jumps, so this run does not establish unassisted completion. See [the review record](#review-02-evidence) for the route, findings and test results.

### Playtest review 03

The [illustrated automated review](LT-034-review-03/Review.md) covers `07aa34f` on 2026-12-20 with Windows Godot 4.7.2. The reviewer rated the prototype **6/10** and the tide mechanic **8/10**. They completed the route to the R4 entrance, returned through R3, used the boat to R2 and cleared the separate pump room. They also reproduced a sprint jump that skips pushing the crate. The handle still gates tide control in Issue #3.

**The biggest new finding is that the player can miss CP1.** After collecting the handle and touching the same R3 spikes, the player returned to [R1 with the lamp unlit](LT-034-review-03/fspikes.png) or [R2 with the lamp active](LT-034-review-03/jspikes.png). In the second run, the handle stayed collected. A test that activates CP1 during setup misses the first outcome.

### Findings across the three reviews

Counts below refer to reports. Reviews 02 and 03 tested the same revision with different Godot versions. Proposed checks are for the next playtest and have no recorded results yet.

| Topic | Evidence | Suggested next check |
|---|---|---|
| Entry and recovery | 02 and 03 opened the component test on normal launch (Issue #2) and saw the player cover the CP1 label. 03 also bypassed the lamp. | Launch normally. During the first run, record whether the player activates CP1 without prompting. After debrief, compare both spike recoveries and check the label at rest. |
| Tide discovery | 01 saw no reason to lower the water. 02 and 03 enjoyed the rising log. 02 found the guide clear, while 03 felt it revealed the solution too early. | Record the first action and tide change without coaching. Afterward, ask what each tide made possible. Compare an objective-only opening with the existing instructions. |
| Feedback | 02 and 03 reported missing audio and unclear prompts. 03 found a hidden socket message and a lower-tide prompt during the rise. | Inspect the empty socket, then repeat the interaction while the water moves. Check which actions look available and which actually work. |
| Movement | 01 reported sprint stutter and awkward swimming. 03 completed both actions with fixed-rate inputs and found the character hard to see underwater. | Observe real-time sprinting, swim animation and underwater visibility separately. Fixed-rate success leaves the stutter question open. |
| Other requests | 01 and 02 missed menus and settings. Only 01 reported a weak special ability. | Clarify what the player wanted to change and which ability they compared with the normal attack before proposing scope changes. |

---

## 4. Human playtest follow-up

**Blocked under [LT-024 §2](../../LT-024.md#2-setup).** Normal launch opens the component test room (issue #2), and the handle and socket replace the specified independent lever and Tide Anchor (issue #3). There are **0 of 3 documented first-run sessions**.

Once setup meets the agreed test procedure, Sana will use the [observation record](../../LT-024.md#5-observation-record) for each tester. Record the build, tester code, actions, confusion, retries or elapsed time, hints, outcome and evidence. Link the sessions and count affected testers per issue for Tek's review.

---

## 5. Captured Issues Log (For Tek Review at `LT-036` & Triage at `LT-035`)

| Issue # | Source | Room / Tide | Case ID | Severity | Repro Steps | Expected vs. Observed | Assigned Owner |
|---|---|---|---|---|---|---|---|
| **1** | Build Pre-Check (`4d2367b`) | Startup / All rooms | `LT-024` §2 | **Blocker** | Launch project in Godot `4.7.2` (any room scene). | **Expected:** Zero startup errors. **Observed:** `ERROR: Failed to instantiate an autoload, can't load from path: res://addons/godot_ai/runtime/game_helper.gd` on the pre-check machine, which lacked the local add-on. | SRENG SOPHEAKANHA / TANG NAKRY |
| **2** | Build Pre-Check (`4d2367b`) | Project launch | `LT-024` §2 | **Blocker** | Run the project without specifying a scene (`godot --path "."`). | **Expected:** Launches fresh R1 session (`res://scenes/rooms/r1_shallows_tutorial.tscn`) in Low Tide. **Observed:** `run/main_scene` still points to `res://scenes/tests/component_test.tscn`. | TAK TOEK / TEK CHANSETHA |
| **3** | Build Pre-Check (`4d2367b`) | `R3` / Low Tide | `LT-024` §1, `R3-01` | **Readability / Spec Mismatch** | Enter `scenes/rooms/r3_flooded_street.tscn` and compare puzzle flow with `docs/LT-024.md` & `docs/GDD.md`. | **Expected (`LT-024` / GDD):** Required route uses release lever + Tide Anchor (box/brass handle/socket marked optional). **Observed (`r3_flooded_street.tscn`):** The route requires `MaintenanceChest` (`BrassHandle`) → `TideSocket` (`R3_HANDLE_INSTALLED` sets `R3_LEVER_RELEASED`). Review 03 [skipped the crate push](LT-034-review-03/qgrab.png). | TEK CHANSETHA / TAK TOEK |

---

## 6. `LT-036` Handoff Sign-Off

- [x] Document the integrated build pre-check and issues #1–#3.
- [x] Accept [Review 03 and its 28 screenshots](LT-034-review-03/Review.md) for the weekly review.
- [ ] Record three first-time player sessions using LT-024.
- [ ] Review the findings with TEK CHANSETHA (LT-036).

---

## Review 02 evidence

**Source and method.** Paraphrase of the review supplied for 2026-12-20, branch `docs/LT-036-sprint-1-review`, commit `07aa34f`. The reviewer used local Godot 4.8 stable because Docker Desktop’s Linux engine was unavailable. Automation sent letter keys, including interact and reset. A human performed the Right Shift jumps while the reviewer observed. The reviewer reported a clean working tree before and after the run and closed the test processes. This session is separate from the [LT-036 demo on `7e7e966`](https://github.com/ShiroYaksha01/LowTide/blob/07aa34f454fcf64a73d2e8410e4b05c7f861aa73/docs/LT-036.md).

**Reviewer assessment.** About **5.5–6/10 as a demo** and **3/10 for a first-time player**. The harbour lighting, lighthouse view, jump arcs and rising log stood out. Clear prompts helped the player follow the route. The reviewer found it harder to reach the puzzle than to solve it.

### What happened during the run

| Stage | Observation |
|---|---|
| Normal launch | The “Component test” room showed debug controls, hit counters and a pogo dummy. Starting R1 explicitly exposed the tutorial. This reproduces Issue #2. |
| R1 → R2 | The player crossed the gap, used the lamp switch and reached CP1. The R6 gate clearly named the Diving Bell and High Tide requirements. The player spent roughly a minute on the ticket-booth sill before the reviewer pressed reset. |
| R3 → R4 | The guide led the player through pushing the box, retrieving the brass handle from the chest and fitting it into the socket. The guide referred to a lever. The socket raised the tide and log, and two jumps reached the R4 entrance. This reproduces Issue #3. |
| R4 → R2 | R4 was a placeholder platform. The boat returned the player to R2 without either lock set. The reviewer found no return trigger in R2. The arrival dock was on the opposite side of the room from the boat sign. |
| Reset | Pressing R restored the player at CP1 with progress intact. Retrying R3 from there requires repeating the booth climb, bridge and stairs. |

### Reviewer priorities and proposed checks

These ratings belong to the reviewer. LT-035 and LT-036 determine team priorities. Reaching the R4 entrance demonstrates the Sprint 1 transition only.

| Rating | Finding | Proposed check or change |
|---|---|---|
| P0 | Normal launch bypasses R1. The playable-room tests move the player directly to doors. | Start through the configured main scene and verify a fresh R1 session at Low Tide. |
| P0 | The R4 boat bypasses both locks and only works one way. | Check the shortcut with neither, either and both locks set. Under the [GDD](../../GDD.md), only both locks together should open travel in both directions. Align the boat and arrival point. |
| P1 | The mandatory handle delays the first tide change. A blocked-log warning replaces the guide even after the player steps clear. | Restore the independent lever and Tide Anchor described in [LT-024](../../LT-024.md). Check the guide after a refusal and try the crossing without collecting the handle. |
| P1 | The 93 px jump from counter to sign slows the R2 climb. An R3 reset repeats that climb. | Measure retries and time back to the puzzle. Try a more forgiving first ledge and compare recovery times. |
| P1 | The reviewer heard no audio and found no persistent tide indicator in playable rooms. | Check tide visibility away from the basin and sound cues for movement, interactions, tide changes, refusals, checkpoints and doors. |
| P1 | The player obscures the CP1 label and raise prompt. The “To R3” label clips at the screen edge. Distant prompts suggest E will work out of range. | Check labels at rest, near camera edges and on both sides of interaction range. |
| P2 | R1 mixes a combat dummy with puzzle instructions, uses both “door switch” and “Lamp switch”, and omits sprint guidance. Right Shift is the only jump key. | Review the dummy, switch naming, control hints and accessibility. |
| P2 | Doors blend into the background, the chest lid is hard to read, and the hero and R4 text differ in style from the scenery. Transitions snap the camera. | Review contrast, art consistency and camera movement. Correct the “LoWTide” window title. |
| P2 | The reviewer found no start, pause, settings, fullscreen, volume, rebinding, quit or new-game controls. | Review these requests against [MVP scope](../../MVP_SCOPE.md) before scheduling them. |

**Engineering notes (P2).** The reviewer flagged inline scene scripts, duplicated door checks with different distances, and an export preset that includes tests and add-ons and has no Windows output path. They also noted the outstanding human session records. Task statuses in the review refer to `07aa34f`.

### Subjective scores out of 10

| Area | Score | Area | Score |
|---|---:|---|---:|
| Normal launch | 3 | Direct R1 launch | 6 |
| Movement and collision | 7.5 | R1 tutorial | 6 |
| R2 Ferry Hall | 6.5 | R3 Flooded Street | 5.5 |
| Visual feedback | 5 | Audio | 0 |
| Technical quality | 8 | MVP completeness | 3 |
| Polish | 5 | | |

### Reviewer-reported Godot 4.8 headless results

| Check | Reported result |
|---|---|
| GUT | 4/4 tests, 16 assertions |
| `movement_tile_test` | 12/12 |
| `placeholder_props_test` | 13/13 with `--quit-after` |
| `tide_softlock_test` | 14/14 with `--quit-after` |
| `switch_gate_test` | 130/130 |
| `respawn_test` | 50/50 |
| `room_transition_test` | 46/46 |
| `playable_respawn_test` | 62/62 |
| Default startup and R1–R4 scene loads | Exit 0 with no reported errors or warnings. Startup still opened the wrong room. |

**Outside this review.** The reviewer did not verify Godot 4.7.2, a Windows export or clean machine, gamepad mapping, manual swimming, the live R4 → R3 return crossing or R5–R7. The report gives no R3 solve time or hint history.
