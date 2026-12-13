# LowTide continuity

LT-039 review fixes are in the local `LT-039` working tree based on the PR #42 integration tree `5e28fc2`, which includes `dev` at `a327767` and merged LT-029. R1–R3 use one checkpoint recovery service. R2 uses the LT-032 touch lamp and an out-of-bounds zone, and R3 has a playable workshop hazard. An invalid checkpoint destination falls back to the R1 start once.

Godot 4.7.2 passed 50 fixture checks and 12 checks in the playable rooms. The playable route starts at `scenes/rooms/r1_shallows_tutorial.tscn`. The component test is the configured main scene. See the [LT-039 handoff](../docs/LT-039.md) for commands and scope. Keep the plan entry open pending PR review and integration. Health depletion remains with LT-069.

Developer tooling now includes Godot MCP 5.0.45 (Asset Library #5470) and GUT 9.7.1; GUT suites are in `test/`, while the existing scene-driven checks remain in place. The MCP backend is isolated in `.venv` and its Codex registration is user-scoped. The requested `wangdiandao/godot-plugin` source returned repository-not-found during installation; no substitute was installed.

Git ignores the three MCP and GUT add-on directories. Follow the README developer setup before the first import on a fresh clone.
