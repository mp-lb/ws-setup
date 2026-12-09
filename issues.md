# Issues

Problems found while setting up Fedora 45 with ws-setup.

## Fitout (0.2.0)

- **`apply` is very slow with several apps.** Installing the chosen Flatpaks
  takes a long time. Fitout could install them in parallel, or pass every
  chosen app to a single `flatpak install --user` call. Flatpak then downloads
  shared runtimes once and avoids running several installs that fight over
  the same repository lock.
- **No `remove`.** The spec lists it, but 0.2.0 has only `apply` and `add`.
  To uninstall you have to run `flatpak uninstall` or `brew uninstall` by hand.
- **No `status`.** There's no way to see which apps are chosen and installed.
- **No dry-run.** `apply` can't show what it would do before it does it.
- **CLI tools install without asking.** `apply` installs everything under
  `tools:`, starting with Homebrew itself, which needs sudo. Apps get a prompt
  but tools don't.
- **Manual installs are listed at the end.** Apps with no automated install
  (1Password, Sublime Text) only get their download links after everything
  else finishes. Printing them at the start would let you install them by hand
  while the slow Flatpak installs run.
- **Saved choices aren't documented.** `--help` doesn't say where your answers
  are stored (it's `~/.local/state/fitout/selection.yaml`). An app removed
  from the manifest leaves its answer behind; `apply` could drop answers for
  apps that no longer exist.

What one `apply` of six Flathub apps left behind, all in the home folder:
the apps, 10 runtimes (6.1 GB, two Freedesktop versions), a user `flathub`
remote and `selection.yaml`. A future `fitout uninstall` is just:
`flatpak uninstall --user --all`, `flatpak remote-delete --user flathub`,
`rm -rf ~/.local/state/fitout ~/.var/app` (only for apps Fitout installed).

## ws-setup

- **GNOME settings need a full review before applying.** Draft in
  `layers/gnome-settings/settings.ini`. Still to decide: dark mode, wallpaper,
  whether to bring back the bottom dock (Dash to Dock extension, its own
  layer). `up.sh` must save each key's old value; `down.sh` restores it (or
  resets keys that were unset).

- **Final stress test, once every layer is built:** snapshot, take every
  layer down except the large Flatpak apps, snapshot, diff against a
  snapshot taken before those layers went up (it should be clean), then
  bring everything back up.

- **Drivers.** Not covered yet: GPU drivers (NVIDIA via RPM Fusion's akmod,
  which builds a kernel module for every kernel), firmware, printers and
  scanners, peripherals. These are layers too, but hard ones: they touch the
  kernel and boot (akmods, Secure Boot module signing with a MOK key that
  needs a reboot to enroll), and their down must leave the machine bootable.
  Likely a `driver` kind (or a script kind) that declares `reboot: true`, so
  the plan says so up front. Decide what this machine needs first.

## Forum and Simplkode releases (mp-lb/releases)

