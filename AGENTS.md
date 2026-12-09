# ws-setup agent notes

Read `README.md` first: it covers the parts of this repo and its commands.

## Making a change

1. Add or change a layer in `fitout.yaml`. Use a generic kind from Fitout's
   registry where one fits; write a kind in `kinds/` only for a recipe specific
   to this setup. `fitout add` adds an app layer for you.
2. Put files a layer copies or reads in `artifacts/`, refer to them relative to
   the repo, and work out user-specific paths when the layer runs.
3. A download that has to be done by hand gets a `user` layer that checks for
   the file in `~/Downloads`, and the install layer `needs` it.
4. Capture only the settings that were asked for, never a whole-machine export,
   and leave settings outside a layer's scope untouched.
5. Every layer must come down cleanly to vanilla Fedora: see "The layer
   contract" in Fitout's spec.
6. Apply it with `fitout install -f fitout.yaml --only <layer>`, then check the
   result in a fresh shell, and in the app itself if it caches its config.
   Prove kinds as described in "When to prove".

## What stays out

- This repo is public. No credentials, account or machine identifiers, or
  private and licensed assets (fonts, for example, come from a private repo
  through the `fonts` kind).
- Logins, as the README says.
- Config that belongs to one project lives in that project.
