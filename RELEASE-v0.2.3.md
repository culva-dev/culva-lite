# Culva Personal 0.2.3

Images (linux/amd64, pinned by digest):

- `ghcr.io/culva-dev/culva-personal:0.2.3-personal@sha256:581ee5e26bace45b3ecc121d9546455b5b3af8676e19d5ff10458ec69799fe8f`
- `ghcr.io/culva-dev/culva-personal-embed:0.2.3-personal@sha256:325f934ba711d39392683cdd349971e9161a395aa42bfdd3be56e6771c342b27`

Built from `culva-dev/culva-core` commit `0221dc669929a09cb3f857e49003e44c70209ca0`
(tag `v0.2.3-personal`).

These images are linux/amd64 and were pushed from the release build host after the
tag-triggered workflow could not write to the org package (the package is not
linked to the repository, so `GITHUB_TOKEN` gets `permission_denied`). They are
not cosign-signed; linking the package to `culva-core` in the org package
settings enables signed workflow releases.

## Changes since 0.2.2

- Personal recall enables absent-term tolerance by default
  (`CULVA_RECALL_ABSENT_TERM_TOLERANCE_ENABLED=true`). A short clue with a
  synonym the stored text never uses (`Alpha supplier quote` against
  `Vendor Alpha quote`, or `owner` against `owns`) can excuse terms no
  candidate carries when other discriminative terms are covered and the dense
  floor is met. Identifiers and proper names stay mandatory.
- Queries with no discriminative terms now fail closed in absent-term
  tolerance instead of passing on the dense floor alone.
- Paired live runs of the Chinese recall fixture with the flag off and on gave
  the same 0.95 positive pass and 1.00 negative refusal (0 leaks).
- The Umbrel compose in `culva-lite` now carries the same directive-clause and
  absent-term tolerance defaults as the root `compose.yml`.

## Upgrading

Pull the new images and run `docker compose up -d`; no new migrations since
0.2.1. Data volumes remain compatible. The embed image still bakes
`BAAI/bge-small-zh-v1.5` (512 dimensions); keep the same model and dimensions
unless you reindex.
