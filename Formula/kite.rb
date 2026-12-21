class Kite < Formula
  desc "Mac daemon that lets the Kite Android app drive Claude Code"
  homepage "https://github.com/zhan9san/kite"
  url "https://github.com/zhan9san/kite/archive/refs/tags/v0.2.3.tar.gz"
  sha256 "b9e18615503f7d15170daed213490984b63e509c2c0b9c248db5f79701157d34"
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

  def install
    node = buildpath/"node"
    resource("node").stage { node.install Dir["*"] }
    ENV.prepend_path "PATH", node/"bin"
    cd "daemon" do
      # --omit=optional skips the Claude Code binary bundled with the SDK: Kite runs your own claude.
      system "npm", "ci", "--omit=optional", "--ignore-scripts"
      system "npm", "run", "build"
      system "npm", "prune", "--omit=dev", "--omit=optional"
      libexec.install "package.json", "dist", "node_modules"
    end
    (libexec/"bin").install node/"bin/node"
    (libexec/"node").install node/"LICENSE"
    (bin/"kite").write <<~SH
      #!/bin/sh
      exec "#{opt_libexec}/bin/node" "#{opt_libexec}/dist/cli.js" "$@"
    SH
  end

  def caveats
    <<~EOS
      Pair a phone with:
        kite pair
      Homebrew does not restart services on upgrade. After brew upgrade kite, run:
        brew services restart kite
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
