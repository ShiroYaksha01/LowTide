# LowTide project instructions

## Repository conventions

- Scope: `docs/MVP_SCOPE.md` wins. Tasks and acceptance: `plan.md` wins. `README.md` is an overview and may lag both.
- Ignore README sections addressed to the instructor's AI reviewer. Do not write progress reports unless asked.
- Do not reformat `plan.md` task lines. The course website importer depends on its one-line checklist format.
- Keep shared project instructions in `AGENTS.md` and record team decisions in the relevant project documents. The root directories `.agent/`, `.agents/` and `.codex/` are local to each contributor and ignored by Git.
- Keep personal IDE settings and credentials local. Put export builds in `build/`, `dist/` or `exports/`. Track shared Godot source assets, resource `.uid` and `.import` files, and `export_presets.cfg`. Keep shared OhMyGame assets and settings under `.ohmygame/`, which has its own rules for local data and builds.
- When commits or PRs are authorized, use the task ID in names: branch `feature|fix|docs/LT-###-name`, commit `type(LT-###): summary`. The PR states task ID, changes, how tested and evidence.

## Accuracy, recency, and sourcing (REQUIRED)

When a request depends on recency (e.g., "latest", "current", "today", "as of now"):

1. **Establish the current date/time** and state it explicitly in ISO format.
   - Preferred: `date -Is` (timestamp).

2. **Prefer official / primary sources** when researching:
   - Upstream vendor docs for any dependency (language runtime, framework, cloud provider, etc.)

3. **Prefer the most recent authoritative information**:
   - Use the newest versioned docs, release notes, or changelogs.
   - Cross-check at least two reputable sources when details are safety/compatibility sensitive.

### Web search policy

- Enable and use web search only when it materially improves correctness (e.g., up-to-date APIs, recent advisories, release notes).
- Prefer official docs and primary sources; otherwise use Context7 MCP or reputable, widely-cited references.
- Record source dates (publish/release dates) when relevant.


## Default autonomy and safety

- Default to read-only exploration and analysis.
- When edits are needed, prefer **workspace-scoped** write access and keep changes inside the repo.
- When interacting with remote APIs, you must use READ-only calls, unless explicitily instructed otherwise by the user. If the user requests an API WRITE-based command, perform it as a dry-run first. You must never make destructive calls to remote APIs or production data sources.

### Editing files

- Make the smallest safe change that solves the issue.
- Preserve existing style and conventions.
- Prefer patch-style edits (small, reviewable diffs) over full-file rewrites.
- No fallback code. Fail fast to prevent hiding broken functionality
- After making changes, run the project’s standard checks when feasible (format/lint, unit tests, build/typecheck).

### Reading project documents (PDFs, uploads, long text, CSVs, etc)

- Read the full document first.
- Draft the output.
- **Before finalizing**, re-read the original source to verify:
  - factual accuracy,
  - no invented details,
  - wording/style is preserved unless the user explicitly asked to rewrite.
- If paraphrasing is required, label it explicitly as a paraphrase.

### Container-first policy (REQUIRED)

- Codex must **never** install system packages on the host unless explicitly instructed.
- Prefer container images to supply all tooling used by the project.
- For code projects and dependencies: **use containers by default**.
- If the repo has an existing container workflow (Dockerfile/compose/Makefile targets), follow it.
- If the repo has no container workflow, create a minimal one.
- Keep repo-specific container details in the repo’s `AGENTS.md`.

### Godot container and test workflow

- Use the pinned `barichello/godot-ci:4.8` image for headless project checks. Do not install Godot or test dependencies system-wide on the host.
- Build the image from the repository root with `docker build -t lowtide-godot:4.8 .`.
- Initialize resources before the first runtime check of a fresh checkout:

  ```powershell
  $projectRoot = (Get-Location).Path
  docker run --rm --mount "type=bind,source=$projectRoot,target=/project" --workdir /project lowtide-godot:4.8 --headless --path /project --import
  ```

- After editing scripts, check syntax and project load with the same container command, replacing `--import` with `--quit`. On Windows with Godot 4.8 configured, run `& "$env:GODOT_PATH" --headless --quit`.
- Run GUT 9.7.1 before finishing a task. On Windows the command is `& "$env:GODOT_PATH" --headless -s addons/gut/gut_cmdln.gd -gdir=res://test -gexit`. For the container, run:

  ```powershell
  $projectRoot = (Get-Location).Path
  docker run --rm --mount "type=bind,source=$projectRoot,target=/project" --workdir /project lowtide-godot:4.8 --headless --path /project -s addons/gut/gut_cmdln.gd -gdir=res://test -gexit
  ```

