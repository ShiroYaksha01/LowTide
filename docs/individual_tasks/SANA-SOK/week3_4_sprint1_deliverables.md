# LowTide — Weeks 3–4 Deliverables (SOK SANA)

**Sprint:** Sprint 1 (Weeks 3–4 / `2026-W50`–`2026-W51`: `2026-12-07` to `2026-12-21` · Review Dec 18, Closeout Dec 21)  
**Owner:** SOK SANA  
**Core Tasks Covered:** `LT-026` (5 h, P0) + `LT-032` (5 h, P1) + `LT-038` (4 h, P0) + `LT-034` (4 h, P1) = **18 h core engineering** (9 h/week average across 2 weeks)  
**Conditional Tasks (Deferred unless approved):** `LT-043` (6 h, P2) + `LT-022` (4 h, P2) = **10 h conditional**  
**Gate Notice (`docs/LT-014.md`):** Sprint 1 starts under a **NO-GO** hold until Sprint 0 gate prerequisites are closed (log actuals in `docs/individual_tasks/SOK-SANA.md`, record `LT-015` graybox movement metrics for Toek, and complete the `LT-016` independent tide fix verified by Nakry).

---

## 1. LT-026: Finish Player Movement and Collision (5 h · `2026-12-07` · P0 · 3 SP)

**Depends on:** `LT-015`  
**Done when:** Player reliably moves, jumps, and lands on tiles.

