# Culva Personal 0.2.2

Images (linux/amd64, pinned by digest):

- `ghcr.io/culva-dev/culva-personal:0.2.2-personal@sha256:c6e2f7c4fe25b858b140cc18d1940c66ab5a66c783e14ec4f9a00465a4887674`
- `ghcr.io/culva-dev/culva-personal-embed:0.2.2-personal@sha256:2019d69065c14ca3eaef8971c19d769dde48c014d331921a174ef9d2970e4d02`

Built from `culva-dev/culva-core` commit `69274bb6d839f4832600f8da58e1af78661c34a3`
(tag `v0.2.2-personal`).

These images are linux/amd64 and were pushed from the release build host after the
tag-triggered workflow could not write to the org package (the package is not
linked to the repository, so `GITHUB_TOKEN` gets `permission_denied`). They are
not cosign-signed; linking the package to `culva-core` in the org package
settings enables signed workflow releases.

## Changes since 0.2.1

- Recall: deep source breadth no longer revives a refused answer. When the
  support gate rejected every item, the breadth top-up still appended an
  un-gated span from the selector pool, so an unrelated question over a single
  stored source returned that source as supported on `auto`/`deep` (fast
  refused correctly). The top-up now extends an admitted set and leaves an
  empty set empty.
- Purge receipts are signed by default in `compose.yml`: the purge receipt
  secret and kid fall back to the evidence secret and `evidence-local` kid.
  Empty defaults previously disabled signing.
- The API image ships `scripts/verify_receipt.py`, so `culva-local verify`
  and offline receipt checks work inside the container.
- `bin/culva-local init` reads the configured `CULVA_LOCAL_STATE` file, the
  acceptance script restarts the container of the active Compose project,
  adds a distinct team member, imports with `--repropose-lessons`, and checks
  the negative query at `fast`, `auto` and `deep`.

## Upgrading

Pull the new images and run `docker compose up -d`; no new migrations since
0.2.1. Data volumes remain compatible. The embed image still bakes
`BAAI/bge-small-zh-v1.5` (512 dimensions); keep the same model and dimensions
unless you reindex.
