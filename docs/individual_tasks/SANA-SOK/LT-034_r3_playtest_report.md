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

## 4. Human Tester Session Logs (Minimum 3 Testers Required)

> **Note:** Automated build verification cannot substitute for observing 3 real human testers under `LT-024` §3. Fill in each unassisted session below after recruiting 3 testers on the reconciled build.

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