**Recorded evidence** — [PR #28](https://github.com/ShiroYaksha01/LowTide/pull/28) merged into `dev` (`d2bd860`, including review fix `066850a`). Godot `4.7.2` startup smoke test passed and `scenes/tests/movement_tile_test.tscn` passed **17/17** assertions (run speed `250 px/s`, sprint speed `400 px/s`, repeatable `110.49 px` jump rise, `0.017 px` landing error, coyote/jump-buffer zero-assist checks, and standalone headless exit code).

### Action Items
- [x] Branched `LT-026` from `origin/dev` (`5f2c944`).
- [x] **Verify tile & ledge collision:** Verified horizontal movement, sprint, jump, fall, landing, ceiling bumps, wall slides, and 32px tile seams in `scenes/tests/movement_tile_test.tscn`.
- [x] **Measure & share movement metrics:** Recorded run/sprint speed (`250`/`400 px/s`), jump rise (`110.49 px`), landing accuracy (`0.017 px`), ceiling clearance, and 64px ledge step-up.
- [x] **Check `LT-013` movement cases:** Verified repeatable jumps, coyote time, jump buffer, zero-assist grounded jumps, and fall speed cap (`900 px/s`).
- [x] Godot 4.7.2 startup and movement checks recorded and merged via PR #28.

---

## 2. LT-032: Create Functional Placeholder Tiles and Props (5 h · `2026-12-09` · P1 · 3 SP)

**Depends on:** `LT-010`  
**Done when:** Readable collision and interactive prop placeholders using basic contrast and licensed/primitive assets (minimum readability without a standalone style guide).

**Recorded evidence** — [PR #29](https://github.com/ShiroYaksha01/LowTide/pull/29) merged into `dev` (`3ac3cc2`, including review fix `7eb3b4e`) with the `32×32` placeholder tileset, touch-activated `CheckpointLamp` (`LT-018`), `PuzzleSwitch`, `DivingBellPedestal`, `PlaceholderGate`, showcase `SpikeHazard`, and visible `TidePool`/`TideAnchor` waterline. `placeholder_props_test.tscn` passed **16/16** checks on Godot `4.7.2`.

### Action Items
- [x] **Confirm asset licenses (`LT-010`):** Created original `32×32` primitive tileset (`assets/tiles/placeholder_tiles.png`, `Nearest` filtering) and primitive polygon/line prop scenes.
- [x] **Build readable terrain tileset:** Built `resources/placeholder_tileset.tres` on Layer 1 (`Terrain`) with solid ground, one-way platform, wall/pillar, hazard strip, and background trim tiles.
- [x] **Build interactive prop placeholders:** Built `CheckpointLamp` (touch-activated), `PuzzleSwitch`, `DivingBellPedestal`, `PlaceholderGate`, and wired `SpikeHazard` + `TidePool`/`TideAnchor` in the showcase.
- [x] **Verify readability in graybox:** Verified 16/16 PASS in `scenes/tests/placeholder_props_test.tscn` on Godot `4.7.2` inside the default `1152×648` viewport.
- [x] Merged into `dev` via PR #29 (`3ac3cc2`).

---

## 3. LT-038: Add Tide-Switch Collision and Softlock Guards (4 h · `2026-12-15` · P0 · 5 SP)

**Depends on:** `LT-027`, `LT-037`  
**Done when:** Changing tide cannot permanently trap player.

**Recorded evidence** — Merged into `dev` via [PR #30](https://github.com/ShiroYaksha01/LowTide/pull/30) (`b9441fd`, commit `870023e`). `tide_softlock_test.tscn` passed **14/14** checks on Godot `4.7.2`, verifying `TideBlocker` refusal, `change_refused` signal, mid-transition lockout, and `TideRaft` underside-overlap and ceiling-crush guards.

### Action Items
- [x] **Implement overlap/crush refusal:** Added `TideBlocker` (`scripts/world/tide_blocker.gd`, `scenes/world/tide_blocker.tscn`) and `tide_blockers` group queries in `scripts/tests/tide_test_controller.gd`.
- [x] **Safe refusal behavior:** Added `change_refused` signal so unsafe transitions preserve tide state, collision, water level, and flags.
- [x] **Rider & edge safety:** Added `PhysicsShapeQueryParameters2D` underside-overlap and ceiling-crush refusal checks to `scripts/world/tide_raft.gd`.
- [x] **Verify `LT-013` case `S-01`:** Verified 14/14 PASS in `scenes/tests/tide_softlock_test.tscn` and re-verified on integrated R3 `FloatingLog` (`4d2367b`).
- [x] Merged into `dev` (`b9441fd`).

---

## 4. LT-034: Run R3 Tutorial Playtest and Capture Issues (4 h · `2026-12-17` · P1 · 3 SP · *Transferred from Tek*)

- **Planning** — Sprint 1 · P1 · 4 h primary effort · Provisional forecast, re-estimate after Dec 4.
- **Predecessors** — [LT-024 observation checklist](../../LT-024.md) and **LT-042** ([PR #45](https://github.com/ShiroYaksha01/LowTide/pull/45), `13146a1`) are both merged on `dev` (`4d2367b`).
- **Acceptance criteria** — Sana organizes the sessions and records evidence and issues from at least three observed testers. Tek reviews the findings at LT-036.

[The project plan](../../../plan.md) tracks routine coordination (22.5 h total), future unestimated reviews, and weekend promotions.

### Action Items
- [x] Prepare the [LT-034 playtest report](LT-034_r3_playtest_report.md) with cases `R12-01`, `R12-02`, `R3-01`–`R3-03`, `T-01`–`T-04`, and `S-01`.
- [x] Record the integrated LT-042 build (`4d2367b`) and run automated Godot `4.7.2` pre-checks (captured 3 real build/spec issues: missing `game_helper.gd` autoload, `run/main_scene` still on `component_test.tscn`, and R3 handle/socket vs. GDD lever mismatch).
- [ ] Observe at least three human testers on the integrated build. Record the unassisted first run and debrief before the directed checks.
- [ ] Record each human tester session and issue in [LT-034_r3_playtest_report.md](LT-034_r3_playtest_report.md).
- [ ] Review the findings with **TEK CHANSETHA** at LT-036 before the Dec 18 Sprint 1 review.

---

## 5. Conditional Tasks (`LT-022` & `LT-043`)

- [x] **LT-022 (`2026-12-16` · P2 · 4 h · 2 SP · *Depends on:* `LT-011`):** Merged into `dev` via [PR #44](https://github.com/ShiroYaksha01/LowTide/pull/44) (`4ae6d63`, [docs/LT-022.md](../../LT-022.md)).
- [x] **LT-043 (`2026-12-14` · P2 · 6 h · 3 SP · *Depends on:* `LT-032`, `LT-030`):** Implemented and verified in Godot `4.7.2` on branch `LT-043` (`scripts/world/room_atmosphere.gd`, upgraded solid-stone vs. one-way-timber `scenes/components/graybox_platform.tscn`, and `EarlyVisuals` layers in `r1_shallows_tutorial.tscn`, `r2_shallows_hub.tscn`, and `r3_flooded_street.tscn` with all gameplay geometry intact).
- [x] Commit, push, and open PR for branch `LT-043` to `dev` once approved.

---

## Sprint 1 Git & Logging Workflow (`docs/team-working-agreement.md`)

Always branch each task from the latest **`dev`**:

```powershell
git switch dev
git pull --ff-only origin dev
git switch -c feature/LT-026-player-movement-collision
```

- **Commit format:** `feat(LT-026): ...`, `fix(LT-038): ...`, or `docs(LT-034): ...`
- **PR target:** **`dev`**, using `.github/pull_request_template.md` with Godot 4.7.2 test steps and results.
- **Actual-hours log:** Record every completed session in `docs/individual_tasks/SOK-SANA.md` before the Dec 18 review and Dec 21 closeout.
