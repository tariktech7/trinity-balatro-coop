import AppKit
import CryptoKit
import Darwin
import Foundation

struct SetupError: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

final class SetupTask {
    private let lock = NSLock()
    private var cancelled = false
    private var process: Process?

    func cancel() {
        lock.lock()
        defer { lock.unlock() }
        cancelled = true
        if let process, process.isRunning { process.terminate() }
    }

    func check() throws {
        lock.lock()
        defer { lock.unlock() }
        if cancelled { throw SetupError("Abgebrochen.") }
    }

    func start(_ child: Process) throws {
        lock.lock()
        defer { lock.unlock() }
        if cancelled { throw SetupError("Abgebrochen.") }
        try child.run()
        process = child
    }

    func finish() {
        lock.lock()
        defer { lock.unlock() }
        process = nil
    }
}

struct Installer {
    static let repo = "JoyBoyra/trinity-balatro-coop"
    static let steamOptions = "/bin/bash ./trinity-launch.sh %command%"
    static let anime = ["assets/1x/anime_faces.png", "assets/1x/anime_faces_hc.png",
                        "assets/2x/anime_faces.png", "assets/2x/anime_faces_hc.png"]
    static let appID = "2379780"
    let fm = FileManager.default
    let support: URL
    let resources: URL

    init(support: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support"),
         resources: URL = Bundle.main.resourceURL!) {
        self.support = support
        self.resources = resources
    }

    var home: URL { support.appendingPathComponent("TRINITY Setup") }
    var mods: URL { support.appendingPathComponent("Balatro/Mods") }
    var backups: URL { home.appendingPathComponent("Backups") }
    var steam: URL { support.appendingPathComponent("Steam") }
    var loginMarker: URL { home.appendingPathComponent("github-enabled") }
    var loggedIn: Bool { fm.fileExists(atPath: loginMarker.path) }
    var installedVersion: String {
        guard let data = try? Data(contentsOf: mods.appendingPathComponent("Trinity/Trinity.json")),
              let metadata = try? JSONDecoder().decode(ModMetadata.self, from: data) else { return "–" }
        return metadata.version
    }

    var animeDefault: Bool {
        let trinity = mods.appendingPathComponent("Trinity")
        return !fm.fileExists(atPath: trinity.path) ||
            Self.anime.allSatisfy { fm.fileExists(atPath: trinity.appendingPathComponent($0).path) }
    }

    struct Pinned: Decodable {
        let url: URL
        let sha256: String
    }
    struct Dependencies: Decodable {
        let lovely: [String: Pinned]
        let githubCli: [String: Pinned]
    }
    struct SharedDependencies: Decodable { let steamodded: Pinned }
    struct ModMetadata: Decodable { let version: String }
    struct Release: Decodable {
        let tag_name: String
        let draft: Bool
        let assets: [Asset]
        struct Asset: Decodable {
            let id: UInt64
            let name: String
            let digest: String?
            let browser_download_url: URL
        }
    }
    struct Manifest: Decodable {
        let schema: Int
        let modVersion: String
        let packageAsset: String
        let sha256: String
        let files: [Entry]
        struct Entry: Decodable { let path: String; let sha256: String }
    }

    static var hostArchitecture: String {
        #if arch(arm64)
        return "arm64"
        #else
        return "x86_64"
        #endif
    }

