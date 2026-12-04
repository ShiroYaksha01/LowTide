# LowTide — Week 2 Deliverables (SOK SANA)

**Sprint:** Design / Reduced Prototype Gate (Week 2 / `2026-W49`: `2026-11-30` to `2026-12-04`)  
**Owner:** SOK SANA  
**Tasks Covered:** `LT-015` (5 h primary) + `LT-016` (2 h pairing) + `LT-014` (1 h gate) = **8 h engineering** (+ 0.5 h coordination = **8.5 h**, within the 9 h conservative ceiling)  
**Additional Review Duty:** Review `docs/STATE_MODEL.md` (`LT-007`) alongside TANG NAKRY

---

## 1. LT-015: Implement Movement Controller Foundation (5 h · `2026-11-30` · P0 · 3 SP)

**Depends on:** `LT-005`  
**Done when:** Reusable player movement controller with repeatable horizontal movement, jumps, and consistent collision in graybox.

### Current Prototype Audit (`LowTide/scripts/player/player.gd` & `scenes/player/player.tscn`)
Already present from the `prototype` branch:
- `CharacterBody2D` (`Player`, collision layer `6 / 32`, mask `1 + 4 / 9`) with `BodyShape` (`34×76`), `InteractionReach` (`92×74`), and `WaterProbe` (`2×2`).
- Horizontal movement (`run_speed = 250.0`, `sprint_speed = 400.0`), jump (`jump_speed = 520.0`), gravity (`1275.0`), `land` animation trigger, and basic `swim_speed = Vector2(180.0, 235.0)` inside `WaterProbe`.
- Interaction trigger (`player_interact` / `E`) calling `interact()` on overlapping `Area2D` targets.

### Week 2 Action Items for `LT-015`
- [ ] **Align interaction selection with `LT-007` (`docs/STATE_MODEL.md` §5):** Update `_begin_interaction()` in `scripts/player/player.gd` so it checks `can_interact()` (not only `has_method(&"interact")`) before selecting the nearest interactable.
- [ ] **Verify repeatable graybox movement & collision:** Test in a graybox scene (`scenes/tests/` or R2 graybox `LT-019`) that horizontal movement, sprint, jump height, ceiling bumps, and ledge landings behave consistently without snagging.
- [ ] **Check prototype vs. MVP boundaries:** Keep core movement (`run`, `jump`, `fall`, `land`, `interact`) independent of conditional combat (`slash_up`, `slash_down`, `pogo`) and unconfirmed crate mechanics (`STATE_MODEL.md` §12 O4).
- [ ] **Record test evidence:** Capture measured jump height/distance (so Tak Toek can validate `LT-019`/`LT-020` jump spacing) and Godot 4.7 test steps for the PR.
- [ ] **Open reviewed PR to `dev`:** Branch from `dev` (`feature/LT-015-movement-controller`) and request review from **TANG NAKRY** (player backup).

---

## 2. LT-016: Tide Prototype Pairing & Backup Verification (2 h Secondary · `2026-12-01` to `2026-12-04`)

**Goal:** Meet the **Dec 4 Tide Backup** gate requirement with TANG NAKRY.

### Required Evidence by Dec 4
- [ ] **Run the prototype independently:** Pull Nakry's `LT-016` tide prototype from `dev` and run the test room locally in Godot 4.7.
- [ ] **Explain the state contract (`LT-007`):** Walk through how `WorldState.tide` (`LOW` / `HIGH`), `TideController.request_toggle()`, `tide_blockers` (`can_change_tide()`), and spawn `entry_tide` interact.
- [ ] **Reproduce a collision defect:** Trigger and document a tide-switching collision issue (e.g., player trapped or overlapping solid geometry during a Low ↔ High transition).
- [ ] **Implement & verify a small fix:** Apply a targeted fix (or safety guard) in a branch/PR and get **TANG NAKRY** to verify the evidence.

---

## 3. LT-007 Review: State Model & Interaction Interfaces (`docs/STATE_MODEL.md`)

SOK SANA and TANG NAKRY are the named reviewers for `LT-007` (`docs/STATE_MODEL.md` §12).

- [ ] Review **§5 Interactable interface** (`can_interact()` + zero-arg `interact()` on physics layer 3).
- [ ] Review **§7 Deep-water barrier** (owned by SOK SANA, reads `diving_bell` ability).
- [ ] Review **§8 Transitions & recovery** (input lock, zero velocity on spawn, `entry_tide` reset).
- [ ] Confirm open items **O1–O5** affecting movement/swim/crates and record your review sign-off.

---

## 4. LT-014: Design Review & Decision Gate (1 h Secondary · `2026-12-04`)

**Goal:** Prepare gameplay evidence and forecast for the Dec 4 Sprint 0 go/no-go gate.

- [ ] **Log actual hours first:** Update `docs/individual_tasks/SOK-SANA.md` with verified session records for `2026-W48` (`LT-010`, `LT-011`) and `2026-W49` (`LT-015`, `LT-016`, `LT-014`).
- [ ] **Prepare Sprint 1 gameplay forecast:** Review `2026-W50` (`12.5 h`) and `2026-W51` (`19.5 h` full / `9.5 h` core) against the 9 h/week conservative ceiling — flag that conditional tasks (`LT-043`, `LT-022`) must stay deferred unless capacity is confirmed.
- [ ] **Present Dec 4 gate proof:** Demonstrate `LT-015` movement in graybox + `LT-016` independent tide prototype fix verified by Nakry.

---

## Git & Logging Workflow (`docs/team-working-agreement.md`)

When implementing code or updating docs for Week 2, branch from **`dev`** (not `sana` or `main`):

```powershell
git switch dev
git pull --ff-only origin dev
git switch -c feature/LT-015-movement-controller
```

- Commit format: `feat(LT-015): ...` or `docs(LT-015): ...`
- PR target: **`dev`**, using `.github/pull_request_template.md`, reviewed by **TANG NAKRY**.
- Log all work sessions in `docs/individual_tasks/SOK-SANA.md`.
