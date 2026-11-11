cask "claude-usage-bar" do
  version "0.1.1"
  sha256 "9bbcd903159581fd1fa2a50cb7bb6ab411a374b0e988232469d06cc39c0e5c9c"

  url "https://github.com/zhan9san/claude-usage-bar/releases/download/v#{version}/ClaudeUsageBar-v#{version}.zip"
  name "Claude Usage Bar"
  desc "Menu bar app that shows Claude subscription usage"
  homepage "https://github.com/zhan9san/claude-usage-bar"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on arch: :arm64
  depends_on macos: :sonoma

  app "Claude Usage Bar.app"

  # The app is ad-hoc signed and not notarized, so Gatekeeper would refuse
  # to open it while the download quarantine flag is set.
  postflight_steps do
    run "/usr/bin/xattr",
        args:           ["-dr", "com.apple.quarantine", "{{appdir}}/Claude Usage Bar.app"],
        writable_paths: ["Claude Usage Bar.app"],
        writable_base:  :appdir
  end

  uninstall quit: "io.github.zhan9san.claude-usage-bar"

  zap trash: "~/Library/Preferences/io.github.zhan9san.claude-usage-bar.plist"
end