    static func values(_ key: String, in text: String) -> [String] {
        let key = NSRegularExpression.escapedPattern(for: key)
        let expression = try! NSRegularExpression(pattern: #""\#(key)"\s+"((?:\\.|[^"\\])*)""#)
        return expression.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { match in
            Range(match.range(at: 1), in: text).map {
                String(text[$0]).replacingOccurrences(of: "\\\"", with: "\"")
                    .replacingOccurrences(of: "\\\\", with: "\\")
            }
        }
    }

    func detectGame() -> URL? {
        let config = steam.appendingPathComponent("steamapps/libraryfolders.vdf")
        let text = (try? String(contentsOf: config, encoding: .utf8)) ?? ""
        let libraries = [steam] + Self.values("path", in: text).filter { $0.hasPrefix("/") }.map { URL(fileURLWithPath: $0) }
        for library in libraries {
            let apps = library.appendingPathComponent("steamapps")
            guard let manifest = try? String(contentsOf: apps.appendingPathComponent("appmanifest_\(Self.appID).acf"), encoding: .utf8),
                  let folder = Self.values("installdir", in: manifest).first,
                  !folder.isEmpty, !folder.contains("/"), folder != ".", folder != ".." else { continue }
            let game = apps.appendingPathComponent("common").appendingPathComponent(folder)
            if (try? gameExecutable(game)) != nil { return game }
        }
        return nil
    }

    func gameExecutable(_ game: URL) throws -> URL {
        let app = game.appendingPathComponent("Balatro.app")
        guard let bundle = Bundle(url: app), let executable = bundle.executableURL,
              fm.isExecutableFile(atPath: executable.path) else {
            throw SetupError("Wähle den Steam-Spielordner, der Balatro.app enthält.")
        }
        return executable
    }

    static func architectures(_ data: Data) -> Set<String> {
        guard data.count >= 8 else { return [] }
        func word(_ offset: Int, little: Bool) -> UInt32 {
            var bytes = (0..<4).map { UInt32(data[offset + $0]) }
            if little { bytes.reverse() }
            return bytes.reduce(0) { ($0 << 8) | $1 }
        }
        func name(_ word: UInt32) -> String? {
            switch word {
            case 0x01000007: return "x86_64"
            case 0x0100000c: return "arm64"
            default: return nil
            }
        }
        let magic = word(0, little: false)
        switch magic {
        case 0xfeedfacf, 0xcffaedfe:
            return Set([name(word(4, little: magic == 0xcffaedfe))].compactMap { $0 })
        case 0xcafebabe, 0xcafebabf:
            let stride = magic == 0xcafebabf ? 32 : 20
            let slices = Int(word(4, little: false))
            guard slices <= (data.count - 8) / stride else { return [] }
            return Set((0..<slices).compactMap { name(word(8 + $0 * stride, little: false)) })
        default: return []
        }
    }

    func makeDirectory(_ url: URL) throws {
        try fm.createDirectory(at: url, withIntermediateDirectories: true)
    }

    func withWorkspace<T>(_ action: (URL) throws -> T) throws -> T {
        try makeDirectory(home)
        let lockFD = Darwin.open(home.appendingPathComponent("installer.lock").path, O_CREAT | O_RDWR | O_NOFOLLOW, 0o600)
        guard lockFD >= 0 else { throw SetupError("Setup-Sperre konnte nicht geöffnet werden.") }
        defer { Darwin.close(lockFD) }
        guard flock(lockFD, LOCK_EX | LOCK_NB) == 0 else { throw SetupError("TRINITY Setup arbeitet bereits.") }
        let temp = fm.temporaryDirectory.appendingPathComponent("trinity-\(UUID().uuidString)")
        try fm.createDirectory(at: temp, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? fm.removeItem(at: temp) }
        return try action(temp)
    }

    static func hash(_ file: URL) throws -> String {
        let input = try FileHandle(forReadingFrom: file)
        defer { try? input.close() }
        var hash = SHA256()
        while let data = try input.read(upToCount: 1 << 20), !data.isEmpty { hash.update(data: data) }
        return hash.finalize().map { String(format: "%02x", $0) }.joined()
    }

    static func verify(_ file: URL, _ expected: String) throws {
        guard expected.range(of: #"^[a-fA-F0-9]{64}$"#, options: .regularExpression) != nil,
              try hash(file) == expected.lowercased() else {
            throw SetupError("Prüfsumme stimmt nicht: \(file.lastPathComponent).")
        }
    }

    @discardableResult
    func run(_ executable: String, _ args: [String], task: SetupTask, output: URL? = nil,
             gh: Bool = false, progress: ((String) -> Void)? = nil) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = args
        process.standardInput = FileHandle.nullDevice
        var environment = ProcessInfo.processInfo.environment
        if gh {
            let config = home.appendingPathComponent("GitHub")
            try makeDirectory(config)
            for key in ["GH_TOKEN", "GITHUB_TOKEN", "GH_ENTERPRISE_TOKEN", "GITHUB_ENTERPRISE_TOKEN", "GH_HOST", "GH_DEBUG"] {
                environment.removeValue(forKey: key)
            }
            environment["GH_CONFIG_DIR"] = config.path
            environment["GH_NO_UPDATE_NOTIFIER"] = "1"
            environment["GH_NO_EXTENSION_UPDATE_NOTIFIER"] = "1"
            environment["GH_PROMPT_DISABLED"] = "1"
            environment["BROWSER"] = "/usr/bin/open"
        }
        process.environment = environment
        let pipe = Pipe()
        let writer: FileHandle?
        if let output {
            guard fm.createFile(atPath: output.path, contents: nil) else { throw SetupError("Download-Datei konnte nicht erstellt werden.") }
            writer = try FileHandle(forWritingTo: output)
            process.standardOutput = writer
        } else {
            writer = nil
            process.standardOutput = pipe
        }
        process.standardError = pipe
        defer { try? writer?.close() }
        try task.start(process)
        defer { task.finish() }
        var data = Data()
        var line = Data()
        while true {
            let chunk = pipe.fileHandleForReading.availableData
            if chunk.isEmpty { break }
            data.append(chunk)
            if let progress {
                line.append(chunk)
                while let newline = line.firstIndex(of: 10) {
                    progress(String(decoding: line[..<newline], as: UTF8.self))
                    line.removeSubrange(...newline)
                }
            }
        }
        process.waitUntilExit()
        try task.check()
        guard process.terminationStatus == 0 else {
            throw SetupError(gh ? "GitHub-Anfrage fehlgeschlagen. Prüfe die Anmeldung und den Repository-Zugriff."
                             : "Vorgang fehlgeschlagen (\(URL(fileURLWithPath: executable).lastPathComponent), \(process.terminationStatus)).")
        }
        return String(decoding: data, as: UTF8.self)
    }

    func download(_ url: URL, to file: URL, task: SetupTask) throws {
        guard url.scheme == "https", let host = url.host, ["github.com", "api.github.com"].contains(host) else {
            throw SetupError("Unerwartete Download-Adresse.")
        }
        try run("/usr/bin/curl", ["--disable", "--fail", "--silent", "--show-error", "--location", "--proto", "=https",
                                 "--connect-timeout", "20", "--max-time", "180", "--user-agent", "TrinityMacSetup/1.0",
                                 url.absoluteString], task: task, output: file)
    }

    static func safePath(_ name: String) -> Bool {
        let trimmed = name.hasSuffix("/") ? String(name.dropLast()) : name
        return !trimmed.isEmpty && !trimmed.contains("\\") && !trimmed.contains(":") &&
            trimmed.split(separator: "/", omittingEmptySubsequences: false).allSatisfy { !$0.isEmpty && $0 != "." && $0 != ".." }
    }

    func unpack(_ file: URL, into destination: URL, tar: Bool = false, task: SetupTask) throws {
        let tool = tar ? "/usr/bin/tar" : "/usr/bin/unzip"
        let entries = try run(tool, [tar ? "-tzf" : "-Z1", file.path], task: task)
        let names = entries.split(separator: "\n").map { String($0).hasPrefix("./") ? String($0.dropFirst(2)) : String($0) }
        guard !names.isEmpty, names.allSatisfy({ $0.isEmpty || Self.safePath($0) }) else { throw SetupError("Ungültiger Archivpfad.") }
        try makeDirectory(destination)
        try run(tool, tar ? ["-xzf", file.path, "-C", destination.path] : ["-q", file.path, "-d", destination.path], task: task)
        let items = try tree(destination)
        guard try items.allSatisfy({ try $0.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink == false }) else {
            throw SetupError("Unerwartete symbolische Links im Archiv.")
        }
    }

    func tree(_ folder: URL) throws -> [URL] {
        var failed: Error?
        guard let iterator = fm.enumerator(at: folder, includingPropertiesForKeys: [.isSymbolicLinkKey, .isRegularFileKey],
                                           errorHandler: { _, error in failed = error; return false }) else {
            throw SetupError("Dateiliste konnte nicht gelesen werden.")
        }
        let result = iterator.compactMap { $0 as? URL }
        if let failed { throw failed }
        return result
    }

    func githubCli(_ workspace: URL, task: SetupTask) throws -> URL {
        let configured = try JSONDecoder().decode(Dependencies.self, from: Data(contentsOf: resources.appendingPathComponent("dependencies.json")))
        guard let pin = configured.githubCli[Self.hostArchitecture] else { throw SetupError("GitHub CLI fehlt für diesen Mac.") }
        let cache = home.appendingPathComponent("github-cli-\(pin.sha256).zip")
        if (try? Self.verify(cache, pin.sha256)) == nil {
            let fresh = workspace.appendingPathComponent("github-cli.zip")
            try download(pin.url, to: fresh, task: task)
            try Self.verify(fresh, pin.sha256)
            if fm.fileExists(atPath: cache.path) { try fm.removeItem(at: cache) }
            try fm.copyItem(at: fresh, to: cache)
        }
        let dir = workspace.appendingPathComponent("cli")
        try unpack(cache, into: dir, task: task)
        let binaries = try tree(dir).filter { $0.lastPathComponent == "gh" && fm.isExecutableFile(atPath: $0.path) }
        guard binaries.count == 1 else { throw SetupError("GitHub CLI wurde nicht gefunden.") }
        return binaries[0]
    }

    func login(task: SetupTask, deviceCode: @escaping (String) -> Void) throws {
        try withWorkspace { workspace in
            let cli = try githubCli(workspace, task: task).path
            try run(cli, ["auth", "login", "--hostname", "github.com", "--git-protocol", "https", "--web", "--skip-ssh-key"],
                    task: task, gh: true, progress: { line in
                if let range = line.range(of: #"\b[A-Z0-9]{4}-[A-Z0-9]{4}\b"#, options: .regularExpression) {
                    deviceCode(String(line[range]))
                }
            })
            _ = try latest(workspace, cli: cli, task: task)
            try Data().write(to: loginMarker, options: .atomic)
        }
    }

    func latest(_ workspace: URL, cli: String?, task: SetupTask) throws -> Release {
        let route = "repos/\(Self.repo)/releases?per_page=30"
        let file = workspace.appendingPathComponent("releases.json")
        if let cli { try run(cli, ["api", "--hostname", "github.com", route], task: task, output: file, gh: true) }
        else {
            do { try download(URL(string: "https://api.github.com/\(route)")!, to: file, task: task) }
            catch {
                try task.check()
                throw SetupError("Release nicht erreichbar. Für private Releases zuerst mit GitHub anmelden.")
            }
        }
        let releases = try JSONDecoder().decode([Release].self, from: Data(contentsOf: file))
        guard let release = releases.first(where: { !$0.draft && $0.assets.contains { $0.name == "TRINITY-release.json" } }) else {
            throw SetupError("Kein installierbares Release verfügbar.")
        }
        return release
    }

    func asset(_ name: String, from release: Release, to file: URL, cli: String?, expected: String? = nil, task: SetupTask) throws {
        guard let asset = release.assets.first(where: { $0.name == name }) else { throw SetupError("Release-Datei fehlt: \(name).") }
        let digest = asset.digest.flatMap { $0.hasPrefix("sha256:") ? String($0.dropFirst(7)) : nil }
        guard let hash = digest ?? expected, expected == nil || hash.lowercased() == expected?.lowercased() else {
            throw SetupError("Fehlende oder widersprüchliche Release-Prüfsummen.")
        }
        if let cli {
            try run(cli, ["api", "--hostname", "github.com", "repos/\(Self.repo)/releases/assets/\(asset.id)",
                          "-H", "Accept: application/octet-stream"], task: task, output: file, gh: true)
        } else { try download(asset.browser_download_url, to: file, task: task) }
        try Self.verify(file, hash)
    }

    func check(task: SetupTask) throws -> String {
        try withWorkspace { workspace in
            let cli = try loggedIn ? githubCli(workspace, task: task).path : nil
            let release = try latest(workspace, cli: cli, task: task)
            return "Verfügbar: \(release.tag_name) · Installiert: \(installedVersion)"
        }
    }
}

extension Installer {
    func selectArchitecture(_ executable: URL) throws -> String {
        let slices = Self.architectures(try Data(contentsOf: executable, options: .mappedIfSafe))
        if slices.contains(Self.hostArchitecture) { return Self.hostArchitecture }
        if Self.hostArchitecture == "arm64", slices.contains("x86_64") { return "x86_64" }
        throw SetupError("Balatro enthält keine unterstützte Mac-Architektur.")
    }

