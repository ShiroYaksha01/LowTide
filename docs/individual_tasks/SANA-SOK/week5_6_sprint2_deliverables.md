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

**Recorded evidence** — Implemented on branch `LT-059` and verified in `scenes/tests/diving_bell_traversal_test.tscn` on Godot `4.7.2.stable.official.ed1daf0bf` (**8/8 PASS**, 0 new errors, 0 warnings). See [docs/LT-059.md](../../LT-059.md).

### Action Items
- [x] **Connect `Ids.DIVING_BELL` to `scripts/player/player.gd`:** Added `has_diving_bell()`, `can_deep_dive()`, `max_surface_swim_depth` (`72.0 px`), `surface_buoyancy_speed` (`160.0 px/s`), and `diving_bell_swim_multiplier` (`1.2×`).
- [x] **Live pickup transition:** Verified `DivingBellPedestal` (`E`) immediately unlocks deep diving (`depth = 242.5 px`) and `DeepPassageBarrier` without reload, and `WorldState.new_game()` revokes it cleanly.
- [ ] **Open reviewed PR to `dev`:** Commit & push branch `LT-059` and open PR to `dev`.

---

## 4. LT-060: Prototype R6 Deep-Water Entrance Physics (3 h · `2026-12-30` · P1 · 2 SP)

**Depends on:** `LT-059`  
**Done when:** Underwater entrance route works in test scene.

**Recorded evidence** — Implemented on branch `LT-060` and verified in `scenes/tests/r6_entrance_prototype.tscn` on Godot `4.7.2.stable.official.ed1daf0bf` (**7/7 PASS**, 0 new errors, 0 warnings). See [docs/LT-060.md](../../LT-060.md).

### Action Items
- [x] **Build R6 entrance physics test scene:** Created `scenes/tests/r6_entrance_prototype.tscn` & `scripts/tests/r6_entrance_prototype.gd` with `TideController`, `ConduitPool`, `TideAnchor`, `DivingBellPedestal`, `R6Barrier` (`require_high_tide = true`), submerged shaft + conduit, `R6EntranceZone`, and `FromR6Spawn`.
- [x] **Verify departure & arrival physics:** Verified Bell + `HIGH` tide gating, smooth vertical dive (`y = 499.0`) → submerged conduit traversal (`x = 982.0`), and safe `R6 → R2` High-Tide return with direct route to `TideAnchor`.
- [ ] **Open reviewed PR to `dev`:** Commit & push branch `LT-060` and open PR to `dev`.

---

## Sprint 2 Git & Logging Workflow (`docs/team-working-agreement.md`)

Always branch each task cleanly (`LT-048` → `LT-049` → `LT-059` → `LT-060`):

- **Commit format:** `feat(LT-048): ...`, `feat(LT-049): ...`, `feat(LT-059): ...`, `feat(LT-060): ...`
- **PR target:** **`dev`**, using `.github/pull_request_template.md` with Godot 4.7.2 test steps and results.
- **Actual-hours log:** Record every completed session in `docs/individual_tasks/SOK-SANA.md` before Dev Freeze (Dec 31) and Sprint 2 Closeout (Jan 4).
