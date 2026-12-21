# Culva Personal 0.2.5

Images (linux/amd64, pinned by digest):

- `ghcr.io/culva-dev/culva-personal:0.2.5-personal@sha256:395060e53617bdb9c391bd21bd996833a545b71447a07d24851d22bfaaf7f803`
- `ghcr.io/culva-dev/culva-personal-embed:0.2.5-personal@sha256:e77fa3c2f1efdd4178972af5991b8022623bf5a0fc443ee062bce90859673b16`

Built from `culva-dev/culva-core` commit `64a3d014642c9200ded139ecde7ecb73784d975c`
(tag `v0.2.5-personal`).

These images are linux/amd64 and were pushed from the release build host after the
tag-triggered workflow could not write to the org package (the package is not
linked to the repository, so `GITHUB_TOKEN` gets `permission_denied`). They are
not cosign-signed; linking the package to `culva-core` in the org package
settings enables signed workflow releases.

## Changes since 0.2.4

- The runtime images no longer ship the bundled `psycopg-binary` wheel. They
  install Debian `libpq5` and run pure-Python `psycopg 3.3.10` against the
  system libpq, so the image's third-party licenses are the Debian package
  copyright files that ship inside the image.
- The runtime image ships `scripts/verify_receipt.py`, so purge receipts can be
  verified offline inside the container.
- The image build switches Debian apt sources to HTTPS for the `libpq5`
  install.

## Upgrading

Pull the new images and run `docker compose up -d`; no new migrations since
0.2.1. Data volumes remain compatible. The embed image still bakes
`BAAI/bge-small-zh-v1.5` (512 dimensions); keep the same model and dimensions
unless you reindex.
