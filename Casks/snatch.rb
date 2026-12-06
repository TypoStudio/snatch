cask "snatch" do
  version "0.4"
  sha256 "c46c6b26ebc9e68e4e250d560947bc6c2fe8a220b4ca980e9aca244cca7cd6ba"

  url "https://github.com/TypoStudio/snatch/releases/download/v#{version}/Snatch-#{version}.dmg"
  name "Snatch"
  desc "Move & resize any window from anywhere with a modifier + mouse"
  homepage "https://github.com/TypoStudio/snatch"

  depends_on macos: :ventura

  app "Snatch.app"

  zap trash: [
    "~/Library/Preferences/com.snatch.app.plist",
  ]

  caveats <<~EOS
    Snatch needs Accessibility permission to move and resize windows.
    Grant it in System Settings → Privacy & Security → Accessibility, then relaunch.
  EOS
end
