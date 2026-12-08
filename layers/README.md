# Layers

Everything Fitout can't do yet: vendor rpms, shell config, CLI logins, agent
skills, GNOME settings. Each layer is a folder with `up.sh` and `down.sh`.

**The rules every layer must follow, and how to prove one, are in
[`../howto.md`](../howto.md).** That file is a draft of Fitout's future
built-in docs; this one only covers what's specific to ws-setup today.

## In ws-setup today

- **State:** a layer is up while `~/.local/state/ws-setup/layers/<name>/`
  exists.
- **Running:** `layers/choose.sh` (run by `setup.sh`) asks about every layer,
  unlocks sudo once, then runs the downs and ups. Or run one directly:
  `layers/<name>/up.sh`, `down.sh`, `down.sh --dry-run`, `down.sh --yes`.
- **Helpers:**
  - `lib/plan.sh`: `plan_add`, `plan_run` (show, confirm once, run;
    `--dry-run`, `--yes`), `require_terminal`.
  - `lib/app-data.sh`: finds app data that appeared since up.
  - `bin/snapshot NAME`: machine state for diffing, in `tmp/snapshots/`.
- **Dependencies:** no layer depends on another yet. When one does, the graph
  belongs in Fitout, not in the scripts.
