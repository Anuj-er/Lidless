class Lidless < Formula
  desc "Tiny menu-bar app that keeps your Mac awake with the lid closed"
  homepage "https://github.com/Anuj-er/Lidless"
  url "https://github.com/Anuj-er/Lidless/archive/refs/tags/v2.0.0.tar.gz"
  version "2.0.0"
  sha256 "REPLACE_WITH_TARBALL_SHA256"
  license "MIT"

  depends_on :macos
  depends_on xcode: ["15.0", :build]

  def install
    system "swiftc", "-O", "main.swift", "-o", "Lidless"
    system "./Lidless", "--self-test"
    app = prefix/"Lidless.app/Contents"
    (app/"MacOS").mkpath
    (app/"MacOS").install "Lidless"
    (app/"Info.plist").write <<~PLIST
      <?xml version="1.0" encoding="UTF-8"?>
      <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
      <plist version="1.0">
      <dict>
        <key>CFBundleName</key><string>Lidless</string>
        <key>CFBundleIdentifier</key><string>com.anuj.lidless</string>
        <key>CFBundleVersion</key><string>#{version}</string>
        <key>CFBundleShortVersionString</key><string>#{version}</string>
        <key>CFBundleExecutable</key><string>Lidless</string>
        <key>LSUIElement</key><true/>
        <key>LSMinimumSystemVersion</key><string>13.0</string>
      </dict>
      </plist>
    PLIST
    bin.write_exec_script prefix/"Lidless.app/Contents/MacOS/Lidless"
  end

  def caveats
    <<~EOS
      One-time setup so Lidless can run pmset without a password:
        echo "$USER ALL=(root) NOPASSWD: /usr/bin/pmset" | sudo tee /etc/sudoers.d/lidless
        sudo chmod 440 /etc/sudoers.d/lidless
      Launch the menu-bar app:
        open #{prefix}/Lidless.app
    EOS
  end

  test do
    system bin/"lidless", "--self-test"
  end
end
