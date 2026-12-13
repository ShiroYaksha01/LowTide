# LowTide — Weeks 5–6 Deliverables (SOK SANA)

**Sprint:** Sprint 2 (Weeks 5–6 / `2026-W52`–`2027-W01`: `2026-12-21` to `2027-01-04` · Dev ends Dec 31, Closeout Jan 4)  
**Owner:** SOK SANA  
**Tasks Covered:** `LT-048` (6 h, P0) + `LT-049` (3 h, P0) + `LT-059` (6 h, P0) + `LT-060` (3 h, P1) = **18 h engineering** (9 h/week average across 2 weeks)  
**Focus:** Underwater traversal, Diving Bell deep-water access gating, and R6 deep-water entrance physics.

---

## 1. LT-048: Implement Basic Underwater Movement (6 h · `2026-12-21` · P0 · 8 SP)

**Depends on:** `LT-026`, `LT-027`  
**Done when:** Stable deep-water movement in test chamber.

**Recorded evidence** — Implemented on branch `LT-048` and verified in `scenes/tests/underwater_movement_test.tscn` on Godot `4.7.2.stable.official.ed1daf0bf` (**10/10 PASS**, 0 new errors, 0 warnings).

### Action Items
- [x] **Smooth underwater physics (`scripts/player/player.gd`):** Added `@export var swim_accel := 900.0`, `swim_drag := 650.0`, `swim_exit_boost := 340.0`, `is_underwater()`, and `get_water_depth()` while preserving `swim_speed := Vector2(180.0, 235.0)`.
- [x] **Build deep-water test chamber:** Created `scenes/tests/underwater_movement_test.tscn` & `scripts/tests/underwater_movement_test.gd` (`360 px` deep pool, dry decks, submerged ceiling, submerged wall pillar).
- [x] **Verify in Godot 4.7.2:** Verified water entry damping (`speed = 0.0`, no tunneling), normalized diagonal movement (`209.3 <= 235.0`), drag settling (`0.00`), submerged ceiling/wall collision, and clean surface breach onto dry `RightDeck`.
- [ ] **Open reviewed PR to `dev`:** Commit & push branch `LT-048` and open PR to `dev`.

---

## 2. LT-049: Implement Diving Bell Water Access Checks (3 h · `2026-12-22` · P0 · 2 SP)

**Depends on:** `LT-048`, `LT-017`  
**Done when:** Deep-water entry respects ability flag.

**Recorded evidence** — Implemented on branch `LT-049` and verified in `scenes/tests/deep_water_access_test.tscn` on Godot `4.7.2.stable.official.ed1daf0bf` (**9/9 PASS**, 0 new errors, 0 warnings). See [docs/LT-049.md](../../LT-049.md).

### Action Items
- [x] **Create `DeepWaterBarrier` (`docs/STATE_MODEL.md` §7):** Added reusable `scenes/world/deep_water_barrier.tscn` + `scripts/world/deep_water_barrier.gd` reading `WorldState.has_ability(Ids.DIVING_BELL)` and reacting to `ability_gained`, `tide_changed`, and `state_reset`.
- [x] **Block deep-water entry before pickup:** Blocks diving past barrier (`y = 320.0`) with clear `Need Diving Bell` visual cue while unowned.
- [x] **Allow entry once owned:** Unlocks live on `DivingBellPedestal` pickup (`access_changed(true)`), supports optional `require_high_tide`, and re-locks on `WorldState.new_game()`.
- [ ] **Open reviewed PR to `dev`:** Commit & push branch `LT-049` and open PR to `dev`.

---

## 3. LT-059: Connect Diving Bell to Underwater Movement (6 h · `2026-12-28` · P0 · 5 SP)

**Depends on:** `LT-048`, `LT-049`  
**Done when:** Pickup changes underwater traversal as designed.

### Action Items
- [ ] **Connect `Ids.DIVING_BELL` to `scripts/player/player.gd`:** Gate deep-dive traversal behavior on `WorldState.has_ability(Ids.DIVING_BELL)`:
  - Without Diving Bell: surface-only swimming / depth cap so the player cannot dive into deep conduits (`R6`).
  - With Diving Bell: full deep-water diving, stable underwater control, and unobstructed submerged traversal.
- [ ] **Live pickup transition:** Verify collecting `DivingBellPedestal` (`WorldState.gain_ability(Ids.DIVING_BELL)`) immediately enables deep-dive movement without requiring a room reload, and persists across room transitions/respawns (`LT-018`).
- [ ] **Verify in Godot 4.7.2 & PR:** Test before pickup, immediately after pickup, and after `WorldState.new_game()` in Godot 4.7.2; commit on branch `LT-059` and open PR to `dev`.

---

## 4. LT-060: Prototype R6 Deep-Water Entrance Physics (3 h · `2026-12-30` · P1 · 2 SP)

**Depends on:** `LT-059`  
**Done when:** Underwater entrance route works in test scene.

### Action Items
- [ ] **Build R6 entrance physics test scene:** Prototype the `R2 → R6` submerged entrance chute and `R6 → R2` safe High-Tide return landing (`docs/GDD.md` §10 & `docs/LT-018.md` §7).
- [ ] **Verify departure & arrival physics:**
  - `R2 → R6` requires `WorldState.has_ability(Ids.DIVING_BELL)` **and** `WorldState.tide == GameTypes.Tide.HIGH`.
  - Swimming through the underwater entrance route reaches the transition cleanly without snagging on conduit corners.
  - Returning `R6 → R2` arrives at a safe High-Tide landing with no repeated Bell/tide departure block and clear access to the hub & Tide Anchor.
- [ ] **Verify in Godot 4.7.2 & PR:** Run automated entrance & return traversal checks in Godot 4.7.2, commit on branch `LT-060`, and open PR to `dev`.

---

## Sprint 2 Git & Logging Workflow (`docs/team-working-agreement.md`)

Always branch each task cleanly (`LT-048` → `LT-049` → `LT-059` → `LT-060`):

- **Commit format:** `feat(LT-048): ...`, `feat(LT-049): ...`, `feat(LT-059): ...`, `feat(LT-060): ...`
- **PR target:** **`dev`**, using `.github/pull_request_template.md` with Godot 4.7.2 test steps and results.
- **Actual-hours log:** Record every completed session in `docs/individual_tasks/SOK-SANA.md` before Dev Freeze (Dec 31) and Sprint 2 Closeout (Jan 4).
