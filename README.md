# Kiri for Homebrew, installing Docker Desktop

The Homebrew tap for [nathandaven/kiri](https://github.com/nathandaven/kiri), a
fork of [Kiri](https://github.com/libracoder/kiri) whose app is named Docker
Desktop and carries the `com.docker.docker` bundle identifier.

The tap and the cask keep different names on purpose. Brew files the cask as
`kiri`, so `brew list --cask` prints `kiri` and every upgrade and uninstall uses
that token. The app it drops in place is `/Applications/Docker Desktop.app`.
`brew info` prints the name `Docker Desktop`, taken from the cask's `name` line.
`brew leaves` never lists a cask, since it reports formulae that nothing else
depends on.

## Desktop app (cask)

```sh
brew trust nathandaven/docker-desktop
brew install --cask nathandaven/docker-desktop/kiri
```

Homebrew 7 refuses to load a cask from a tap it has not trusted, so the `trust`
line comes first, once per Mac. Use the full cask name too. `homebrew-cask`
ships a cask called `kiri`, the upstream app, and an unqualified `brew install
--cask kiri` resolves to that one even after this tap is tapped.

The install puts `Docker Desktop.app` in `/Applications`. Opening it runs `kiri
setup`, which adds the `kiri` docker context, links the CLI into your shell
profile and starts the engine at login.

The build is signed ad hoc, not with a Developer ID, and it is not notarized.
`spctl -a` rejects it and Apple does not vouch for it. Homebrew fetches the
tarball with curl, which sets no quarantine bit, and macOS runs unquarantined
apps without asking. Copy it to another Mac by hand and you own that prompt.

## Version and sha256

The cask in this repository carries the version and checksum of one built
tarball. Build and publish first, then point the cask at it:

```sh
cd ~/Developer/github.com/nathandaven/kiri
cargo xtask release                      # target/Docker-Desktop-<version>-arm64.tar.gz
scripts/sync-cask.sh target/Docker-Desktop-<version>-arm64.tar.gz
```

The script reads the version from the file name, writes it and the SHA-256 into
`Casks/kiri.rb`, and prints the `gh release create` command for the tag the cask
expects. The workspace version in `Cargo.toml` is `0.0.0` in a plain checkout,
so bump `[workspace.package] version` before a release, the way
[RELEASES.md](https://github.com/nathandaven/kiri/blob/main/RELEASES.md)
describes for tagged builds.

## Updating

A fork ships no update feed, so the app never updates itself and `brew` owns
every update. After `sync-cask.sh` and a push:

```sh
brew update
brew upgrade --cask kiri
```

`brew upgrade` only moves when the version string changes. For a rebuild of the
same version, `brew reinstall --cask kiri` picks up the new tarball.

## Uninstalling

```sh
brew uninstall --cask kiri          # the app
brew uninstall --zap --cask kiri    # plus setup, images and volumes
```

Zap runs `kiri setup --uninstall` first, which removes the docker context, the
shell profile lines, the resolver and the launchd jobs, then deletes the helper
files. Without `--zap`, the setup side survives, and so does
`~/Library/Application Support/Kiri`, where the images, volumes and VM disk
live.

## Installing next to Docker Desktop

Both apps are `Docker Desktop.app`, so Homebrew refuses to install over an
existing copy. Remove the real one first:

```sh
brew uninstall --cask docker-desktop
```

`brew install --cask --force nathandaven/docker-desktop/kiri` overwrites the
app instead, which leaves Docker Desktop's own uninstaller unable to find it
later.

## Credits

The engine, the guest and the packaging are Kiri, Apache-2.0, from
[libracoder/kiri](https://github.com/libracoder/kiri). Problems with this build
go to [nathandaven/kiri/issues](https://github.com/nathandaven/kiri/issues).
Problems with the tap go here.
