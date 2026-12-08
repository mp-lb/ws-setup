# Fitout how-to (draft)

Draft of the docs Fitout should ship inside its binary (`fitout quickstart`,
`fitout how-to`, `fitout reference`, `fitout skill`), so any agent or person
can write a manifest, install one and follow the rules with no other context.
It describes the target design. Where Fitout 0.2.0 can't do something yet,
ws-setup does it with a stopgap, noted as **Today in ws-setup**.

## The model

**Everything is a layer.** A layer is one thing on the machine (an app, a
tool, a runtime, a setting, a custom script) with an up and a down. There is
one level: Pinta and `node` are equals.

**A kind says how a layer goes up and down:**

| Kind | Up / down |
|---|---|
| `flatpak` | `flatpak install` / `uninstall --user` |
| `dnf` (+ vendor repo) | install / remove the recorded packages |
| `rpm` | an `.rpm` from a GitHub release, a URL or `~/Downloads`, verified |
| `mise` | tools and runtimes |
| `setting` | set a GNOME key / restore its old value |
| `script` | `up.sh` / `down.sh` beside the manifest, for anything custom |

**Sections and tags group; only `needs:` orders.** Manifest sections (`apps:`,
`tools:`, `settings:`, `scripts:`) are presentation and give each item a
default tag. An item can have more tags (`personal`, `work`, `gpu`). Tags drive
`--only` / `--skip`, the choosing screen and `status`. They never decide
order.

**Custom kinds.** A folder with `up.sh` and `down.sh` defines a kind; layers
use it with parameters (`simplkode: { kind: github-rpm, repo: …, asset: … }`).
Fitout runs the scripts once per layer with the parameters as environment
variables and a separate state folder. A one-off script is a kind used once.
Reference a kind by a raw URL pinned to a commit (or with a `sha256:`), so the
manifest needs no repo; use a local path only while developing it. Fitout
keeps a copy of the scripts that ran up in the layer's state folder, and down
always uses that copy.

**Kinds require, layers provide.** A kind declares what it needs (`npm-global`
requires `node`); a layer declares what it provides (a node runtime layer
provides `node`). Fitout adds the dependency edges, fails the plan with a
suggested fix if nothing provides a requirement, and may add backends it can
set up itself (mise, Flathub) as visible, removable layers.

**One thing per layer.** Three apps are three layers, even if they install
the same way. Fitout batches same-kind layers into one transaction when it
runs, and still logs per layer, so there's never a reason to write a batch.

**Each item lists only what it directly needs.** Fitout sorts the graph: up in
dependency order, down in reverse, cycles are an error. Group by thing, not
by install method: "install node deps" style blocks break as soon as one item
is needed by something outside the block.

```yaml
apps:
  pinta:     { flatpak: com.github.PintaProject.Pinta, tags: [personal] }
tools:
  node:      { mise: node@lts, default: yes }
  forum-cli: { mise: "npm:@mp-lb/forum-cli", needs: [node], tags: [work] }
scripts:
  zsh:       { script: zsh, cleanup: [~/.zcompdump] }
```

## Running a setup

```bash
fitout install                      # everything you choose
fitout install --only apps          # one tag
fitout install --skip personal
fitout uninstall --only zsh         # zsh, and whatever needs it, first
fitout install --dry-run            # show the plan, change nothing
```

**Plan, then execute.**

1. **Plan:** ask every question first: which layers (grouped by section,
   dependencies ticked automatically, `default: yes` pre-ticked, only new
   layers after the first run), update / reinstall / skip for anything
   installed, app data on uninstall.
2. **Show the plan** and confirm once. List manual installs first, so you can
   do them while the rest runs.
3. **Execute** without further questions. If any chosen layer needs root, ask
   for the admin password once at the start and keep sudo unlocked until the
   run ends.

