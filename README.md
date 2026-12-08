# ws-setup

Workstation setup for Fedora, built on
[Fitout](https://github.com/mp-lb/fitout). Every change must be reversible
back to vanilla Fedora; `howto.md` has the rules and how to prove a layer.

| Part | What |
|---|---|
| `fitout.yaml` | The manifest: Flatpaks, rpm apps, AppImages, the downloads they need |
| `kinds/` | Custom Fitout kinds: `rpm` (GitHub release or ~/Downloads, verified), `appimage` |
| `layers/` | What Fitout doesn't cover yet, each with `up.sh` and `down.sh` |
| `bin/snapshot` | Record machine state, for diffing before and after |

```bash
fitout install -f fitout.yaml           # plan, ask once, bring layers up
fitout uninstall -f fitout.yaml --only forum
fitout status -f fitout.yaml
layers/choose.sh                        # the remaining script layers
bin/snapshot <name>
```

Until the new Fitout is released, run it from `~/Work/fitout/bin/fitout`.

## Script layers left

| Layer | What |
|---|---|
| `gnome-apps` | Removes Fedora's GNOME apps not on `artifacts/gnome-apps/allowlist.txt` |
| `mise` | mise and global runtimes (Go for now); becomes Fitout's mise kinds |
| `zsh` | zsh, Oh My Zsh, prompt and aliases; makes zsh the login shell. Not run yet |
| `gnome-settings` | Draft, not runnable yet: GNOME preferences under review |

`issues.md` tracks problems and Fitout proposals.
