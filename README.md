# ws-setup

Workstation setup for Fedora, built on
[Fitout](https://github.com/mp-lb/fitout). Every change is reversible back to
vanilla Fedora; `howto.md` has the rules and how to prove a layer.

```bash
./setup.sh                 # everything: installs Fitout, asks once, runs unattended
./setup.sh --dry-run       # the plan only
fitout uninstall -f fitout.yaml --only forum
fitout status -f fitout.yaml
bin/snapshot <name>        # record machine state, to diff before and after
```

| Part | What |
|---|---|
| `fitout.yaml` | Every layer: apps (Flatpak, rpm, AppImage), mise runtimes and CLIs, npm CLIs, cloud CLIs, coding agents with skills and plugins, Docker, zsh, GNOME settings, wallpaper, dock pins, the Firefox policy, git over SSH |
| `kinds/` | Recipes specific to this setup: `docker`, `github-ssh`, `zsh`, `gnome-apps`. Generic kinds (package, file, gsettings, mise, npm, rpm, ...) come from Fitout's kind registry |
| `artifacts/` | Files layers copy or read: wallpaper, AWS profiles, Firefox policy, zsh config, the GNOME app allowlist |
| `bin/snapshot` | Machine state for proving a layer |

Logins are out of scope (they expire and get redone): `gh`, `aws sso login`,
`gcloud auth login`, `fm auth login` and Codex are yours to run. A run says at
the end if something's left for you, like adding your SSH key to GitHub.

Until Fitout 1.0 is released, run the local build directly:
`~/Work/fitout/bin/fitout install -f fitout.yaml`. Kinds come from the registry on GitHub; `FITOUT_KINDS=~/Work/fitout/kinds` tests local changes to them.

`issues.md` tracks problems and Fitout proposals.
