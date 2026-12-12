#!/usr/bin/env bash
# Build script for Cloudflare Workers Builds: the build image has no zola,
# and Cloudflare does not clone submodules.
set -euo pipefail

# github.com/.../releases/latest redirects to .../releases/tag/<latest tag>
tag=$(curl -fsSLo /dev/null -w '%{url_effective}' https://github.com/getzola/zola/releases/latest)
tag=${tag##*/}
curl -fsSL "https://github.com/getzola/zola/releases/download/${tag}/zola-${tag}-x86_64-unknown-linux-gnu.tar.gz" | tar -xz

git submodule update --init --recursive

# BASE_URL is a Cloudflare build variable; without it, base_url from config.toml is used
./zola build ${BASE_URL:+--base-url "$BASE_URL"}
