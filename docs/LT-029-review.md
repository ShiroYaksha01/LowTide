# LT-029 review and test record

## Follow-up on `b6cece6`

Verified PR #41 head `b6cece68036f6bf36895741d77dacc1683dce6b9` on `2026-12-12T15:00:49+07:00` with Godot 4.7.2. The P2 finding from the initial review is resolved. The service now resolves the requested spawn ID again after destination initialization and cancels if it no longer identifies the original marker. [Fix commit](https://github.com/ShiroYaksha01/LowTide/commit/b6cece68036f6bf36895741d77dacc1683dce6b9)

| Check | Result | Evidence |
| --- | --- | --- |
| Renamed-spawn rollback | Pass | The independent reproduction started at High Tide and targeted a Low Tide spawn. Renaming the spawn during destination initialization emitted a cancellation without a completion and restored the original room at High Tide. The updated PR suite also verified that movement resumed. |
| Room transitions and WorldState | Pass | All 43 transition checks passed on the PR head and on a test tree combining it with `dev` at `934381b68d0ca5c9d73f5e774ef7532a7f9f6d22`. All 100 WorldState checks passed on the PR head. |
| Main scene and fixture demo startup | Pass | The configured `component_test.tscn` started through Godot MCP with no errors or warnings. The headless transition demo exited 0. |
| Independent Windows startup | Pass | Rebuilt the Windows x86-64 executable from `b6cece6`. It opened a responsive `LoWTide` window on the RTX 3050 review machine, then exited 0. The startup log was clean. SHA-256 `02E521ECB7468A878CE008FD40F239B15E6E6652D10ADABFD781E5BCA194B723`. |

The Docker daemon was unavailable, so the headless checks used the configured Windows Godot executable. The headless commands emitted the same root certificate store diagnostic as the initial review. Local evidence is saved in `.godot/LT-029-b6cece6-named-spawn-repro.log`, `.godot/LT-029-b6cece6-room_transition_test.log`, and `.godot/LT-029-windows-b6cece6/windows-startup-evidence.json`.

## Initial review on `99f7cba`

Reviewed on December 12, 2026 (UTC+07:00). PR #41 head `99f7cba0442f9cd0b48e657ea3854fdb69d288cb` was tested with Godot `4.7.2.stable.official.ed1daf0bf`. The room-transition suite was also run on a test tree combining the PR with `dev` at `cb2456fd721225a6f4d514f0329cb5b7e8dba378`. [PR #41](https://github.com/ShiroYaksha01/LowTide/pull/41) · [LT-018 contract](https://github.com/ShiroYaksha01/LowTide/blob/99f7cba0442f9cd0b48e657ea3854fdb69d288cb/docs/LT-018.md)

## Results

| Check | Result | Evidence |
| --- | --- | --- |
| Named room handoffs | Pass in fixtures | 40 of 40 checks passed on both the PR head and the combined test tree. Fixture R3 → R4 landed at `from_r3` at Low Tide, and R4 → R3 landed at `from_r4` at High Tide. The suite verified tide before `_ready()`, zero arrival velocity, restored movement and jump, exit re-entry, rejection and cancellation, same-room reload, and retention of flags, ability, and checkpoint. |
| WorldState regression | Pass | 100 of 100 checks passed on the PR head. |
| Configured main scene | Pass | Godot MCP started `scenes/tests/component_test.tscn` using D3D12 Forward+ and returned no startup errors or warnings. The separate transition demo also started in a headless smoke run. |
| Windows x86-64 release build and independent startup | Pass for the rebuilt executable | The PR preset exported successfully. On the review machine, the standalone `.exe` opened a responsive `LoWTide` window from a folder containing only that executable and exited with code 0 after 600 frames. The startup log contained no errors or warnings. |
| Named spawn invalidated during destination initialization | Fail | Renaming `from_r3` during destination tree entry caused the service to report completion for `from_r3` even though the name no longer resolved. The destination stayed active and the source and its tide were discarded. |

The transition suite exercised the fixture routes. Production room doors and manual gameplay in the Windows executable were outside the checks run. The sandboxed headless commands emitted a Windows root certificate store diagnostic. The stock tests still exited 0, and the graphical startup logs were clear. [Transition suite](https://github.com/ShiroYaksha01/LowTide/blob/99f7cba0442f9cd0b48e657ea3854fdb69d288cb/scripts/tests/room_transition_test.gd) · [PR handoff and author test record](https://github.com/ShiroYaksha01/LowTide/blob/99f7cba0442f9cd0b48e657ea3854fdb69d288cb/docs/LT-029.md)

## Review finding

**P2 — Revalidate the requested spawn ID after destination initialization.** In the combined test tree, a destination `ready` callback renamed `from_r3` to `renamed_during_ready`. The cached node still met the ancestry check, so the service emitted `transition_completed` and freed the source. The regression check exited 1 and reported `completed=true`, `cancelled=false`, and `restored_source=false`. Resolve `room.find_spawn(spawn_id)` again after tree entry and use the existing cancellation path if it no longer returns the validated marker. [Post-initialization validation](https://github.com/ShiroYaksha01/LowTide/blob/99f7cba0442f9cd0b48e657ea3854fdb69d288cb/scripts/world/room_transitions.gd#L90-L110)

## Independent Windows startup evidence

- Verification time was `2026-12-12T09:27:53+07:00` on `SHIRO-LAPTOP`, Windows 11 Home Single Language build `10.0.26300.0`.
- Godot logged `D3D12 12_0 - Forward+` on an NVIDIA GeForce RTX 3050 Laptop GPU. The PR author recorded their original smoke test on an RTX 4060 Laptop GPU.
- `LowTide-LT-029.exe` SHA-256 was `1C0C9ACB86A40CF2881058CF89FEF6702A22202DCE64486C66F033F80D668E0E`. The build used the PR's configured `component_test.tscn` main scene. The author's ZIP was a separate demo build and was unavailable on the review machine.
- The local review workspace retains `.godot/LT-029-windows/windows-startup-evidence.json`, `.godot/LT-029-windows/windows-startup.log`, and `.godot/LT-029-named-spawn-repro.log`.
