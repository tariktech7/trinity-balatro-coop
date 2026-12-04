import AppKit
import SwiftUI

@main
struct SetupApp: App {
    init() {
        let args = CommandLine.arguments
        if args.contains("--self-test") { exit(SelfTest.run()) }
        if args.count == 4, args[1] == "--verify-package" {
            exit(SelfTest.verifyPackage(args[2], args[3]))
        }
        if args.count >= 3, ["--check-update", "--login-update", "--apply-update"].contains(args[1]) {
            exit(Headless.run(args))
        }
    }

    var body: some Scene {
        WindowGroup("TRINITY Setup") {
            SetupView().frame(minWidth: 580, minHeight: 450)
        }
        .windowResizability(.contentSize)
    }
}

final class SetupModel: ObservableObject {
    let installer = Installer()
    @Published var game = ""
    @Published var includeAnime = true
    @Published var status = "Bereit."
    @Published var busy = false
    @Published var deviceCode: String?
    @Published var connected = false
    private var task: SetupTask?

    init() {
        game = UserDefaults.standard.string(forKey: "gameFolder") ?? installer.detectGame()?.path ?? ""
        includeAnime = installer.animeDefault
        connected = installer.loggedIn
    }

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = game.isEmpty ? installer.steam : URL(fileURLWithPath: game)
        panel.message = "Wähle den Steam-Spielordner oder Balatro.app."
        guard panel.runModal() == .OK, let selection = panel.url else { return }
        game = selection.lastPathComponent == "Balatro.app" ? selection.deletingLastPathComponent().path : selection.path
    }

    func cancel() {
        task?.cancel()
    }

    func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    func run(_ operation: @escaping (Installer, SetupTask, @escaping (String) -> Void) throws -> String) {
        guard task == nil else { return }
        let active = SetupTask()
        let installer = self.installer
        task = active
        busy = true
        status = "Bitte warten …"
        DispatchQueue.global(qos: .userInitiated).async {
            let result = Result {
                try operation(installer, active) { text in
                    DispatchQueue.main.async { self.status = text }
                }
            }
            DispatchQueue.main.async {
                switch result {
                case let .success(message): self.status = message
                case let .failure(error): self.status = error.localizedDescription
                }
                self.deviceCode = nil
                self.connected = installer.loggedIn
                self.task = nil
                self.busy = false
            }
        }
    }

    func login() {
        run { installer, task, progress in
            progress("GitHub-Anmeldung vorbereiten …")
            try installer.login(task: task) { code in
                DispatchQueue.main.async {
                    self.deviceCode = code
                    self.copy(code)
                    let devicePage = URL(string: "https://github.com/login/device")!
                    self.status = NSWorkspace.shared.open(devicePage)
                        ? "Einmalcode im Browser bestätigen."
                        : "github.com/login/device öffnen und Einmalcode bestätigen."
                }
            }
            return "Mit GitHub verbunden."
        }
    }

    func check() {
        run { installer, task, _ in try installer.check(task: task) }
    }

    func install() {
        let path = game.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !path.isEmpty else { status = "Bitte zuerst den Balatro-Ordner auswählen."; return }
        let url = URL(fileURLWithPath: path).resolvingSymlinksInPath()
        let anime = includeAnime
        run { installer, task, progress in
            let result = try installer.install(url, includeAnime: anime, task: task, progress: progress)
            DispatchQueue.main.async {
                UserDefaults.standard.set(url.path, forKey: "gameFolder")
                self.copy(Installer.steamOptions)
            }
            return result
        }
    }

    func showBackups() {
        do {
            try installer.makeDirectory(installer.backups)
            NSWorkspace.shared.open(installer.backups)
        } catch { status = error.localizedDescription }
    }
}

struct SetupView: View {
    @StateObject private var model = SetupModel()
    private let accent = Color(red: 0.0, green: 0.42, blue: 0.34)

    var body: some View {
        VStack(alignment: .leading, spacing: 17) {
            VStack(alignment: .leading, spacing: 2) {
                Text("TRINITY").font(.system(size: 36, weight: .heavy)).foregroundStyle(accent)
                Text("Installer für Balatro auf Steam").foregroundStyle(.secondary)
            }
            GroupBox("Balatro-Ordner") {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        TextField("Spielordner wählen", text: $model.game)
                            .textFieldStyle(.roundedBorder)
                            .accessibilityLabel("Balatro-Ordner")
                        Button("Auswählen", action: model.chooseFolder)
                    }
                    Toggle("Anime-Kartenpaket installieren", isOn: $model.includeAnime)
                        .toggleStyle(.checkbox)
                }.padding(.vertical, 8)
            }.disabled(model.busy)

            HStack {
                Button(model.connected ? "GitHub-Konto wechseln" : "Mit GitHub anmelden", action: model.login)
                Link("Steam / Balatro", destination: URL(string: "https://store.steampowered.com/app/2379780/Balatro/")!)
                Button("Backups", action: model.showBackups)
            }.disabled(model.busy)
            if let code = model.deviceCode {
                Text("GitHub-Code: \(code) · kopiert").textSelection(.enabled)
            } else {
                Text(model.connected ? "Mit GitHub verbunden" : "GitHub-Zugang für private Releases")
                    .font(.callout).foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Einmalig in Steam unter Balatro → Eigenschaften → Startoptionen einfügen.")
                    .font(.callout).foregroundStyle(.secondary)
                HStack {
                    Button("Steam-Startoption kopieren") {
                        model.copy(Installer.steamOptions)
                        model.status = "Startoption kopiert."
                    }
                    Link("Steam öffnen", destination: URL(string: "steam://open/games")!)
                }.disabled(model.busy)
            }

            Spacer(minLength: 0)
            Divider()
            Text(model.status).fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("Installieren / Aktualisieren", action: model.install)
                    .buttonStyle(.borderedProminent)
                    .tint(accent)
                    .disabled(model.busy)
                Button("Update prüfen", action: model.check).disabled(model.busy)
                if model.busy {
                    ProgressView().controlSize(.small)
                    Button("Abbrechen", action: model.cancel)
                }
            }
        }.padding(24)
    }
}
