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
- [ ] **Sync with latest `dev`:** Branch from `origin/dev` (`feature/LT-026-player-movement-collision`) so `scripts/player/player.gd` includes the `LT-015` interaction targeting fix and latest physics/attack updates.
- [ ] **Verify tile & ledge collision:** Test horizontal movement, sprint, jump, fall, landing, ceiling bumps, wall slides, and tile seams in graybox/TileMap geometry (no snagging on tile edges or jittering on landing).
- [ ] **Measure & share movement metrics:** Record exact run/sprint speed, jump height (~110.4 px observed in `LT-014`), horizontal jump distance, and ceiling clearance so **TAK TOEK** can validate R1–R3 platform spacing (`LT-019`/`LT-020`).
- [ ] **Check `LT-013` movement cases:** Confirm `R12-01` (repeatable tutorial and R2 bridge jumps with safe lower-floor recovery) and clean landing recovery without velocity carry-over.
- [ ] **Godot 4.7 runtime validation & PR:** Run startup smoke test and movement acceptance checks in Godot 4.7.2, record steps/results in the PR to `dev`, and request review from **TANG NAKRY**.

---

## 2. LT-032: Create Functional Placeholder Tiles and Props (5 h · `2026-12-09` · P1 · 3 SP)

**Depends on:** `LT-010`  
**Done when:** Readable collision and interactive prop placeholders using basic contrast and licensed/primitive assets (minimum readability without a standalone style guide).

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
- [ ] **Open reviewed PR to `dev`:** Branch `feature/LT-032-placeholder-tiles-props`, include screenshots/test notes, and request review from **TAK TOEK** / **TEK CHANSETHA**.

---

## 3. LT-038: Add Tide-Switch Collision and Softlock Guards (4 h · `2026-12-15` · P0 · 5 SP)

**Depends on:** `LT-027`, `LT-037`  
**Done when:** Changing tide cannot permanently trap player.

### Action Items
- [ ] **Implement overlap/crush refusal:** Before committing a Low ↔ High tide transition, check `tide_blockers` / `can_change_tide()` (from `docs/STATE_MODEL.md`) to ensure the player will not overlap newly enabled solid geometry, moving platforms, or ceilings.
- [ ] **Safe refusal behavior:** When a switch is unsafe, refuse the tide change, keep tide state, collision, water level, and flags unchanged, and trigger clear refusal feedback so the player can step to a safe spot and retry.
- [ ] **Rider & edge safety:** Verify reachable rider and edge positions on rising/lowering platforms (e.g., R3 log / `tide_raft` and R4 crate) carry the player cleanly without clipping into walls or floors.
- [ ] **Verify `LT-013` case `S-01`:** Test every implemented Tide Anchor in both directions under normal and rapid repeat `E` input; confirm water, platforms, prompts, and collision always settle to the same tide.
- [ ] **Open reviewed PR to `dev`:** Branch `feature/LT-038-tide-softlock-guards`, attach Godot 4.7.2 test evidence for `S-01`, and request review from **TANG NAKRY** (tide lead).

---

## 4. LT-034: Run R3 Tutorial Playtest and Capture Issues (4 h · `2026-12-17` · P1 · 3 SP · *Transferred from Tek*)

**Depends on:** `LT-024`, `LT-042`  
**Done when:** At least 3 testers observed and problems documented; Tek reviews findings at `LT-036`.

### Action Items
- [ ] **Prepare test build & checklist:** Use the integrated R1–R3 build from `LT-024`/`LT-042` and follow `docs/LT-013.md` cases `R12-01`, `R12-02`, `R3-01`, `R3-02`, `R3-03`, and `T-01`–`T-04`.
- [ ] **Observe at least 3 testers:** Run independent playtest sessions without coaching; note where testers hesitate, miss jumps, misread tide/lever state, or trigger collision/softlock bugs.
- [ ] **Document structured findings:** For every issue, record tester ID, build/commit hash, starting room and tide, reproduction steps, expected vs. observed result, severity (blocker/softlock vs. readability), and whether recovery works.
- [ ] **Handoff to Tek (`LT-036`):** Save the playtest report in `docs/` (or linked PR) and review findings with **TEK CHANSETHA** before the Dec 18 Sprint 1 review.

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
