# Culva Personal 0.2.6

Images (linux/amd64, pinned by digest):

- `ghcr.io/culva-dev/culva-personal:0.2.6-personal@sha256:bdbd5b158d515440bebce5d4c9b9b67bb6f947c44550f0d9d1b2ba4bb8b844db`
- `ghcr.io/culva-dev/culva-personal-embed:0.2.6-personal@sha256:3617b436830733b75c51c5e2050d8ce7f956a948897c55cc29121c333f38b6ef`

Built from `culva-dev/culva-core` commit `0e5ac385c45bf3fd44a43d18ba51f1e4098745f4`
(tag `v0.2.6-personal`).

These images are linux/amd64 and were pushed from the release build host after the
tag-triggered workflow could not write to the org package (the package is not
linked to the repository, so `GITHUB_TOKEN` gets `permission_denied`). They are
not cosign-signed; linking the package to `culva-core` in the org package
settings enables signed workflow releases.

## Changes since 0.2.5

- `cryptography` 50.0.2 replaces 45.0.7, fixing PYSEC-2026-3552/3553/3554 and
  GHSA-537c-gmf6-5ccf (bundled OpenSSL and PKCS#7 handling).
- The staged Personal wheel depends on plain `psycopg` against system `libpq`
  instead of `psycopg[binary]`; the runtime image still ships Debian `libpq5`
  and pure-Python `psycopg 3.3.10`.

## Upgrading

Pull the new images and run `docker compose up -d`; no new migrations since
0.2.1. Data volumes remain compatible. The embed image still bakes
`BAAI/bge-small-zh-v1.5` (512 dimensions); keep the same model and dimensions
unless you reindex.
