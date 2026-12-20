# LowTide project instructions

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
