# Kite's Release workflow sets the url and sha256 of Kite and of claude-agent-sdk.
class Kite < Formula
  desc "Mac daemon that lets the Kite Android app drive Claude Code"
  homepage "https://github.com/zhan9san/kite"
  url "https://github.com/zhan9san/kite/releases/download/v0.2.11/kite-daemon.tar.gz"
  sha256 "d8828124c5f168436b05efccc50fee4c8834cfd0cdfbfdde8177c67803ab592b"
  license "MIT"

  depends_on :macos
  depends_on "tailcat"

  # Homebrew's node has no bottles for Intel Macs, where building it takes hours,
  # so Kite brings the official Node.js binary.
  resource "node" do
    on_arm do
      url "https://nodejs.org/dist/v24.24.0/node-v24.24.0-darwin-arm64.tar.gz"
      sha256 "a729e07b7a04780eaf657544ab0a6d6c25a64a06f835cbc4caf50d9fe4126e14"
    end
    on_intel do
      url "https://nodejs.org/dist/v24.24.0/node-v24.24.0-darwin-x64.tar.gz"
      sha256 "584e8ea7a28ae61bd74d550c23883026b6febf7c0def35588a0ff62128875272"
    end
  end

  # Anthropic's own license applies to the SDK, so it comes from Anthropic's npm package
  # rather than inside Kite's download. It has no Claude Code in it: Kite runs your own claude.
  resource "claude-agent-sdk" do
    url "https://registry.npmjs.org/@anthropic-ai/claude-agent-sdk/-/claude-agent-sdk-0.3.358.tgz"
    sha256 "9225dc5d70c085f74387293744311aef768bfc2864135832b9dba672921de782"
  end

  def install
    libexec.install "package.json", "dist", "node_modules"
    resource("claude-agent-sdk").stage do
      (libexec/"node_modules/@anthropic-ai/claude-agent-sdk").install Dir["*"]
    end
    resource("node").stage do
      (libexec/"bin").install "bin/node"
      (libexec/"node").install "LICENSE"
    end
    # macOS asks for permissions in the name of the program launchd runs, so the
    # daemon starts through Kite.app instead of node. 0.2.7 and earlier have no Kite.app.
    daemon = ""
    if File.directory?("Kite.app")
      prefix.install "Kite.app"
      daemon = %Q([ "$1" = daemon ] && exec "#{opt_prefix}/Kite.app/Contents/MacOS/Kite" "$@"\n)
    end
    (bin/"kite").write <<~SH
      #!/bin/sh
      #{daemon}exec "#{opt_libexec}/bin/node" "#{opt_libexec}/dist/cli.js" "$@"
    SH
  end

  def caveats
    <<~EOS
      Pair a phone with:
        kite pair
      Homebrew does not restart services on upgrade. After brew upgrade kite, run:
        kite restart
    EOS
  end

  service do
    run [opt_bin/"kite", "daemon"]
    keep_alive true
    process_type :interactive
    log_path var/"log/kite.log"
    error_log_path var/"log/kite.log"
  end

  test do
    assert_equal version.to_s, shell_output("#{bin}/kite version").strip
    assert_match "kite pair", shell_output("#{bin}/kite help")
  end
end
