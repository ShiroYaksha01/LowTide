# LT-034 — R3 Tutorial Playtest Report & Issue Capture (SOK SANA)

**Task:** `LT-034` (4 h · `2026-12-17` · P1 · 3 SP · *Transferred from Tek*)  
**Owner:** SOK SANA  
**Reviewer / Handoff:** TEK CHANSETHA (`LT-036`)  
**Depends on:** `LT-024`, `LT-042` (integrated R1–R3 build)  
**Done when:** At least 3 testers observed and problems documented; Tek reviews findings at `LT-036`.

---

## 1. Test Build & Environment

| Field | Value |
|---|---|
| **Build / Commit Hash** | *(fill when `LT-024` + `LT-042` are merged into `dev`)* |
| **Godot Version** | `4.7.2.stable.official.ed1daf0bf` |
| **Route Tested** | `R1 Shallows Tutorial → R2 Ferry Hall → R3 Rising Platform` (and return `R3 → R2`) |
| **Controls** | `A/D` move, `Space` sprint, `R-Shift` jump, `E` interact, `F` grab, `R` reset |
| **Session Rule** | Observe without coaching; note hesitation, missed jumps, misread cues, and softlocks. |

---

## 2. Pre-Playtest Readiness (Completed Prerequisites)

- [x] **Movement & Tile Collision (`LT-026`):** Verified 12/12 PASS in `scenes/tests/movement_tile_test.tscn` (jump rise `110.49 px`, landing error `0.017 px`, coyote time, jump buffer, ceiling/wall/ledge/fall-cap checks).
- [x] **Placeholder Tiles & Props (`LT-032`):** Verified 13/13 PASS in `scenes/tests/placeholder_props_test.tscn` (`placeholder_tileset.tres`, `CheckpointLamp`, `PuzzleSwitch`, `DivingBellPedestal`, `PlaceholderGate`).
- [x] **Tide-Switch Softlock Guards (`LT-038`):** Verified 14/14 PASS in `scenes/tests/tide_softlock_test.tscn` (`TideBlocker`, `TideRaft` underside/ceiling-crush refusal, `change_refused` signal, mid-transition lockout).
- [ ] **Integrated R1–R3 Build (`LT-024` + `LT-042`):** Pending merge into `dev`.

---

## 3. Checklist per Tester (`docs/LT-013.md`)

Mark each case **Pass**, **Fail**, **Blocked**, or **Not run** for every tester:

| Case ID | Scenario | Tester 1 | Tester 2 | Tester 3 | Notes |
|---|---|---|---|---|---|
| **R12-01** | Miss tutorial jump & R2 bridge jump; recover cleanly on lower floor and retry | Not run | Not run | Not run | |
| **R12-02** | Attempt blocked R6 passage on first visit; clear unmet-requirement feedback & retreat | Not run | Not run | Not run | |
| **R3-01** | R3 crossing blocked until log is released **and** tide is HIGH; both jumps reachable once raised | Not run | Not run | Not run | |
| **R3-02** | Release log, leave to R2 (or reset to CP1), re-enter R3; lever stays released at Low Tide | Not run | Not run | Not run | |
| **R3-03** | Miss forward/reverse R3 jumps; recover via workshop stairs to west walkway & Tide Anchor | Not run | Not run | Not run | |
| **T-01–T-04** | Transitions `R1↔R2` and `R2↔R3` land at expected spawn, entry tide, zero velocity | Not run | Not run | Not run | |
| **S-01** | Toggle R3 Tide Anchor both ways (normal + rapid repeat `E`); no trapping or desync | Not run | Not run | Not run | |

---

## 4. Tester Session Logs (Minimum 3 Testers Required)

### Tester 1
- **Date / Tester ID:** *(fill)*
- **Completed R1 → R3 without hints?** *(Yes / No)*
- **Time to solve R3:** *(fill)*
- **Observed hesitation / confusion:** *(fill)*

### Tester 2
- **Date / Tester ID:** *(fill)*
- **Completed R1 → R3 without hints?** *(Yes / No)*
- **Time to solve R3:** *(fill)*
- **Observed hesitation / confusion:** *(fill)*

### Tester 3
- **Date / Tester ID:** *(fill)*
- **Completed R1 → R3 without hints?** *(Yes / No)*
- **Time to solve R3:** *(fill)*
- **Observed hesitation / confusion:** *(fill)*

---

## 5. Captured Issues Log (For Tek Review at `LT-036`)

| Issue # | Tester | Room / Tide | Case ID | Severity (`Softlock` / `Blocker` / `Readability` / `Polish`) | Repro Steps | Expected vs. Observed | Recovery Possible? |
|---|---|---|---|---|---|---|---|
| 1 | | | | | | | |
| 2 | | | | | | | |
| 3 | | | | | | | |

---

## 6. `LT-036` Handoff Sign-Off

- [ ] At least **3 testers** observed on the integrated R1–R3 build (`LT-024`, `LT-042`).
- [ ] Every failure/confusion point recorded in Section 5 with commit hash and repro steps.
- [ ] Findings reviewed with **TEK CHANSETHA** (`LT-036`) before the Dec 18 Sprint 1 Review.
