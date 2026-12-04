import Foundation
import AppKit

// Headless modes for the in-game updater. One JSON file is the only output;
// no window is created and the mod reads the file from Balatro's save directory.
enum Headless {
    static func run(_ args: [String]) -> Int32 {
        guard args.count >= 3 else { return 1 }
        let mode = args[1], output = URL(fileURLWithPath: args[2])
        func newer(_ latest: String, _ installed: String) -> Bool {
            func numbers(_ text: String) -> [Int] {
                var base = text.hasPrefix("v") ? String(text.dropFirst()) : text
                if let dash = base.firstIndex(of: "-") { base = String(base[..<dash]) }
                return base.split(separator: ".").map { Int($0) ?? 0 }
            }
            let left = numbers(latest), right = numbers(installed)
            for index in 0..<3 {
                let a = index < left.count ? left[index] : 0
                let b = index < right.count ? right[index] : 0
                if a != b { return a > b }
            }
            return false
        }
        let installer = Installer()
        let task = SetupTask()
        func write(_ value: [String: Any]) {
            if let data = try? JSONSerialization.data(withJSONObject: value, options: []) {
                try? data.write(to: output, options: .atomic)
            }
        }
        func value(_ name: String) -> String? {
            guard let index = args.firstIndex(of: name), index + 1 < args.count else { return nil }
            return args[index + 1]
        }
        func workspace() throws -> URL {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("trinity-update-\(UUID().uuidString)")
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            return url
        }
        func balatroRunning() -> Bool {
            NSWorkspace.shared.runningApplications.contains {
                $0.localizedName == "Balatro" || $0.bundleURL?.lastPathComponent == "Balatro.app"
            }
        }
        write(["schema": 1, "ok": false, "state": "running"])
        do {
            switch mode {
            case "--check-update":
                var release: Installer.Release
                var privateAccess = false
                do { release = try installer.latest(try workspace(), cli: nil, task: task) }
                catch {
                    guard installer.loggedIn else { write(["schema": 1, "ok": false, "needsLogin": true]); return 2 }
                    let work = try workspace()
                    release = try installer.latest(work, cli: try installer.githubCli(work, task: task).path, task: task)
                    privateAccess = true
                }
                let installed = installer.installedVersion
                let latest = release.tag_name
                write(["schema": 1, "ok": true, "needsLogin": false, "release": latest, "installed": installed,
                       "available": newer(latest, installed), "private": privateAccess])
                return 0
            case "--login-update":
                try installer.login(task: task, deviceCode: { code in
                    write(["schema": 1, "ok": false, "state": "login", "code": code])
                })
                write(["schema": 1, "ok": true, "state": "login"])
                return 0
            case "--apply-update":
                var waited = 0.0
                while balatroRunning() {
                    if waited > 600 { throw SetupError("Balatro wurde nicht beendet.") }
                    Thread.sleep(forTimeInterval: 0.5); waited += 0.5
                }
                guard let game = value("--game").map({ URL(fileURLWithPath: $0) }) ?? installer.detectGame() else {
                    throw SetupError("Balatro fehlt. Über Steam installieren.")
                }
                let animeArg = value("--include-anime")
                let anime = animeArg == nil ? installer.animeDefault : animeArg != "false"
                let message = try installer.install(game, includeAnime: anime, task: task) { text in
                    write(["schema": 1, "ok": false, "state": "running", "message": text])
                }
                write(["schema": 1, "ok": true, "state": "installed", "message": message])
                NSWorkspace.shared.open(URL(string: "steam://rungameid/\(Installer.appID)")!)
                return 0
            default:
                return 1
            }
        } catch {
            // The mod quits before an apply, so never leave the player outside the game.
            if mode == "--apply-update" {
                NSWorkspace.shared.open(URL(string: "steam://rungameid/\(Installer.appID)")!)
            }
            write(["schema": 1, "ok": false, "state": "error", "error": error.localizedDescription])
            return 1
        }
    }
}