**Flags.** `--dry-run` shows the plan and stops. `--yes` /
`--non-interactive` never ask, never delete app data, use saved answers and
manifest defaults, and fail at once if root is needed and sudo isn't
unlocked. Without a keyboard (a pipe, an agent's shell), anything that would
ask stops before any change with a clear message, never silently.

`--only foo` also brings up what foo needs and shows it in the plan ("node,
needed by forum-cli, not tagged apps"). `--skip foo` also skips what needs
foo, with a message. Never a half install.

**Today in ws-setup:** `fitout apply --file fitout.yaml` for apps, then
`layers/choose.sh` for everything else (plans, unlocks sudo once, executes).
Single layers run directly: `layers/<name>/up.sh`, `down.sh`,
`down.sh --dry-run`.

## Writing a script layer

A script layer is a folder with `up.sh` and `down.sh`. Its state folder
(**today:** `~/.local/state/ws-setup/layers/<name>/`) exists while the layer is
up: up creates it before its first change, down deletes it last.

The rules:

1. **Record before changing.** Before up changes anything, it writes what it
   is about to change (and the old value) to its state folder, so a
   half-finished up can still be undone.
2. **Down reverses exactly that,** and touches nothing it didn't record.
3. **All install data counts,** not just packages: files the package's own
   scripts create outside the package (repo files, `/etc` config, groups,
   symlinks, alternatives), folders the package doesn't own (`/opt/<app>`),
   signing keys dnf imports later, dnf caches, temp folders. Check each new
   file with `rpm -qf`; anything not owned by a package is the layer's job.
   **The benchmark:** snapshot, up, down *without launching the app*, diff.
   It must be empty.
4. **Runtime data is out of scope.** What an app writes once you use it
   (`~/.config/<app>`) is best effort: don't research it per app. Down
   offers a generic scan of what appeared in the usual folders since up
   (default no), and a `cleanup:` list grows as you notice leftovers; down
   can offer to add what the scan finds. **Today:** `lib/app-data.sh`.
5. **Idempotent in every state.**
   - Up on a layer that's up changes nothing unless you choose to.
   - Down on a layer that's down says so and succeeds.
   - A rerun after a run that stopped partway (error, Ctrl-C, failed
     download) finishes the job. Every step checks current state ("still
     installed?", "still exists?"), not the last run's progress.
   - Without a keyboard, stop before any change with a message. **Today:**
     `require_terminal` in `lib/plan.sh`.
6. **Already installed:** update if newer (default yes), reinstall if same
   (default no), otherwise skip. Records from the first up are never
   overwritten. Record packages **by name**, and work out "added" as names
   that weren't installed at all before, read from the recorded text (not by
   querying rpm, or a package Fedora has since updated looks new and down
   removes a system package).
7. **Ask first, confirm once.** Every question comes before the first change.
   Down builds every step, shows them, and asks once; `--dry-run` shows and
   stops, `--yes` skips the question. **Today:** `lib/plan.sh`.
8. **Every change goes through the helper,** never run directly
   (`fitout run <command>`; **today:** `plan_add` + `plan_run`). The helper
   executes the step and appends a line to the log,
   `~/.local/state/fitout/log.jsonl`: time, run, layer, up or down, the step,
   the result. Built-in kinds (`flatpak`, `dnf`, `rpm`, `mise`, `setting`)
   write the same lines, so one run is one history. Never write the log by
   hand and never edit it. It's history only: down reads the state folder,
   not the log.
9. **Verify downloads:** against the vendor's key in a throwaway keyring
   (nothing imported into the system), or the checksum the release publishes.
   Check the package name too. Refuse anything unverified.
10. **Prove it** (next section) before calling a layer done.

## Proving a layer

Snapshot what layers can touch, run up and down, and diff:

```bash
fitout snapshot before
fitout install --only foo        # then check it works
fitout snapshot up
fitout uninstall --only foo --dry-run
fitout uninstall --only foo
fitout snapshot down
diff before down                 # must be empty, apart from dnf's history
```

A snapshot covers: packages and signing keys, repo files, groups, login shell,
`/opt`, `/etc` (two levels), `/usr/bin` links, alternatives, `/usr/local`,
polkit actions, app launchers, systemd units (minus transient ones),
Flatpak remotes and apps, GNOME extensions, dconf, home-folder app data, rc
file hashes, `~/.local/bin`.

**Today:** `bin/snapshot NAME` writes `tmp/snapshots/NAME.txt`.

## Recipes

- **Add a Flatpak app:** an `apps:` entry with `flatpak: <app-id>` (and `ref:`
  for a vendor `.flatpakref`). Prefer apps marked "verified" on Flathub for
  anything sensitive.
- **Add an app that only ships an `.rpm`:** an `rpm` entry with its source
  and verification. Read the package's scripts first
  (`rpm -qp --scripts FILE`) and list what they leave behind. **Today:**
  ws-setup's `kinds/rpm` custom kind (signed files in `~/Downloads`, or GitHub
  releases checked against their sha256), one layer per app.
- **Add an AppImage:** manual for now. It needs no install, but has no
  sandbox and no menu entry; may need `fuse-libs` on Fedora.
- **Add a tool or runtime:** a `mise` entry. **Today:** not yet built.
- **Add something custom:** a `script` layer that follows the rules above.
- **Uninstall everything:** `fitout uninstall`. It also deletes listed junk
  folders (temp, scratch, snapshots). Never list `~/.claude`.

## Known pitfalls

- Removing one app can take a whole stack with it: on Fedora 45, removing
  Boxes removed 150+ virtualisation packages (QEMU, libvirt) and
  `systemd-container`. Always read the full transaction before confirming.

- 1Password's rpm install script adds a dnf repo, `/etc/1password` and two
  groups that `dnf remove` keeps.
- Electron apps' rpm uninstall scripts pass the link instead of the target to
  `update-alternatives --remove`, leaving the alternative registered
  (confirmed with Forum 1.1.40: "/usr/bin/forum-desktop has not been
  configured as an alternative"). Down must run
  `alternatives --remove-all <name>` itself.
- Neither app folder in `/opt` is owned by its package, so rpm can leave it.
- Two Electron apps' rpms can conflict on `/usr/lib/.build-id/…` links for
  their bundled Chromium binaries, and rpm then refuses the whole
  transaction. Build Electron rpms with `_build_id_links none`. Compare file
  lists (`rpm -qpl`) before installing several in one transaction.
- Check signatures with `rpm -K`, not by querying the RSA header tag: EdDSA
  signatures live elsewhere, so a header query can report "(none)" for a
  signed package.
- Many AppImages need FUSE 2 (`fuse-libs`) on Fedora.
- Flathub apps on two Freedesktop runtime versions double the download.
- Fedora 45 keeps its own repo files in `/usr/share/dnf5/repos.d`;
  `/etc/yum.repos.d` holds only third-party repos.
- `pkill -f firefox` from a script kills the script too, since its command
  line contains the word. Match the process name: `pkill -x firefox`.
