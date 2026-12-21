# Umbrel package (preview)

Files here are a store package, not a dev compose. Migrations are duplicated
from the repository root (`../postgres-*.sql`) because the store ships this
directory alone; re-copy them whenever the migrate script changes (`diff`
against the root copies is enough to spot drift).

Before submitting:

1. ~~Publish multi-arch images and pin them by digest~~ — the `0.2.6-personal`
   tags are in place; append both published digests together at release.
2. Measure peak RSS on a 4 GB Pi. Desktop ceilings are now present
   (`postgres`, `culva-api` and `embedding` 768m; `extraction_worker` 512m,
   each with a 128m reservation), but they are not yet a Pi measurement;
   adjust and record the measured floor after running on the target box.
3. Run `umbrel-test-app` install, restart and upgrade once.
4. The UI has no auth: Umbrel's `app_proxy` is the only gate, and the agent on
   a laptop still needs a route to the box (Tailscale or a reverse proxy) —
   put that step on the first-run page.
