# ws-setup

Workstation setup for Fedora, built on
[Fitout](https://github.com/mp-lb/fitout). Every change is reversible back to
vanilla Fedora; Fitout's [spec](https://github.com/mp-lb/fitout/blob/main/docs/spec.md)
has the rules ("The layer contract", "What down removes").

```bash
./setup.sh                 # everything: installs Fitout, asks once, runs unattended
./setup.sh --dry-run       # the plan only
fitout uninstall -f fitout.yaml --only forum
fitout status -f fitout.yaml
bin/snapshot <name>        # record machine state, to diff before and after
bin/prove docker voxtype   # round-trip steps one at a time and save the diffs
```

| Part | What |
|---|---|
| `fitout.yaml` | Every layer: apps (Flatpak, rpm, AppImage), mise runtimes and CLIs, npm CLIs, cloud CLIs, coding agents with skills and plugins, Docker, zsh, GNOME settings, wallpaper, dock pins, the Firefox policy, git over SSH |
| `kinds/` | Recipes specific to this setup: `docker`, `github-ssh`, `zsh`, `gnome-apps`, `system-tuning`, `keyd`, `voxtype-config`, `voxtype-model`, `claude-code`, `global-instructions`, `fonts`. Generic kinds (package, file, gsettings, mise, npm, rpm, ...) come from Fitout's kind registry |
| `artifacts/` | Files layers copy or read: wallpaper, AWS profiles, Firefox policy, zsh config, the GNOME app allowlist |
| `bin/snapshot` | Machine state in the places setups usually change (packages, `/etc`, services, GNOME settings, home's app folders) |
| `bin/related` | A wider snapshot: every path named like a step, anywhere, plus a deep listing of where setups write |
| `bin/prove` | Round-trips steps with both snapshots and saves the diffs in `tmp/prove/` |

Logins are out of scope (they expire and get redone): `gh`, `aws sso login`,
`gcloud auth login`, `fm auth login` and Codex are yours to run. A run says at
the end if something's left for you, like adding your SSH key to GitHub.

`setup.sh` installs the latest Fitout release. To try unreleased Fitout
changes, run a local build instead: `~/Work/fitout/bin/fitout install -f
fitout.yaml`. Kinds come from the registry on GitHub;
`FITOUT_KINDS=~/Work/fitout/kinds` tests local changes to them.
