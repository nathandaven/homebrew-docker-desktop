#!/bin/sh
# Rewrites the cask's version and sha256 from a release tarball built by
# `cargo xtask release`, so the tap and the artifact cannot disagree.
#
#   scripts/sync-cask.sh target/Docker-Desktop-0.3.4-arm64.tar.gz
#
# then commit, push, and `brew update` on any Mac that installs from the tap.
set -eu

cask=$(dirname "$0")/../Casks/kiri.rb
tar=${1:?usage: scripts/sync-cask.sh <Docker-Desktop-<version>-arm64.tar.gz>}

[ -f "$tar" ] || { echo "no such file: $tar" >&2; exit 1; }
base=$(basename "$tar")
version=$(printf '%s' "$base" | sed -n 's/^Docker-Desktop-\(.*\)-arm64\.tar\.gz$/\1/p')

if [ -z "$version" ]; then
    echo "$base is not named Docker-Desktop-<version>-arm64.tar.gz" >&2
    echo "the cask reads its version from that name, and the release tag must match" >&2
    exit 1
fi

sha=$(shasum -a 256 "$tar" | cut -d' ' -f1)

V=$version S=$sha perl -0pi -e 's/^  version ".*"$/  version "$ENV{V}"/m; s/^  sha256 ".*"$/  sha256 "$ENV{S}"/m' "$cask"

echo "cask now: version $version, sha256 $sha"
echo
echo "next:"
echo "  gh release create v$version --repo nathandaven/kiri --title v$version $tar"
echo "  brew audit --cask --online $(cd "$(dirname "$cask")/.." && pwd)/Casks/kiri.rb"
echo "  git add -A && git commit -m 'docker-desktop $version' && git push"
