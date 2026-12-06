# Releasing

There are no versions: the builds follow `main`.

- **Latest** (every push to `main`): the `v2` tag moves to the new commit, the `v2` release ("Latest", GitHub's
  latest) gets the build's files, and the images are pushed as `v2`, `main` and `v2-sha-<commit>` (and the same
  with `-musl`). (The `v1` and `v1-dev` releases and images, and the `sha-<commit>` images, are the previous
  version's, built from the `legacy-sqlite` branch, and no longer updated.)
- **Publish** (called by Latest): builds the x86_64 binary twice with cargo-zigbuild and cargo-auditable, which
  embeds the list of crates in it (`mise run package`, web search embedded), linked against glibc 2.28 and static
  (musl, with mimalloc), wraps each in a `FROM scratch` image (the glibc one with glibc's loader and libraries, and
  the `libc6` package's dpkg record for scanners, from Debian), checks both run read-only without capabilities,
  pushes them to `ghcr.io/nikarh/lrclib-mirror` (glibc under the plain tags, musl under the same tags with `-musl`)
  with BuildKit's SBOM and provenance attestations, signs GitHub attestations of the provenance and the SBOM of each
  image (pushed to the registry too) and each archive, writes `SHA256SUMS` and its GPG signature, and uploads them
  with both archives and their SBOMs.

| Asset | Contents |
| --- | --- |
| `lrclib-mirror-x86_64-linux-gnu.tar.gz` | The binary linked against glibc (2.28 or later) |
| `lrclib-mirror-x86_64-linux-musl.tar.gz` | The static binary (musl, with mimalloc) |
| `lrclib-mirror-x86_64-linux-<gnu\|musl>.tar.gz.spdx.json` | The SBOM of each archive (SPDX 2.3 JSON, by Syft): the crates its binary is built from |
| `SHA256SUMS`, `SHA256SUMS.asc` | Checksums of all of the above and their detached GPG signature |

Each archive is flat: `lrclib-mirror`, `LICENSE-MIT`, `LICENSE-APACHE`, `README.md`, and `LICENSE-lrclib`,
`LICENSE-lrclib-homepage`, the MIT licenses of LRCLIB's server (code ported to this crate) and web search
(reimplemented in `web/`).

Dependabot's pull requests (actions, Docker base images) are merged by **Auto-merge** once every required check is
green.

## One-time setup

The workflows act as the GitHub App `nikarh-release-bot` (*Contents* and *Pull requests* read & write), installed on
the repository, to move the release tag and update the release. The `release` environment allows the `main` branch
and holds:

| Secret | Value |
| --- | --- |
| `APP_CLIENT_ID` | The app's client ID |
| `APP_PRIVATE_KEY` | A private key of the app (PEM) |
| `GPG_PRIVATE_KEY` | The armored secret signing key |
| `GPG_PASSPHRASE` | Its passphrase |

## Signing key

`46D28A16740135310E5676BCCEA1A710FEC72835`, ed25519, signing only, expires 2029-11-06. The public key is
`docs/signing-key.asc`.
