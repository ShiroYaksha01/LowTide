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

**Recorded evidence** — [PR #28](https://github.com/ShiroYaksha01/LowTide/pull/28) merged into `dev`. Its merge record reports a Godot 4.7.2 startup pass and 16 passing movement assertions. Sana’s earlier branch notes record a run speed of 250 px/s, a sprint speed of 400 px/s, a repeatable 110.49 px jump rise, and a landing error of 0.017 px.

### Action Items
- [x] Branched `LT-026` from `origin/dev` (`5f2c944`).
- [ ] **Verify tile & ledge collision:** Test horizontal movement, sprint, jump, fall, landing, ceiling bumps, wall slides, and tile seams in graybox/TileMap geometry (no snagging on tile edges or jittering on landing).
- [ ] **Measure & share movement metrics:** Record exact run/sprint speed, jump height (~110.4 px observed in `LT-014`), horizontal jump distance, and ceiling clearance so **TAK TOEK** can validate R1–R3 platform spacing (`LT-019`/`LT-020`).
- [ ] **Check `LT-013` movement cases:** Confirm `R12-01` (repeatable tutorial and R2 bridge jumps with safe lower-floor recovery) and clean landing recovery without velocity carry-over.
- [x] Godot 4.7.2 startup and movement checks recorded for the merged PR.

---

## 2. LT-032: Create Functional Placeholder Tiles and Props (5 h · `2026-12-09` · P1 · 3 SP)

**Depends on:** `LT-010`  
**Done when:** Readable collision and interactive prop placeholders using basic contrast and licensed/primitive assets (minimum readability without a standalone style guide).

**Recorded evidence** — [PR #29](https://github.com/ShiroYaksha01/LowTide/pull/29) is open with the 32×32 placeholder tileset and prop scenes. Sana’s branch notes report 13 passing checks in `placeholder_props_test.tscn` on Godot 4.7.2.

### Action Items
- [ ] **Confirm asset licenses (`LT-010`):** Use only verified team-original, `CC0`, or `CC-BY 4.0` assets (pixel-art `Nearest` filtering, `16×16` or `32×32` grid alignment with the `64×64` player sprite).
- [ ] **Build readable terrain tileset:** Create a functional Godot `TileSet` with distinct visual contrast for solid ground, walls, platforms, and hazard/water boundaries on Layer 1 (`Terrain`).
- [ ] **Build interactive prop placeholders:** Provide clean, high-contrast placeholders for core MVP objects on Layer 3 (`Interactables`) and Layer 5 (`Water`):
  - Tide Anchor / lever (Low vs. High visual state)
  - Release lever (R3) & puzzle switches (R4 / R7)
  - Checkpoint lamp (unlit vs. lit)
  - Diving Bell pedestal (R5) & blocked/open gate markers
  - Water overlay with clear surface waterline
- [ ] **Verify readability in graybox:** Load placeholders into a test/graybox room in Godot 4.7.2 and confirm foreground collision, interactables, and waterlines are immediately distinguishable from the backdrop.
- [ ] Attach screenshots and test notes to PR #29 and request review from **TAK TOEK** / **TEK CHANSETHA**.

---

## 3. LT-038: Add Tide-Switch Collision and Softlock Guards (4 h · `2026-12-15` · P0 · 5 SP)

**Depends on:** `LT-027`, `LT-037`  
**Done when:** Changing tide cannot permanently trap player.

**Recorded evidence** — [PR #31](https://github.com/ShiroYaksha01/LowTide/pull/31) is open with the same tide-guard commit (`870023e`) included in PR #30. Sana’s branch notes report 14 passing checks in `tide_softlock_test.tscn` on Godot 4.7.2, including blocking underside overlap on descent and ceiling crush on ascent.

### Action Items
- [ ] **Implement overlap/crush refusal:** Before committing a Low ↔ High tide transition, check `tide_blockers` / `can_change_tide()` (from `docs/STATE_MODEL.md`) to ensure the player will not overlap newly enabled solid geometry, moving platforms, or ceilings.
- [ ] **Safe refusal behavior:** When a switch is unsafe, refuse the tide change, keep tide state, collision, water level, and flags unchanged, and trigger clear refusal feedback so the player can step to a safe spot and retry.
- [ ] **Rider & edge safety:** Verify reachable rider and edge positions on rising/lowering platforms (e.g., R3 log / `tide_raft` and R4 crate) carry the player cleanly without clipping into walls or floors.
- [ ] **Verify `LT-013` case `S-01`:** Test every implemented Tide Anchor in both directions under normal and rapid repeat `E` input; confirm water, platforms, prompts, and collision always settle to the same tide.
- [ ] Attach Godot 4.7.2 test evidence for `S-01` to PR #31 and request review from **TANG NAKRY** (tide lead).

---

## 4. LT-034: Run R3 Tutorial Playtest and Capture Issues (4 h · `2026-12-17` · P1 · 3 SP · *Transferred from Tek*)

- **Planning** — Sprint 1 · P1 · 4 h primary effort · Provisional forecast, re-estimate after Dec 4.
- **Predecessors** — [LT-024 observation checklist](../../LT-024.md) is available on `dev`. LT-042 must provide the integrated R1–R3 build.
- **Acceptance criteria** — Sana organizes the sessions and records evidence and issues from at least three observed testers. Tek reviews the findings at LT-036.

[The project plan](../../../plan.md) tracks routine coordination (22.5 h total), future unestimated reviews, and weekend promotions.

### Action Items
- [x] Prepare the [LT-034 playtest report](LT-034_r3_playtest_report.md) with cases `R12-01`, `R12-02`, `R3-01`–`R3-03`, `T-01`–`T-04`, and `S-01`.
- [ ] Record the integrated LT-042 build or commit and confirm readiness using LT-024.
- [ ] Observe at least three testers on the integrated build. Record the unassisted first run and debrief before the directed checks. Capture hesitation, missed jumps, misread cues, collision issues, and softlocks.
- [ ] Record each issue in the playtest report with tester code, build or commit, starting room and tide, steps, expected and observed behavior, severity, and whether recovery worked.
- [ ] Review the findings with **TEK CHANSETHA** at LT-036 before the Dec 18 Sprint 1 review.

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
