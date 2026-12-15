# Docker Desktop for Homebrew

A cask that installs `Docker Desktop.app` on Apple Silicon Macs. The app carries
a container engine, the docker CLI, Compose and buildx, so `docker run` works
as soon as you open it.

## Desktop app (cask)

```sh
brew trust nathandaven/docker-desktop
brew install --cask nathandaven/docker-desktop/docker-desktop
```

Homebrew 7 refuses to load a cask from a tap it has not trusted, so the `trust`
line comes first, once per Mac. Use the full cask name everywhere. `homebrew-cask`
ships a cask called `docker-desktop` as well, and an unqualified
`brew install --cask docker-desktop` resolves to that one even after this tap is
tapped.

The install puts `Docker Desktop.app` in `/Applications`. Opening it adds a
docker context, links the CLI into your shell profile and starts the engine at
login.

The build is signed ad hoc, not with a Developer ID, and it is not notarized.
`spctl -a` rejects it and Apple does not vouch for it. Homebrew marks its own
downloads quarantined, and Gatekeeper refuses a quarantined app that has no
ticket to check, offering only the Trash. The cask therefore clears the bit
after it moves the app into place, which is what makes a plain `brew install`
enough.

Homebrew no longer has a `--no-quarantine` flag (`Error: invalid option`). Its
postflight does the same thing today. For a copy that arrived some other way,
such as a tarball unzipped by hand or an app copied off another Mac, clear the
bit yourself:

```sh
xattr -dr com.apple.quarantine "/Applications/Docker Desktop.app"
```

After that the app opens with no prompt, since Gatekeeper only assesses
quarantined files. Reinstalling through `brew` reintroduces the bit and the
postflight clears it again.

## Version and sha256

The cask carries the version and checksum of one built tarball. Build and
publish first, then point the cask at it:

```sh
cd /path/to/the/source/checkout
cargo xtask release                      # target/Docker-Desktop-<version>-arm64.tar.gz
cd ~/Developer/github.com/nathandaven/homebrew-docker-desktop
scripts/sync-cask.sh /path/to/the/source/checkout/target/Docker-Desktop-<version>-arm64.tar.gz
```

The script reads the version from the file name, writes it and the SHA-256 into
`Casks/docker-desktop.rb`, and prints the `gh release create` line for the tag
the cask expects. Bump the workspace version in the source `Cargo.toml` before
the build, or every release will call itself `0.0.0` and `brew` will never see
an upgrade.

## Updating

The app ships no update feed, so it never updates itself and `brew` owns every
update. After `sync-cask.sh` and a push:

```sh
brew update
brew upgrade --cask nathandaven/docker-desktop/docker-desktop
```

`brew upgrade` only moves when the version string changes. For a rebuild of the
same version, `brew reinstall --cask nathandaven/docker-desktop/docker-desktop`
picks up the new tarball.

## Uninstalling

```sh
brew uninstall --cask nathandaven/docker-desktop/docker-desktop          # the app
brew uninstall --zap --cask nathandaven/docker-desktop/docker-desktop    # plus setup, images and volumes
```

Zap runs the app's own `setup --uninstall` first, which removes the docker
context, the shell profile lines, the resolver and the launchd jobs, then
deletes the helper files. Without `--zap`, the setup side survives, and so does
`~/Library/Application Support/Kiri`, where the images, volumes and VM disk
live.

## Installing next to Docker Desktop

Both apps are `Docker Desktop.app`, so Homebrew refuses to install over an
existing copy. Remove the other one first:

```sh
brew uninstall --cask docker-desktop
```

`brew install --cask --force nathandaven/docker-desktop/docker-desktop`
overwrites the app instead, which leaves the other copy's uninstaller unable to
find it later.

## Licence

Apache-2.0, with the licences of the bundled tools alongside it. `LICENSE` and
`NOTICE` sit inside the bundle at `Contents/Resources`, and travel with it
wherever it goes.
