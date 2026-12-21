# Culva Personal 0.2.4

Images (linux/amd64, pinned by digest):

- `ghcr.io/culva-dev/culva-personal:0.2.4-personal@sha256:fbf4123a79a6e8c63b53e38873122659f51ed984bc282df703749206897e8d24`
- `ghcr.io/culva-dev/culva-personal-embed:0.2.4-personal@sha256:b7cd1aa1301dc369fd8da1d4200168bffcfb4f2dd4bf4b8b1a72b862af871fa0`

Built from `culva-dev/culva-core` commit `d70de179fdf1db6987a428bd744fc3b04447be6d`
(tag `v0.2.4-personal`).

These images are linux/amd64 and were pushed from the release build host after the
tag-triggered workflow could not write to the org package (the package is not
linked to the repository, so `GITHUB_TOKEN` gets `permission_denied`). They are
not cosign-signed; linking the package to `culva-core` in the org package
settings enables signed workflow releases.

## Changes since 0.2.3

- Personal owner CLI: `culva lesson-propose` submits a lesson proposal for a
  partition (`--evidence`, `--supersedes`, `--applies-to` optional) alongside
  `lesson-list` and `lesson-review`. Previously only a delegated hosted writer
  could propose lessons.
- Real-agent tests for Personal now inject the Personal Compose recall
  defaults, and new scenario coverage records case handoff, delegated team
  handoff and lesson reuse.

## Upgrading

Pull the new images and run `docker compose up -d`; no new migrations since
0.2.1. Data volumes remain compatible. The embed image still bakes
`BAAI/bge-small-zh-v1.5` (512 dimensions); keep the same model and dimensions
unless you reindex.