- **Forum and Simplkode can't be installed together.** Both rpms ship the
  same 13 `/usr/lib/.build-id/…` links (for the shared Electron binaries:
  chrome-sandbox, libffmpeg, …), each pointing into its own `/opt` folder, so
  rpm refuses the transaction as a file conflict. Fix in the build: no
  build-id links (rpmbuild define `_build_id_links none`, passed through
  electron-builder's rpm options). Found 2026-12-09; it also blocked
  ArtCraft, which was in the same transaction.
  Simplkode fix: mp-lb/simplcode#1 (`rpm.fpm`). The shared fix for every
  ArcNet app belongs in `desktopBuildPlan.ts` in mp-lb/tools. Once released:
  uncomment the simplkode layer and check its launcher name for dock-pins.

- **Uninstalling leaves the `update-alternatives` entry behind.** The
  electron-builder uninstall script runs
  `update-alternatives --remove forum-desktop /usr/bin/forum-desktop`, but the
  second argument must be the target, `/opt/Forum/forum-desktop`. Confirmed
  with Forum 1.1.40; the same template is used for Simplkode. Fix: a custom
  after-remove script, or `--remove-all forum-desktop`.
- **The Linux rpms aren't signed.** Installs can only check GitHub's published
  sha256, not who built the file. Signing the rpms in the release pipeline
  (and publishing the key) would let installs verify them like 1Password's.
- **Simplkode assets still use the old name** (`simplcode-desktop-v*`,
  `simplcode-linux-x86_64.rpm`, package `simplcode-desktop`).
- **No dnf repo,** so the rpms only update by reinstalling, unless the apps
  update themselves.

## Fitout proposals

### dnf installs can upgrade what's already there

Installing `vim-enhanced` upgraded `vim-minimal` and `vim-data` (9.2.1129 to
9.2.1302) to keep versions in step. Down removed what it added but can't
downgrade those, and the old version may be gone from the repos. Found with
`bin/prove vim`. The `package` kind now names such upgrades at the end of the
run. Any dnf run also cancels an offline update GNOME Software has queued
("Pending offline transaction has been invalidated"); it reschedules itself.

### The app-data question on uninstall is confusing

Seen in the big test: one "<long layer name>: app data created since it went
up: ... Delete it too? [y/N]" per layer, six in a row. Problems: "it" reads as
the files; long names make run-on sentences; it lists paths the layer's own
down removes anyway (zsh's `.oh-my-zsh`, `.zshrc`, `.zshenv`;
voxtype-config's `~/.config/voxtype`); and it guesses the owner by folder name
(`~/.config/systemd`, made by voxtype-autostart, shown under System tuning).
Cause of the wrong matches: `offerAppData` (internal/apply/PlanUninstall.go)
keeps new top-level entries of ~/.config, ~/.cache, ~/.local/share,
~/.local/state, ~/.var/app and home dot-files whose name contains the id, the
package/id/tool param, or any word of the display name. Display-name words are
prose ("System" matches systemd; "to", "the" match almost anything): match on
the id and package only.
Fix: one question for the whole run, listing only what down will leave
(leave out paths in the layer's records and anything another layer owns),
with short layer ids:

    Uninstall keeps files these apps made while installed (history, settings, logins):
      zsh       ~/.zsh_history
      voxtype   ~/.local/state/voxtype
    Delete these too? [y/N]

### Progress in the run output

Started on the fitout `owns` branch: headers show `[3/15]`, and steps taking
10s or more print `done in 2m14s`. The docker-build-style layout below is
still to do.

Each step prints only `==> up voxtype`, so in a 70-step run you can't tell
how far along it is. Show the position and count, e.g.
`==> up voxtype  [3/15]`, counting only steps that actually run (not ones
already up and skipped). Nice to have: time per step when it ends (`done in
2m14s`), so slow steps like gnome-apps are visible. Belongs with the output
rework below.

Layout like `docker build` (BuildKit) in a terminal:
- The running step's header stays pinned: `==> up voxtype  [3/15]  0:42`.
- Its command output shows below in one dim colour, limited to the last few
  lines (say 8) that scroll past, so dnf or npm can't flood the screen.
- When a step ends, its output collapses to one line: `✓ voxtype  [3/15]
  12s` (or `✗` and the error, kept expanded). The finished run fits on one
  screen as a list of ticks.
- Full output still goes to the log, and `--verbose` or a non-terminal
  (piped, CI) prints everything plainly.

### Output that's fun and satisfying

Fitout's output today is plain `fmt.Fprintf` scattered through the plan,
execute and status code. Make it a pleasure to watch, the way Zapper's is.
Follow Zapper's design (mp-lb/zapper, `docs/tech/output.md`): every command
produces one structured result, and rendering is separate from logic.
Human text, `--json` and any future stream are all renderings of the same
data. Its renderers live in `packages/sdk/src/ui/` (`renderer.ts`,
`commandResultRenderer.ts`, `serviceActionEventRenderer.ts`), with a theme
that styles them. For Fitout: plan, step events (start, done, failed,
skipped), finish messages and status become data; one renderer and theme
turn them into the terminal view, and `--json` comes for free.

### Built-in docs for agents (and people)

The rules for writing and running a setup belong in Fitout, shipped inside
the binary so they always match the installed version, and readable by any
agent with no other context:

| Command | Prints |
|---|---|
| `fitout quickstart` | Install Fitout, write a first manifest, apply it, undo it |
| `fitout how-to` | The model, running a setup, writing and proving a script layer, recipes, pitfalls |
| `fitout reference` | Every manifest field and kind, every command and flag |
| `fitout skill` | All of the above as one agent skill file; `fitout skill install` writes it for Claude Code and Codex |

**Draft: [`howto.md`](howto.md)** in this repo is the working copy of
`fitout how-to`. Keep it up to date as rules are decided; ws-setup's own docs
point to it, and later to Fitout.

Also ship `fitout snapshot NAME` (prototype: `bin/snapshot`) so proving a
layer needs nothing outside Fitout.

### Everything is a layer

Every manifest entry is a layer with an up and a down. Its kind says how:

| Kind | Up / down |
|---|---|
| `flatpak` | `flatpak install` / `uninstall --user` |
| `dnf` (+ vendor repo) | install / remove the recorded packages |
| `mise` | tools and runtimes |
| `setting` | set a GNOME key / restore its old value |
| `script` | `up.sh` / `down.sh` beside the manifest, for anything custom |

```yaml
layers:
  zsh:
    name: zsh + Oh My Zsh
    kind: script             # runs zsh/up.sh, zsh/down.sh
    needs: [cli-tools]
```

**One level.** Apps, runtimes, settings and custom scripts are all layers in
one graph; Pinta and `node` are equals. Manifest sections (`apps:`,
`tools:`, `settings:`, `scripts:`) are presentation only and give each item a
default tag.

**Tags, not nested groups.** An item can have several (`apps`, `personal`,
`work`, `gpu`), and new groupings need no restructuring. Tags drive
`--only` / `--skip`, the choosing screen (headings, select-all) and
`status`. They never decide order: only `needs:` does. When two items don't
depend on each other, section order is the tiebreak. `--only apps` still
pulls in dependencies outside the tag and shows them in the plan ("zsh,
needed by …, not tagged apps").

**mise is a kind,** not a custom script: Fitout bootstraps mise (one binary,
like it does Homebrew today) and each tool is a layer, so `needs: [node]`,
`--only node` and `uninstall --only pnpm` work.

```yaml
tools:
  node:      { mise: node@lts }
  forum-cli: { mise: "npm:@mp-lb/forum-cli", needs: [node], tags: [work] }
apps:
  pinta:     { flatpak: com.github.PintaProject.Pinta, tags: [personal] }
```

**Choosing screen:** grouped by section, dependencies ticked automatically
("node, needed by forum-cli"), `default: yes` items pre-ticked, and after the
first run only new layers are asked about.

Commands: `install` brings up all layers, `uninstall` takes them all down
(`apply` stays as an alias for `install`).

- `--only foo,bar` / `--skip foo,bar` narrow the run.
- `--non-interactive` uses saved answers, and the manifest's `default:` for
  layers never asked about.
- `--dry-run` prints the plan and stops.

**Plan, then execute.** First build the whole plan: ask every question,
resolve dependencies, decide each layer's up or down, check whether any
needs root. Show it. Then execute it without further questions.

Already-installed layers: the plan shows each one's installed and available
version. Newer available: update (default yes). Same: reinstall (default no).
Otherwise skip. `--reinstall foo,bar` and `--update` (or `--no-update`) set
these without asking.

Edge cases:

- `--only zsh` also brings up what zsh needs, and lists them in the plan.
- `--skip node` also skips layers that need node, with a message; never a
  half install.
- `uninstall --only foo` takes down the layers that need foo first, and lists
  them in the plan.
- `--non-interactive` fails at once if a chosen layer needs root and sudo
  isn't unlocked, rather than hanging on a prompt.
- Fitout refuses a `script` layer without a `down.sh`.

go-task was considered for running custom layers, but its dependencies stop at
task boundaries and it can't reverse them for down. The graph has to live in
Fitout anyway, and then two scripts are enough.

### An `rpm` kind

ws-setup's `vendor-rpms` and `github-rpms` layers are stopgaps for one Fitout
kind: an rpm with a source and a way to verify it.

```yaml
apps:
  forum:
    name: Forum
    url: https://forumlabs.net/
    linux:
      rpm:
        github: mp-lb/releases
        tag: forum-desktop-v*            # newest matching release
        asset: forum-linux-x86_64.rpm
        verify: github-digest            # GitHub's published sha256
  1password:
    name: 1Password
    url: https://1password.com/downloads
    linux:
      rpm:
        downloads: 1password             # find by package name in ~/Downloads
        verify: { key: https://downloads.1password.com/linux/keys/1password.asc }
        leaves: [/etc/yum.repos.d/1password.repo, /etc/1password, /opt/1Password]
        groups: [onepassword, onepassword-mcp]
```

- **Sources:** a GitHub release, a URL, or a file found in `~/Downloads` by
  its package name (not its file name).
- **Verify:** a vendor signing key (checked in a throwaway keyring, nothing
  imported) or GitHub's published digest. Refuse unverified files.
- **Record by package name,** working out "added" as names not installed at
  all before; updates stay covered and pre-existing packages are never
  removed.
- **Side effects:** `leaves:` and `groups:` declare what the package's own
  scripts create that `dnf remove` leaves behind. Fitout can suggest them by
  checking new files with `rpm -qf` after install.
- **Update / reinstall / skip** as for every layer.

### Dependencies: a graph, not ordered blocks

pc-setup grouped steps by method ("install node deps"), but order depends on
what needs what. Once one item in a block is needed by something outside it,
blocks have to be split and everything gets hand-sorted.

Instead:

- **Group by thing, not by method.** One item per thing (`forum-cli`, `zsh`),
  however it's installed.
- **Each item lists only what it directly needs** (`forum-cli` needs `node`).
  There is no global order to maintain.
- **Fitout sorts the graph.** Up runs in dependency order, down in reverse,
  cycles are an error. Adding an item never means reshuffling others.

`needs:` works across kinds: a script layer can need an app or a runtime,
and the other way round.

### Ask for the admin password once

Some steps need root (dnf, groups, `/etc`), most don't (Flatpak `--user`,
mise, dotfiles). Without care, sudo prompts appear at random points and setup
can't run unattended.

Fix: the top-level runner asks once and keeps sudo unlocked until it exits.

```bash
sudo -v
while true; do sudo -n true; sleep 50; kill -0 "$$" || exit; done 2>/dev/null &
```

Every later `sudo` (dnf, layer scripts) runs without prompting; layers don't
change. It works with Fedora's per-terminal sudo because the whole run shares
one terminal. Fitout should only ask if a chosen item needs root: dnf entries
and tasks that declare `root: true` do; Flatpak `--user` doesn't. An
apps-only run never asks.

Rejected: running everything as root (home files end up owned by root), one
batched root phase (fights dependency order), a temporary passwordless sudo
rule (risky, and one more thing to undo).

### Custom kinds: up/down scripts define a kind, layers are instances

`up.sh` / `down.sh` define a kind, not a layer. Layers are instances of a
kind with parameters:

```yaml
kinds:
  github-rpm: kinds/github-rpm          # up.sh / down.sh, parameterised
layers:
  simplkode: { kind: github-rpm, repo: mp-lb/releases, tag: "simplcode-desktop-v*", asset: simplcode-linux-x86_64.rpm }
  forum:     { kind: github-rpm, repo: mp-lb/releases, tag: "forum-desktop-v*",     asset: forum-linux-x86_64.rpm }
  zsh:       { kind: script, path: layers/zsh }   # a one-off: a kind used once
```

- Fitout runs the kind's scripts once per layer, passing its parameters
  (`FITOUT_LAYER=simplkode`, `FITOUT_REPO=…`) and a state folder of its own,
  so custom kinds are atomic for free.
- Built-in kinds (`flatpak`, `dnf`, `rpm`, `mise`, `setting`) are kinds Fitout
  ships. A custom kind that proves useful can be promoted into Fitout without
  changing any manifest.
- A kind may offer a batch entry point (several layers in one call) so Fitout
  can still run one transaction; state and logging stay per layer.
- A kind declares its parameters (required, optional, defaults), so Fitout
  can validate a layer before running anything.
- **Kinds come from URLs,** so a manifest is self-contained and needs no repo
  checkout: `github-rpm: https://raw.githubusercontent.com/<owner>/<repo>/<sha>/kinds/github-rpm/`.
  Local paths stay supported for developing a kind.
  - **Pinned:** a commit SHA in the URL, or a `sha256:` beside it. A branch
    URL can change under you.
  - **Down uses the script that ran up:** when a layer goes up, Fitout copies
    the fetched `up.sh` / `down.sh` into its state folder, so down still works
    and still matches what was done if the remote kind changes or disappears.
  - **Reviewable:** the plan names each kind's URL and pin, and `fitout kind
    show NAME` prints its scripts.

### Kinds require capabilities, layers provide them

**Simplest version first:** a kind has a `requires:` check that runs just
before each of its layers (`command -v node`), failing with "forum-cli
(npm-global): no node". Node can then come from anywhere (mise, dnf, nvm).
Ordering stays with explicit `needs:`. The check runs at execute time, not
plan time, because on a fresh machine node won't exist until an earlier
layer installs it. Move to the abstract version below only if hand-written
`needs:` becomes a pain.

Abstract dependencies: a kind needs *a layer of some kind*, not a particular
layer. `npm-global` requires a layer of kind `node-runtime`; `node-runtime`
requires a layer of kind `mise`. Fitout finds the matching layer in the
manifest and adds the `needs:` edge itself. By default a layer provides its
own kind; `provides:` is only for the rare kind that satisfies another (for
example a system `dnf` node also providing `node`).

```yaml
mise:      { kind: mise }                          # provides: mise
node:      { kind: mise-runtime, tool: node@lts }  # requires: mise · provides: node
node-22:   { kind: mise-version, tool: node@22 }   # requires: node
forum-cli: { kind: npm-global, package: "@mp-lb/forum-cli" }  # requires: node
```

- **Nothing provides it:** the plan fails before any change, with the fix
  ("forum-cli (npm-global) needs something that provides `node`. Add:
  `node: { kind: mise-runtime, tool: node@lts }`").
- **Backends Fitout can set up itself** (mise, the Flathub remote) may be
  added implicitly to keep manifests short, but as real layers: shown in the
  plan ("mise, added: needed by node"), recorded, removed by `uninstall`.
  Never installed silently, as 0.2.0 does with Homebrew.
- **Several providers** (two node versions): the plan asks, or uses the one
  marked `default: yes`.
- Explicit `needs:` still works, to pin a particular provider.
- Custom kinds declare `requires:` / `provides:` the same way.

### Runtimes and CLI tools through mise

Keep it simple: mise stays visible in the manifest (`mise: { kind: mise }`,
`node: { mise: node@lts, needs: [mise] }`), and Fitout adds no proxy commands
such as `fitout install-runtime`. Agents write the config and can run mise
themselves when a project needs another version.

- The `mise` layer: the binary (checksum-verified) and its shims on PATH for
  logins and GUI apps (`environment.d` on Linux). Down removes binary, data,
  config and the PATH entry.
- **Trust:** `mise: { kind: mise, trusted: ~/Work }` sets
  `trusted_config_paths`, so repos under that folder don't prompt (mise
  refuses untrusted `mise.toml` files because they can set env from commands,
  source scripts and run hooks on `cd`). Folders elsewhere still prompt. The
  cost is the same trust as running `npm install` in a repo you clone there.
  Down removes the setting with the rest of mise.
- `mise-tool` layers set global defaults or preinstall versions. Project
  versions (`.tool-versions`, `mise.toml`) stay mise's job.
- Down restores the previous global default and uninstalls only versions the
  layer added. Toolchain caches (`~/go`, `~/.cache/go-build`, npm's cache)
  belong to the runtime layer's cleanup.
- Replaces ws-setup's temporary `layers/mise`.

### A `user` kind for manual steps

Anything a person has to do by hand is a layer of kind `user`: up shows a
message and waits for "done"; an optional `check:` confirms it (and skips the
step if it already passes, so it's idempotent); down shows an optional undo
message.

```yaml
comfyui-download:
  kind: user
  msg: "Download the Linux AppImage from https://www.comfy.org/download"
  check: "ls ~/Downloads/comfyui-desktop-*.AppImage"
comfyui:
  kind: appimage
  from: "~/Downloads/comfyui-desktop-*.AppImage"
  needs: [comfyui-download]
```

Fitout puts every `user` step at the start of the plan, so manual work is
front-loaded. This replaces the "manual install" special case: a vendor
download is a `user` step plus an `rpm` or `appimage` layer reading from
`~/Downloads`.

An `appimage` kind: extract into `~/Applications/<name>/` and add a menu entry
(no FUSE, no root, down deletes two things), or run the file as-is with FUSE 2
(`fuse-libs` on Fedora) as a recorded dependency.

### Atomic layers, batched execution

Write one thing per layer (Forum, Simplkode and ArtCraft are three layers,
not one "github-rpms" batch). That is what makes `--only forum`,
`needs: [forum]`, `status` and per-app update / reinstall work.

Fitout batches when it executes: all chosen `rpm` and `dnf` layers in one
dnf transaction, all Flatpaks in one `flatpak install` (which also fixes the
slow `apply`). It still knows which layer each package came from, so it
logs per layer. Batching is an internal optimisation, never something a
manifest author writes, and logging never depends on how a script was
written. ws-setup's `vendor-rpms` and `github-rpms` are batches only because
they are stopgaps.

### An append-only log of every change

One standard log answers "what changed on this machine, when, and by which
layer": `~/.local/state/fitout/log.jsonl`, one JSON line per step, never
edited.

```json
{"time":"2026-12-09T01:12:03+07:00","run":"r-7f3a","layer":"gnome-apps","action":"up","step":"sudo dnf remove -y gnome-maps","result":"ok"}
```

- **Separate from state.** A layer's state folder is the contract down reads;
  the log is history for people, agents and debugging, and no logic depends
  on it.
- **Every kind logs, built-in and custom alike.** `flatpak`, `dnf`, `rpm`,
  `mise` and `setting` layers write the same lines as script layers
  (`"step":"flatpak install --user flathub org.signal.Signal"`), so one run
  reads as one history whatever did the work.
- **Written by the helper, not by hand.** Layers send every change through one
  helper (`fitout run <command>`), which executes it and appends the line, so
  any layer that follows plan-then-execute logs correctly. The how-to makes
  this the convention.
- **Read with** `fitout log`, `--layer NAME`, `--since DATE`.
- Plans that were cancelled and dry runs are logged too (as `planned` /
  `cancelled`), so the log shows intent as well as changes.

Prototype in ws-setup: `plan_run` in `lib/plan.sh` (not yet logging).

### Prune: the manifest as the whole app grid (later)

ws-setup's `layers/gnome-apps` removes every Fedora app not on an allowlist.
Its allowlist is really "the apps that should be on this machine", which is
what the manifest already says. Once the kept Fedora apps are `dnf:` entries
like any other app, `fitout prune` (or `exclusive: true` on apps) can treat
any launcher not in the manifest as a removal candidate:

- candidates are visible GNOME launchers (`/usr/share/applications`, the same
  on every distro);
- only packages owned by the system package manager and not installed by any
  Fitout layer (no distro-specific vendor check);
- core GNOME roles protected (shell, session, display manager, settings,
  software centre, files, terminal), plus network, package manager and
  kernel; the package backend maps each role to its package (`ptyxis` on
  Fedora, `gnome-terminal` on Ubuntu);
- the package manager's full transaction previewed, and stop if it touches a
  protected package;
- confirm once; `uninstall` reinstalls what was pruned.

Keep it as a script layer until it's proven: it removes base OS packages.

### GNOME-aware, every major OS through backends

Fitout can know GNOME (launchers, gsettings/dconf, extensions, the app grid):
those are the same on every distro. Platform specifics go behind backends,
and Fitout ships one for each major OS rather than favouring one:

| Platform | Packages | "Came with the OS" | Terminal role, for example |
|---|---|---|---|
| Fedora | dnf / rpm | owned by rpm, not by a Fitout layer | `ptyxis` |
| Ubuntu / Debian | apt / dpkg | owned by dpkg | `gnome-terminal` |
| Arch | pacman | owned by pacman | `gnome-console` |
| macOS | Homebrew, `/Applications` | Apple's apps in `/System/Applications` | Terminal.app |

A backend's interface is small: which package owns a file, install, remove,
preview a transaction, list installed names, map a role (terminal, files,
settings, software centre, …) to its package. The core (layer graph, plan
then execute, prune's "launchers not in the manifest, minus protected
roles") never names a distro; adding one means adding a backend. ws-setup's
layers can still be Fedora-specific.

### A `cleanup:` list per layer, refined over time

Any layer can list paths that down deletes if they exist. Start with what's
known and add leftovers as you notice them; no research up front.

```yaml
layers:
  comfyui:
    cleanup: [~/.comfy, ~/.config/ComfyUI]
```

When down's generic "new since up" scan finds something, it offers to add it
to `cleanup:`, so next time it goes without asking. This is the same idea as
the `rpm` kind's `leaves:` and the junk directories below; one field covers
all three. Only install-time leftovers are guaranteed; runtime data is best
effort.

### Junk directories

The manifest can list directories that are disposable, such as temp and
scratch folders, caches, and snapshots (for example `~/Work/ws-setup/tmp`).
`fitout uninstall` (or a `pristine` command) deletes them along with
everything else Fitout installed, so a reset leaves nothing behind.

```yaml
junk:
  - ~/Work/ws-setup/tmp
```

Never list `~/.claude` or anything under it: that's Claude Code's own config
and memory, not junk.

### Register a manifest, then use Fitout from anywhere

`fitout register path/to/fitout.yaml` remembers the manifest, so `fitout add
someapp` works from any folder: it edits that file and applies it, like
`npm i -g`. The manifest stays in step with the machine, and the change shows
up in the repo's `git diff`.

- The first `fitout apply --file <path>` could offer to register it.
- `fitout status` shows which manifest is registered.
- `fitout unregister` undoes it.

Works today without a new feature:
`ln -s ~/Work/ws-setup/fitout.yaml ~/.config/fitout/fitout.yaml`
