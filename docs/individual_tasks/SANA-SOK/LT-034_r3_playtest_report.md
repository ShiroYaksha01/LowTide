# LT-034 — R3 Tutorial Playtest Report & Issue Capture (SOK SANA)

**Task:** `LT-034` (4 h · `2026-12-17` · P1 · 3 SP · *Transferred from Tek*)  
**Owner:** SOK SANA  
**Reviewer / Handoff:** TEK CHANSETHA (`LT-036`)  
**Depends on:** `LT-024`, `LT-042` (integrated R1–R3 build — both merged in `origin/dev`)  
**Done when:** At least 3 testers observed and problems documented; Tek reviews findings at `LT-036`.

---

## 1. Test Build & Environment

| Field | Value |
|---|---|
| **Build / Commit Hash** | `4d2367b` (`origin/dev` — includes `LT-024`, `LT-042`, `LT-040`, `LT-039`, `LT-044`, `LT-055`) |
| **Godot Version** | `4.7.2.stable.official.ed1daf0bf` (Windows D3D12 Forward+) |
| **Route Tested** | `R1 Shallows Tutorial → R2 Ferry Hall → R3 Flooded Street → R4 Market Entrance` |
| **Controls** | `A/D` move, `Space` sprint, `R-Shift` jump, `E` interact, `F` grab, `R` reset |
| **Session Rule** | Observe without coaching; note hesitation, missed jumps, misread cues, and softlocks. |

---

## 2. Automated Build Pre-Check (`4d2367b`, Godot `4.7.2`)

Executed against the real integrated room scenes (`scenes/rooms/r1_shallows_tutorial.tscn`, `r2_shallows_hub.tscn`, `r3_flooded_street.tscn`, `r4_market_entrance.tscn`) on `2026-12-13`:

- [x] **Room scene loading:** All 4 scenes (`R1`, `R2`, `R3`, `R4`) instantiate cleanly.
- [x] **R1 start state:** Player starts grounded (`is_on_floor() == true`) at `LOW` tide.
- [x] **R2 hub components:** `Player`, `CheckpointLamp`, and R6 gate present.
- [x] **`LT-024` S1 (R3 start state):** Starts at `LOW` tide, `R3_LEVER_RELEASED` unset, `FloatingLog` lowered (`y = 648.0`).
- [x] **`LT-024` S2 (Blocked before activation):** Interacting with empty `TideSocket` before collecting handle refuses tide change (tide stays `LOW`).
- [x] **`LT-024` S3 (Puzzle completion & log rise):** `MaintenanceChest` (`R3_HANDLE_COLLECTED`) → `TideSocket` (`R3_HANDLE_INSTALLED` + `R3_LEVER_RELEASED`) → `HIGH` tide raises `FloatingLog` (`y = 648.0 → 384.0`).
- [x] **`LT-024` S6 (Re-entry persistence):** Reloading R3 at `LOW` tide keeps handle & release flags set and raises `FloatingLog` back to `y = 384.0` without re-collecting handle.
- [x] **`LT-024` S8 / `LT-013` S-01 (Tide safety):** Unsafe `HIGH → LOW` toggle when player occupies the lower `FloatingLog` destination is refused (`request_toggle() == false`, tide stays `HIGH`).
- [ ] **Clean startup & R1 entry (`LT-024` §2):** **FAIL** — see Issues #1 and #2 below.

---

## 3. Directed & Human Playtest Checklist (`docs/LT-013.md` / `docs/LT-024.md`)

Mark each case **Pass**, **Fail**, **Blocked**, **Assisted**, or **Not run** for every human tester:

