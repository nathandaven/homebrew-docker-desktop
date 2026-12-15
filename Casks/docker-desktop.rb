# the app bundle is Docker Desktop.app. The launchd labels, the helper paths
# and the data folder keep the names the binary was built with, which is what
# the uninstall and zap stanzas below have to match.
#
# `version` and `sha256` are rewritten by scripts/sync-cask.sh from a built
# tarball. Run it before the first release, and after every rebuild.
cask "docker-desktop" do
  version "0.0.0"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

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

  # the window, and the engine agent it starts at login
  uninstall launchctl: "dev.kiri.daemon",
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
          "#{appdir}/Docker Desktop.app/Contents/MacOS/kiri",
          "#{staged_path}/Docker Desktop.app/Contents/MacOS/kiri",
        ],
        must_succeed: false,
      },
      launchctl:    [
        "dev.kiri.docker-socket",
        "dev.kiri.usb",
      ],
      delete:       [
        "/etc/resolver/kiri.local",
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
    notarized. Homebrew downloads it with curl, which adds no quarantine bit,
    so it opens. A copy that picks up the quarantine bit needs Allow Anyway in
    System Settings, Privacy and Security.

    `brew reinstall` and `brew upgrade --greedy` stop the engine, and it will
    not start at login until you open the app again.
  EOS
end