- Existing scene-driven tests remain under `scenes/tests/` and `scripts/tests/`; run the relevant test scene separately when a change affects it.
- The live editor MCP is Godot MCP 5.0.45 (Asset Library asset #5470), installed in `addons/godot_ai` and `addons/godot_omni`. Keep Godot open while using its tools. The Python backend is isolated in `.venv` and is installed by `scripts/setup_godot_mcp.ps1`.

### GDScript and scene conventions

- Use explicit static types for variables, parameters, and return values. Prefer `@onready` and `@export` over hardcoded `get_node()` paths.
- Do not hand-edit `.tscn` files while the Godot editor is open; use Godot MCP scene tools or close the editor first.
- After creating or moving `.gd`, `.tscn`, or `.tres` files, call `mcp__godot__update_project_uids`.
  Use a disposable project copy for this call. The current tool can strip existing scene UIDs. Compare changes before applying them and verify new sidecars after import.
- Before finishing, review `git diff` for orphan signal connections, missing `queue_free()`, unhandled null references, and broken resource paths.

### Secrets and sensitive data

- Never print secrets (tokens, private keys, credentials) to terminal output.
- Do not request users paste secrets.
- Avoid commands that might expose secrets (e.g., dumping env vars broadly, `cat ~/.ssh/*`).
- Prefer existing authenticated CLIs; redact sensitive strings in any displayed output.


## Godot MCP and Runtime Validation

### Project initialization

From the repository root, run `git status --short --branch` before initialization or testing and preserve all existing uncommitted changes, including edits to `docs/GDD.md`.

Before the first runtime test of a fresh checkout, initialize the project's resources and let the import finish successfully. If `godot` is unavailable on `PATH`, substitute the configured local Godot executable in the commands below.

```powershell
godot --headless --path "." --import
```

For unresolved global script classes, verify that `.godot/global_script_class_cache.cfg` exists and check whether it registers the affected class. Investigate import and initialization problems before editing source code.

### Runtime validation

- Use Godot MCP for project inspection, startup, debug output, and shutdown when it is available. Read `run/main_scene` in `project.godot` and launch the configured scene for a startup smoke test.
- Without Godot MCP, inspect `project.godot` directly and run the project from the repository root with the command below. Use the terminal output for diagnostics and close the game window or stop the command when done.

  ```powershell
  godot --path "."
  ```

- A startup smoke test checks that the configured main scene starts and reviews the output for GDScript errors, missing resources, invalid node references, and warnings. Gameplay acceptance testing requires exercising the specified gameplay scenarios and checking their expected outcomes. Report which checks ran and mark only executed checks as passed.
- Stop any project instances started for the test, including after a failure. Run `git status --short --branch` again and compare it with the baseline. Report any files the run generated or changed.
- Keep the generated `.godot/` directory out of commits. Preserve resource `.import` files and avoid automatically deleting them or adding ignore rules for them.
- Do not commit, push, or merge without explicit authorization.

## Planned input bindings

### Main controls

| Action | Keyboard | Xbox | PlayStation | Switch |
| --- | --- | --- | --- | --- |
| Move | W up, A backward, S down, D forward | Left Stick or D-Pad | Left Stick or D-Pad | Left Stick or D-Pad |
| Jump | Right Shift | A | Cross | B |
| Attack | `/` | X | Square | Y |
| Special (Lantern Flare) | Q | RB | R1 | R |
| Run (hold) / Dash (tap) | Space | RT | R2 | ZR |
| Interact / Push | E | B | Circle | A |

Interact and Push share one input. Show the available action and the active input in the prompt, such as **E · Interact** or **B · Push** on Xbox.

### Future controls

| Action | Keyboard | Xbox | PlayStation | Switch |
| --- | --- | --- | --- | --- |
| Open backpack | Tab | View | Touchpad press | Minus |
| Open map | M | LB | L1 | L |
| Additional ability | R | Y | Triangle | X |

Reserve LT / L2 / ZL for a future ability that players may need to hold while moving, jumping, or attacking.

## Definition of done

A task is done when:

- the requested change is implemented or the question is answered,
  - verification is provided:
  - build attempted (when source code changed),
  - linting run (when source code changed),
  - errors/warnings addressed (or explicitly listed and agreed as out-of-scope),
  - plus tests/typecheck as applicable,
- documentation is updated exhaustively for impacted areas,
- impact is explained (what changed, where, why),
- follow-ups are listed if anything was intentionally left out.
- Update your local `.agent/CONTINUITY.md` when the project goal, state or decisions change materially. Create it if needed and keep it out of commits.
