cask "snatch" do
  version "0.4"
  sha256 "27f0809e5ecbbcb23800188eac24ec3f11d9314e53aa71485f19ecaf1a69f052"

  url "https://github.com/TypoStudio/snatch/releases/download/v#{version}/Snatch-#{version}.dmg"
  name "Snatch"
  desc "Move & resize any window from anywhere with a modifier + mouse"
  homepage "https://github.com/TypoStudio/snatch"

  depends_on macos: ">= :ventura"

  app "Snatch.app"

  zap trash: [
    "~/Library/Preferences/com.snatch.app.plist",
  ]

  caveats <<~EOS
    Snatch needs Accessibility permission to move and resize windows.
    Grant it in System Settings → Privacy & Security → Accessibility, then relaunch.
  EOS
end