| Case ID | Scenario | Build Pre-Check (`4d2367b`) | Tester 1 | Tester 2 | Tester 3 | Notes |
|---|---|---|---|---|---|---|
| **R12-01** | Miss tutorial jump & R2 bridge jump; recover cleanly on lower floor and retry | Not run (human) | Not run | Not run | Not run | R1 start grounded verified |
| **R12-02** | Attempt blocked R6 passage on first visit; clear unmet-requirement feedback & retreat | Not run (human) | Not run | Not run | Not run | R2 gate node verified |
| **R3-01 / S1–S3** | R3 crossing blocked until activated **and** tide is HIGH; raised log reaches `y = 384.0` | **Pass** (uses handle/socket; see Issue #3) | Not run | Not run | Not run | `log_y: 648.0 → 384.0` |
| **R3-02 / S6–S7** | Persist progress after leaving to R2 / reset to CP1; R3 starts Low Tide and raises again | **Pass** (S6 verified; S7 human pending) | Not run | Not run | Not run | Flags persist across reload |
| **R3-03 / S4–S5** | Miss forward/reverse R3 jumps; recover via workshop stairs to west walkway & anchor | Not run (human) | Not run | Not run | Not run | |
| **T-01–T-04** | Transitions `R1↔R2` and `R2↔R3` land at expected spawn, entry tide, zero velocity | Not run (human) | Not run | Not run | Not run | |
| **S-01 / S8** | Toggle R3 tide control both ways; unsafe lowering onto player refused without trapping | **Pass** | Not run | Not run | Not run | Unsafe `HIGH→LOW` refused |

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

## 4. Human Tester Session Logs (Minimum 3 Testers Required)

Record the build, date, tester code, first-run actions, assistance, outcome and evidence for each observed session using [LT-024](../../LT-024.md). Keep the scripted checks separate.

### Tester 1
- **Date / Tester Code:** *(fill)*
- **Completed R1 → R3 without hints?** *(Yes / No / Assisted)*
- **Time to solve R3:** *(fill)*
- **Observed hesitation / confusion:** *(fill)*

### Tester 2
- **Date / Tester Code:** *(fill)*
- **Completed R1 → R3 without hints?** *(Yes / No / Assisted)*
- **Time to solve R3:** *(fill)*
- **Observed hesitation / confusion:** *(fill)*

### Tester 3
- **Date / Tester Code:** *(fill)*
- **Completed R1 → R3 without hints?** *(Yes / No / Assisted)*
- **Time to solve R3:** *(fill)*
- **Observed hesitation / confusion:** *(fill)*

---

## 5. Captured Issues Log (For Tek Review at `LT-036` & Triage at `LT-035`)

| Issue # | Source | Room / Tide | Case ID | Severity | Repro Steps | Expected vs. Observed | Assigned Owner |
|---|---|---|---|---|---|---|---|
| **1** | Build Pre-Check (`4d2367b`) | Startup / All rooms | `LT-024` §2 | **Blocker** | Launch project in Godot `4.7.2` (any room scene). | **Expected:** Zero startup errors. **Observed:** `ERROR: Failed to instantiate an autoload, can't load from path: res://addons/godot_ai/runtime/game_helper.gd` on every launch (`project.godot` references a missing local addon). | SRENG SOPHEAKANHA / TANG NAKRY |
| **2** | Build Pre-Check (`4d2367b`) | Project launch | `LT-024` §2 | **Blocker** | Run the project without specifying a scene (`godot --path "."`). | **Expected:** Launches fresh R1 session (`res://scenes/rooms/r1_shallows_tutorial.tscn`) in Low Tide. **Observed:** `run/main_scene` still points to `res://scenes/tests/component_test.tscn`. | TAK TOEK / TEK CHANSETHA |
| **3** | Build Pre-Check (`4d2367b`) | `R3` / Low Tide | `LT-024` §1, `R3-01` | **Readability / Spec Mismatch** | Enter `scenes/rooms/r3_flooded_street.tscn` and compare puzzle flow with `docs/LT-024.md` & `docs/GDD.md`. | **Expected (`LT-024` / GDD):** Required route uses release lever + Tide Anchor (box/brass handle/socket marked optional). **Observed (`r3_flooded_street.tscn`):** Required route uses workshop box → `MaintenanceChest` (`BrassHandle`) → `TideSocket` (`R3_HANDLE_INSTALLED` sets `R3_LEVER_RELEASED`). Reconcile spec or room before human playtest. | TEK CHANSETHA / TAK TOEK |

---

## 6. `LT-036` Handoff Sign-Off

- [x] Integrated R1–R3 build (`4d2367b`) pre-checked in Godot `4.7.2` with 3 real build/spec issues captured above.
- [ ] At least **3 human testers** observed unassisted on the integrated R1–R3 build (`LT-024` §3).
- [ ] Findings reviewed with **TEK CHANSETHA** (`LT-036`) before the Dec 18 Sprint 1 Review.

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
