# the app bundle is Docker Desktop.app. The launchd labels, the helper paths
# and the data folder keep the names the binary was built with, which is what
# the uninstall and zap stanzas below have to match.
#
# `version` and `sha256` are rewritten by scripts/sync-cask.sh from a built
# tarball. Run it before the first release, and after every rebuild.
cask "docker-desktop" do
  version "0.3.3"
  sha256 "c8239470bb793384ff379e10cbb8836a704ef4f24deca05cc63884edd990da8a"

  url "https://github.com/nathandaven/homebrew-docker-desktop/releases/download/v#{version}/Docker-Desktop-#{version}-arm64.tar.gz"
  name "Docker Desktop"
  desc "Container runtime that speaks the Docker API, CLI, Compose and buildx"
  homepage "https://github.com/nathandaven/homebrew-docker-desktop"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on arch: :arm64
  depends_on macos: :monterey

  app "Docker Desktop.app"

  # homebrew marks every download quarantined, and Gatekeeper then refuses this
  # bundle: it is signed ad hoc, so there is no notarization ticket to check and
  # the only button it offers is Trash. Clearing the bit after the move is what
  # makes `brew install` enough, with no --no-quarantine to remember.
  # must_succeed: false is load-bearing, since xattr exits 1 when the bit is
  # already gone and the flag without it fails the install.
  postflight_steps do
    run "/usr/bin/xattr",
        args:         ["-dr", "com.apple.quarantine", "{{appdir}}/Docker Desktop.app"],
        must_succeed: false,
        print_stderr: false
  end

  # the window, and the engine agent it starts at login
  uninstall launchctl: [
              "com.docker.docker.agent",
              "dev.kiri.daemon",
            ],
            quit:      "com.docker.docker"

  # `setup --uninstall` takes back what setup added: the PATH lines, the
  # docker context and builder, /var/run/docker.sock, the resolver and the
  # CLI link in /usr/local/bin. Only on zap, since Homebrew runs `uninstall`
  # on reinstall too. It runs first, in one pass, and the launchctl and delete
  # entries are the backup. By the time zap runs, Homebrew may already have
  # moved the app out of /Applications into its own copy, so run whichever
  # binary is there.
  zap early_script: {
        executable:   "/bin/sh",
        args:         [
          "-c",
          'for k in "$@"; do [ -x "$k" ] && exec "$k" setup --uninstall; done',
          "sh",
          "#{appdir}/Docker Desktop.app/Contents/MacOS/Docker Desktop",
          "#{staged_path}/Docker Desktop.app/Contents/MacOS/Docker Desktop",
          "#{appdir}/Docker Desktop.app/Contents/MacOS/kiri",
          "#{staged_path}/Docker Desktop.app/Contents/MacOS/kiri",
        ],
        must_succeed: false,
      },
      launchctl:    [
        "com.docker.docker.socket",
        "com.docker.docker.usb",
        "dev.kiri.docker-socket",
        "dev.kiri.usb",
      ],
      delete:       [
        "/etc/resolver/kiri.local",
        "/Library/LaunchDaemons/com.docker.docker.socket.plist",
        "/Library/LaunchDaemons/com.docker.docker.usb.plist",
        "/Library/PrivilegedHelperTools/com.docker.docker.socket",
        "/Library/PrivilegedHelperTools/com.docker.docker.usb",
        "/Library/PrivilegedHelperTools/com.docker.docker.usb.source",
        "/Library/LaunchDaemons/dev.kiri.docker-socket.plist",
        "/Library/LaunchDaemons/dev.kiri.usb.plist",
        "/Library/PrivilegedHelperTools/dev.kiri.docker-socket",
        "/Library/PrivilegedHelperTools/dev.kiri.usb",
        "/Library/PrivilegedHelperTools/dev.kiri.usb.source",
      ],
      trash:        [
        "~/.kiri",
        "~/Library/Application Support/Kiri",
        "~/Library/Caches/com.docker.docker",
        "~/Library/Caches/Kiri",
        "~/Library/LaunchAgents/dev.kiri.daemon.plist",
        "~/Library/WebKit/com.docker.docker",
      ]

  caveats <<~EOS
    This build is signed ad hoc, not with a Developer ID, and it is not
    notarized. The cask clears the quarantine bit Homebrew puts on its
    downloads, so the installed app opens. A copy that reaches another Mac by
    browser needs Allow Anyway in System Settings, Privacy and Security, and
    copying the app by hand keeps whatever bit it already carries.

    `brew reinstall` and `brew upgrade --greedy` stop the engine, and it will
    not start at login until you open the app again.
  EOS
end
