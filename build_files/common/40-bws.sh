#!/bin/bash
# Install the Bitwarden Secrets Manager CLI (bws) used by bws-sync.service

set -ouex pipefail

install -d -m 0700 /etc/bws-sync

# renovate: datasource=github-releases depName=bitwarden/sdk-sm
BWS_VERSION=bws-v2.1.0
case "$(uname -m)" in
  x86_64)  BWS_TARGET=x86_64-unknown-linux-musl ;;
  aarch64) BWS_TARGET=aarch64-unknown-linux-musl ;;
  *) echo "Unsupported architecture: $(uname -m)" >&2; exit 1 ;;
esac

BWS_RELEASE=${BWS_VERSION#bws-v}
BWS_ZIP="bws-${BWS_TARGET}-${BWS_RELEASE}.zip"
BWS_SUMS="bws-sha256-checksums-${BWS_RELEASE}.txt"
BWS_URL="https://github.com/bitwarden/sdk-sm/releases/download/${BWS_VERSION}"
WORKDIR=$(mktemp -d)
cd "$WORKDIR"

curl -fsSL -O "${BWS_URL}/${BWS_ZIP}"
curl -fsSL -O "${BWS_URL}/${BWS_SUMS}"

# bws releases aren't signed, so this checks the zip against the release's own checksums file:
# it catches corrupt or truncated downloads, not a tampered release. No hashes live in this repo.
# Match the exact filename so a missing entry fails instead of being skipped
grep -E "^[0-9a-f]{64}  ${BWS_ZIP}\$" "$BWS_SUMS" | sha256sum -c -

# unzip isn't in the base image; python3 is (uCore pulls it in with tuned)
python3 -I -m zipfile -e "$BWS_ZIP" out
install -m 0755 out/bws /usr/bin/bws

cd /
rm -rf "$WORKDIR"