    func verifyMod(_ folder: URL, manifest: Manifest) throws {
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .isDirectoryKey, .isSymbolicLinkKey]
        // macOS can spell the same temporary root as /var or /private/var.
        // The path enumerator gives us paths relative to the root directly.
        guard let entries = fm.enumerator(atPath: folder.path) else {
            throw SetupError("Der Mod-Ordner konnte nicht gelesen werden.")
        }
        var actual: Set<String> = []
        for case let relative as String in entries {
            guard Self.safePath(relative) else { throw SetupError("Ungültiger Mod-Dateipfad.") }
            let values = try folder.appendingPathComponent(relative).resourceValues(forKeys: keys)
            guard values.isSymbolicLink == false, values.isRegularFile == true || values.isDirectory == true else {
                throw SetupError("Unerwarteter Dateityp im Mod-Paket: \(relative).")
            }
            if values.isRegularFile == true { actual.insert("Trinity/" + relative) }
        }
        let expected = Set(manifest.files.map(\.path))
        guard actual == expected, expected.count == manifest.files.count,
              expected.contains("Trinity/Trinity.json"), expected.contains("Trinity/main.lua"),
              expected.contains("Trinity/lovely.toml") else {
            throw SetupError("Der Inhalt des Mod-Pakets stimmt nicht mit dem Release überein.")
        }
        for item in manifest.files {
            guard Self.safePath(item.path) else { throw SetupError("Ungültiger Mod-Dateipfad.") }
            try Self.verify(folder.appendingPathComponent(String(item.path.dropFirst("Trinity/".count))), item.sha256)
        }
        let metadata = try JSONDecoder().decode(ModMetadata.self, from: Data(contentsOf: folder.appendingPathComponent("Trinity.json")))
        guard metadata.version == manifest.modVersion else { throw SetupError("Die Mod-Version stimmt nicht mit dem Release überein.") }
    }

