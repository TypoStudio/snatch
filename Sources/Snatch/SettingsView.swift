import SwiftUI
import ServiceManagement

// The settings window (SettingsWindowController) hosts these two views as tabs.

private let settingsWidth: CGFloat = 460
private let settingsHeight: CGFloat = 520

// MARK: - 단축키

struct ShortcutsSettingsView: View {
    @ObservedObject var store: GestureStore
    // ObservableObject instead of @State: the Command Line Tools SDK lacks the
    // SwiftUIMacros plugin that @State now requires, so @State fails to build without Xcode.
    @ObservedObject private var loginItem = LoginItem()

    /// Both gestures resolve to the same trigger + modifiers → resize would never fire.
    private var conflict: Bool {
        !store.move.modifiers.isEmpty
            && store.move.modifiers == store.resize.modifiers
            && store.move.trigger == store.resize.trigger
    }

    var body: some View {
        Form {
            Section("창 이동") {
                GestureEditor(config: $store.move)
            }
            Section("창 크기조절") {
                GestureEditor(config: $store.resize)
            }

            if conflict {
                Section {
                    Label("두 제스처의 조합이 같습니다. 크기조절이 동작하지 않으니 다르게 설정하세요.",
                          systemImage: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }

            Section("일반") {
                Toggle("로그인 시 실행", isOn: Binding(
                    get: { loginItem.enabled },
                    set: { setLaunchAtLogin($0) }
                ))
            }

            Section {
                Text("‘마우스 이동’은 버튼 없이 수정자 키만 누른 채 움직입니다. ‘드래그’는 왼쪽 버튼을 누른 채 움직입니다.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: settingsWidth, height: settingsHeight)
    }

    private func setLaunchAtLogin(_ on: Bool) {
        do {
            if on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            NSLog("Snatch: 로그인 항목 변경 실패 - \(error.localizedDescription)")
        }
        loginItem.enabled = (SMAppService.mainApp.status == .enabled)
    }
}

private final class LoginItem: ObservableObject {
    @Published var enabled = SMAppService.mainApp.status == .enabled
}

/// Editor for one gesture: modifier keys + trigger, with a live summary.
struct GestureEditor: View {
    @Binding var config: GestureConfig

    var body: some View {
        LabeledContent("수정자 키") {
            HStack(spacing: 6) {
                modKey("⌃", \.control)
                modKey("⌥", \.option)
                modKey("⇧", \.shift)
                modKey("⌘", \.command)
            }
        }

        Picker("동작", selection: $config.trigger) {
            Text("마우스 이동").tag(GestureTrigger.move)
            Text("드래그").tag(GestureTrigger.drag)
        }
        .pickerStyle(.segmented)

        LabeledContent("현재 조합") {
            Text(summary)
                .foregroundStyle(config.modifiers.isEmpty ? Color.red : Color.secondary)
        }
    }

    private var summary: String {
        guard !config.modifiers.isEmpty else { return "수정자 키를 하나 이상 선택하세요" }
        let trigger = config.trigger == .move ? "마우스 이동" : "드래그"
        return "\(config.modifiers.display) + \(trigger)"
    }

    private func modKey(_ label: String, _ keyPath: WritableKeyPath<Modifiers, Bool>) -> some View {
        let on = config.modifiers[keyPath: keyPath]
        return Button(label) {
            config.modifiers[keyPath: keyPath].toggle()
        }
        .buttonStyle(.bordered)
        .tint(on ? .accentColor : nil)
    }
}

// MARK: - 정보

struct AboutView: View {
    private let githubURL = URL(string: "https://github.com/TypoStudio/snatch")!
    private let bmcURL = URL(string: "https://www.buymeacoffee.com/typ0s2d10")!

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 64, height: 64)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Snatch")
                        .font(.title2).bold()
                    Text(versionText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            Text("창을 어디서든 잡아 이동하고 크기를 조절합니다.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            Divider()

            HStack(spacing: 14) {
                imageLink("github", url: githubURL)
                imageLink("bmc_button", url: bmcURL)
                Spacer()
            }

            Spacer()

            Text(copyright)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(20)
        .frame(width: settingsWidth, height: settingsHeight)
    }

    private func imageLink(_ name: String, url: URL) -> some View {
        Button {
            NSWorkspace.shared.open(url)
        } label: {
            if let image = resourceImage(name) {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 34)
            } else {
                Text(url.host ?? name)
            }
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            if hovering { NSCursor.pointingHand.push() } else { NSCursor.pop() }
        }
    }

    private func resourceImage(_ name: String) -> NSImage? {
        guard let url = resourceBundle.url(forResource: name, withExtension: "png") else { return nil }
        return NSImage(contentsOf: url)
    }

    private var versionText: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "0.1"
        let build = info?["CFBundleVersion"] as? String
        return build.map { "v\(version) (\($0))" } ?? "v\(version)"
    }

    private var copyright: String {
        Bundle.main.infoDictionary?["NSHumanReadableCopyright"] as? String ?? "© TypoStudio"
    }
}
