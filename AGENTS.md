# computer-setup

`README.md` describes this repo and its commands. Fitout's own docs are built
in: `fitout docs`.

## Conventions

- Each thing on the machine is one layer in `fitout.yaml`. Layers use generic
  kinds from Fitout's registry; `kinds/` holds only kinds specific to this
  setup.
- Files that layers copy or read live in `artifacts/`, referenced relative to
  the manifest. User-specific paths are worked out when a layer runs.
- A download done by hand is a `user` layer that checks for the file in
  `~/Downloads`; the layer that installs it `needs` it.
- Comments in `fitout.yaml` say why a layer is set up or placed the way it is.
- The repo is public, so it holds no credentials or private or licensed
  assets. Those are fetched at run time (fonts come from a private repo
  through the `fonts` kind). Our own names, such as Forum store slugs, are
  fine.

## Applying one layer

```bash
fitout install -f fitout.yaml --only <layer>
```

## Tests

The VM tests in `tests/vm/` (see the README) are slow and need a base VM.
Run them only when asked to; they're not part of checking an ordinary
change.