    func checkClosed(_ game: URL) throws {
        let app = game.appendingPathComponent("Balatro.app").resolvingSymlinksInPath()
        let active = NSWorkspace.shared.runningApplications.contains {
            $0.bundleURL?.resolvingSymlinksInPath() == app || $0.localizedName == "Balatro"
        }
        if active { throw SetupError("Bitte Balatro schließen und erneut versuchen.") }
    }

    // Updates must not depend on the unzipped setup staying where the user left it.
    func persistHelper() -> String {
        guard let source = Bundle.main.executableURL else { return "" }
        let folder = support.appendingPathComponent("TRINITY Setup")
        let target = folder.appendingPathComponent("TRINITY Setup")
        if source.path == target.path { return target.path }
        do {
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: target.path) { try FileManager.default.removeItem(at: target) }
            try FileManager.default.copyItem(at: source, to: target)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: target.path)
            return target.path
        } catch { return source.path }
    }
    func install(_ game: URL, includeAnime: Bool, task: SetupTask, progress: (String) -> Void) throws -> String {
        try withWorkspace { workspace in
            try checkClosed(game)
            let arch = try selectArchitecture(gameExecutable(game))
            let dependencies = try JSONDecoder().decode(Dependencies.self, from: Data(contentsOf: resources.appendingPathComponent("dependencies.json")))
            let shared = try JSONDecoder().decode(SharedDependencies.self, from: Data(contentsOf: resources.appendingPathComponent("windows-dependencies.json")))
            guard let lovely = dependencies.lovely[arch] else { throw SetupError("Lovely fehlt für diese Balatro-Architektur.") }
            progress("Release und Voraussetzungen laden …")
            let cli = try loggedIn ? githubCli(workspace, task: task).path : nil
            let release = try latest(workspace, cli: cli, task: task)
            let manifestFile = workspace.appendingPathComponent("release.json")
            try asset("TRINITY-release.json", from: release, to: manifestFile, cli: cli, task: task)
            let manifest = try JSONDecoder().decode(Manifest.self, from: Data(contentsOf: manifestFile))
            guard manifest.schema == 1, manifest.packageAsset == "TRINITY-\(manifest.modVersion).zip",
                  Self.safePath(manifest.packageAsset), "v" + manifest.modVersion == release.tag_name else {
                throw SetupError("Ungültiges Release-Manifest.")
            }
            let modZip = workspace.appendingPathComponent("mod.zip")
            try asset(manifest.packageAsset, from: release, to: modZip, cli: cli, expected: manifest.sha256, task: task)
            let package = workspace.appendingPathComponent("package")
            try unpack(modZip, into: package, task: task)
            let trinity = package.appendingPathComponent("Trinity")
            try verifyMod(trinity, manifest: manifest)
            if !includeAnime {
                for name in Self.anime {
                    let file = trinity.appendingPathComponent(name)
                    if fm.fileExists(atPath: file.path) { try fm.removeItem(at: file) }
                }
            }

            let smods = try unpackPinned(shared.steamodded, name: "smods", in: workspace, tar: false, task: task)
            let branches = try fm.contentsOfDirectory(at: smods, includingPropertiesForKeys: nil)
                .filter { fm.fileExists(atPath: $0.appendingPathComponent("src/game_object.lua").path) }
            let loader = try unpackPinned(lovely, name: "lovely", in: workspace, tar: true, task: task)
            let dylibs = try tree(loader).filter { $0.lastPathComponent == "liblovely.dylib" }
            guard branches.count == 1, dylibs.count == 1,
                  Self.architectures(try Data(contentsOf: dylibs[0], options: .mappedIfSafe)).contains(arch) else {
                throw SetupError("Lovely oder Steamodded haben ein unerwartetes Archivlayout.")
            }
            try makeDirectory(mods)
            let existing = try fm.contentsOfDirectory(at: mods, includingPropertiesForKeys: nil)
                .filter { fm.fileExists(atPath: $0.appendingPathComponent("src/game_object.lua").path) }
            guard existing.count <= 1 else { throw SetupError("Mehrere Steamodded-Installationen gefunden. Belasse nur eine im Mods-Ordner.") }
            let architectureFile = workspace.appendingPathComponent("architecture")
            try arch.write(to: architectureFile, atomically: true, encoding: .utf8)
            let targets = [
                Change(source: trinity, target: mods.appendingPathComponent("Trinity"), backupName: "Trinity"),
                Change(source: branches[0], target: existing.first ?? mods.appendingPathComponent("Steamodded"), backupName: "Steamodded"),
                Change(source: dylibs[0], target: game.appendingPathComponent("liblovely.dylib"), backupName: "liblovely.dylib"),
                Change(source: resources.appendingPathComponent("launch.sh"), target: game.appendingPathComponent("trinity-launch.sh"), backupName: "trinity-launch.sh"),
                Change(source: architectureFile, target: game.appendingPathComponent("trinity-architecture.txt"), backupName: "trinity-architecture.txt")
            ]
            progress("Dateien geprüft. Installation wird gesichert …")
            try checkClosed(game)
            try task.check()
            try commit(targets)
            // The mod reads this file from Balatro's save directory to launch the updater.
            let updaterFolder = support.appendingPathComponent("Balatro/Trinity")
            try? fm.createDirectory(at: updaterFolder, withIntermediateDirectories: true)
            let updater: [String: Any] = ["schema": 1, "helper": persistHelper(),
                                          "tag": release.tag_name, "version": manifest.modVersion, "repository": Self.repo]
            if let data = try? JSONSerialization.data(withJSONObject: updater, options: [.sortedKeys]) {
                try? data.write(to: updaterFolder.appendingPathComponent("updater.json"), options: .atomic)
            }
            let rosetta = arch != Self.hostArchitecture ? " Intel-Spielversion: macOS benötigt dafür Rosetta." : ""
            return "TRINITY \(manifest.modVersion) installiert.\(rosetta) Steam-Startoption übernehmen und in Steam starten."
        }
    }

    func unpackPinned(_ pin: Pinned, name: String, in workspace: URL, tar: Bool, task: SetupTask) throws -> URL {
        let archive = workspace.appendingPathComponent(name + (tar ? ".tar.gz" : ".zip"))
        let destination = workspace.appendingPathComponent(name)
        try download(pin.url, to: archive, task: task)
        try Self.verify(archive, pin.sha256)
        try unpack(archive, into: destination, tar: tar, task: task)
        return destination
    }

    struct Change {
        let source: URL
        let target: URL
        let backupName: String
    }

    func commit(_ changes: [Change]) throws {
        let id = UUID().uuidString
        let backup = backups.appendingPathComponent(id)
        try makeDirectory(backup)
        let staged = changes.map { change in
            let parent = change.target.deletingLastPathComponent()
            return (change: change, next: parent.appendingPathComponent(".trinity-next-\(id)-\(change.backupName)"),
                    old: parent.appendingPathComponent(".trinity-old-\(id)-\(change.backupName)"))
        }
        var committed = false
        defer {
            for item in staged {
                try? fm.removeItem(at: item.next)
                if committed { try? fm.removeItem(at: item.old) }
            }
        }
        for item in staged {
            try fm.copyItem(at: item.change.source, to: item.next)
            if fm.fileExists(atPath: item.change.target.path) {
                try fm.copyItem(at: item.change.target, to: backup.appendingPathComponent(item.change.backupName))
            }
        }
        var touched: [(Change, URL?)] = []
        do {
            for item in staged {
                let existing = fm.fileExists(atPath: item.change.target.path)
                if existing { try fm.moveItem(at: item.change.target, to: item.old) }
                touched.append((item.change, existing ? item.old : nil))
                try fm.moveItem(at: item.next, to: item.change.target)
            }
            committed = true
        } catch {
            var rollbackFailed = false
            for (change, old) in touched.reversed() {
                do {
                    if fm.fileExists(atPath: change.target.path) { try fm.removeItem(at: change.target) }
                    if let old { try fm.moveItem(at: old, to: change.target) }
                } catch { rollbackFailed = true }
            }
            if rollbackFailed { throw SetupError("Installation unterbrochen. Die Originaldateien liegen in Backups/\(id).") }
            throw error
        }
    }
}
