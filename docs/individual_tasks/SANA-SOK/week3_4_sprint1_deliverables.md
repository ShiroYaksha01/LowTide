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

### Action Items
- [x] **Sync with latest `dev`:** Branched `LT-026` from `origin/dev` (`5f2c944`).
- [x] **Verify tile & ledge collision:** Added coyote time (`0.1 s`), jump buffer (`0.1 s`), `max_fall_speed` (`900.0 px/s`), and `floor_snap_length = 6.0` / `floor_constant_speed = true` in `scripts/player/player.gd` & `scenes/player/player.tscn`.
- [x] **Measure & share movement metrics:** Verified in `scenes/tests/movement_tile_test.tscn` (`TileMapLayer`, `32×32` tiles) — `run_speed = 250 px/s`, `sprint_speed = 400 px/s`, repeatable jump rise `110.49 px` (3/3 identical), landing error `0.017 px`, clean ceiling/wall/64px-ledge/high-fall collision.
- [x] **Check `LT-013` movement cases:** Automated 12/12 PASS in Godot `4.7.2.stable.official.ed1daf0bf` (0 errors, 0 warnings) + startup smoke test PASS on `component_test.tscn`.
- [ ] **Open reviewed PR to `dev`:** Open PR for branch `LT-026` to `dev` and request review from **TANG NAKRY**.

---

## 2. LT-032: Create Functional Placeholder Tiles and Props (5 h · `2026-12-09` · P1 · 3 SP)

**Depends on:** `LT-010`  
**Done when:** Readable collision and interactive prop placeholders using basic contrast and licensed/primitive assets (minimum readability without a standalone style guide).

### Action Items
- [x] **Confirm asset licenses (`LT-010`):** Created original primitive `32×32` pixel-art tileset atlas (`assets/tiles/placeholder_tiles.png`, `Nearest` filtering) and primitive polygon/line prop scenes.
- [x] **Build readable terrain tileset:** Created `resources/placeholder_tileset.tres` with Layer 1 (`Terrain`) solid ground top/fill, one-way platform/catwalk, reinforced wall/pillar, coral hazard strip, and recessed background brick.
- [x] **Build interactive prop placeholders:** Created Layer 3 `Interactable` props (`scenes/props/checkpoint_lamp.tscn`, `puzzle_switch.tscn`, `diving_bell_pedestal.tscn`) and Layer 1 `placeholder_gate.tscn` aligned with `docs/STATE_MODEL.md` §5.
- [x] **Verify readability in graybox:** Verified 13/13 PASS in `scenes/tests/placeholder_props_test.tscn` in Godot `4.7.2.stable.official.ed1daf0bf` (0 errors, 0 warnings).
- [ ] **Open reviewed PR to `dev`:** Open PR for branch `LT-032` to `dev` and request review from **TAK TOEK** / **TEK CHANSETHA**.

---

## 3. LT-038: Add Tide-Switch Collision and Softlock Guards (4 h · `2026-12-15` · P0 · 5 SP)

**Depends on:** `LT-027`, `LT-037`  
**Done when:** Changing tide cannot permanently trap player.

### Action Items
- [x] **Implement overlap/crush refusal:** Added `TideBlocker` (`scripts/world/tide_blocker.gd`, `scenes/world/tide_blocker.tscn`) and updated `scripts/tests/tide_test_controller.gd` to query group `tide_blockers` via `can_change_tide(target)` before changing `WorldState.tide`.
- [x] **Safe refusal behavior:** Added `signal change_refused(target: GameTypes.Tide)` on the tide controller; unsafe toggles leave `WorldState.tide`, water, and collision unchanged and allow retry once clear.
- [x] **Rider & edge safety:** Registered `TideRaft` (`scripts/world/tide_raft.gd`) in `tide_blockers` with physics shape queries blocking underside player overlap on lowering and rider ceiling-crush on rising.
- [x] **Verify `LT-013` case `S-01`:** Verified 14/14 PASS in `scenes/tests/tide_softlock_test.tscn` in Godot `4.7.2.stable.official.ed1daf0bf` (0 errors, 0 warnings).
- [ ] **Open reviewed PR to `dev`:** Commit & push branch `LT-038`, open PR to `dev`, and request review from **TANG NAKRY** (tide lead).

---

## 4. LT-034: Run R3 Tutorial Playtest and Capture Issues (4 h · `2026-12-17` · P1 · 3 SP · *Transferred from Tek*)

**Depends on:** `LT-024`, `LT-042`  
**Done when:** At least 3 testers observed and problems documented; Tek reviews findings at `LT-036`.

### Action Items
- [x] **Prepare test build & checklist:** Created `docs/individual_tasks/SANA-SOK/LT-034_r3_playtest_report.md` pre-filled with `docs/LT-013.md` cases `R12-01`, `R12-02`, `R3-01`–`R3-03`, `T-01`–`T-04`, and `S-01` (ready once `LT-024`/`LT-042` merge into `dev`).
- [ ] **Observe at least 3 testers:** Run independent playtest sessions without coaching; note where testers hesitate, miss jumps, misread tide/lever state, or trigger collision/softlock bugs.
- [ ] **Document structured findings:** Record tester ID, build/commit hash, starting room and tide, reproduction steps, expected vs. observed result, severity, and recovery status in `LT-034_r3_playtest_report.md`.
- [ ] **Handoff to Tek (`LT-036`):** Review findings with **TEK CHANSETHA** before the Dec 18 Sprint 1 review.

---

## 5. Conditional Tasks (Hold Until Scope & Capacity Approval)

Do **not** start these unless **TEK CHANSETHA** and the team confirm scope approval and spare capacity within the 9 h/week conservative ceiling:

- **LT-043 (`2026-12-14` · P2 · 6 h · 3 SP · *Depends on:* `LT-032`, `LT-030`):** Integrate R1–R3 early visuals. *Done when:* Gameplay geometry remains readable with art.
- **LT-022 (`2026-12-16` · P2 · 4 h · 2 SP · *Depends on:* `LT-011`):** Define sound/UI feedback requirements (extended audiovisual spec for tide, switch, checkpoint, health, ending). *Note:* Minimum required cues remain covered under `LT-033` even if `LT-022` stays deferred.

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
