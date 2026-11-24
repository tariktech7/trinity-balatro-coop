import Foundation

enum SelfTest {
    static func verifyPackage(_ archivePath: String, _ manifestPath: String) -> Int32 {
        let files = FileManager.default
        let root = files.temporaryDirectory.appendingPathComponent("trinity-package-test-\(UUID())")
        defer { try? files.removeItem(at: root) }
        do {
            let installer = Installer(support: root)
            let archive = URL(fileURLWithPath: archivePath)
            let manifest = try JSONDecoder().decode(Installer.Manifest.self, from: Data(contentsOf: URL(fileURLWithPath: manifestPath)))
            try Installer.verify(archive, manifest.sha256)
            let unpacked = root.appendingPathComponent("Actual Package")
            try installer.unpack(archive, into: unpacked, task: SetupTask())
            let pathAlias = root.appendingPathComponent("Alias")
            try files.createSymbolicLink(at: pathAlias, withDestinationURL: unpacked)
            let mod = pathAlias.appendingPathComponent("Trinity")
            try installer.verifyMod(mod, manifest: manifest)

            let extra = unpacked.appendingPathComponent("Trinity/extra.lua")
            try Data("extra".utf8).write(to: extra)
            guard (try? installer.verifyMod(mod, manifest: manifest)) == nil else {
                throw SetupError("Accepted an unlisted mod file.")
            }
            try files.removeItem(at: extra)

            let file = unpacked.appendingPathComponent("Trinity/main.lua")
            let original = try Data(contentsOf: file)
            try Data("changed".utf8).write(to: file)
            guard (try? installer.verifyMod(mod, manifest: manifest)) == nil else {
                throw SetupError("Accepted a changed mod file.")
            }
            try original.write(to: file)
            try files.removeItem(at: file)
            guard (try? installer.verifyMod(mod, manifest: manifest)) == nil else {
                throw SetupError("Accepted a missing mod file.")
            }
            print("PASS: macOS verified the Windows-built mod ZIP and rejected extra, changed and missing files")
            return 0
        } catch {
            fputs("macOS package test: \(error.localizedDescription)\n", stderr)
            return 1
        }
    }

    static func run() -> Int32 {
        let files = FileManager.default
        let root = files.temporaryDirectory.appendingPathComponent("trinity-test-\(UUID())")
        defer { try? files.removeItem(at: root) }
        do {
            try files.createDirectory(at: root, withIntermediateDirectories: true)
            let installer = Installer(support: root)
            func expect(_ success: @autoclosure () throws -> Bool, _ message: String) throws {
                guard try success() else { throw SetupError(message) }
            }

            let ascii = Data("abc".utf8)
            let source = root.appendingPathComponent("source")
            let target = root.appendingPathComponent("target")
            try ascii.write(to: source)
            try Data("old".utf8).write(to: target)
            try expect(try Installer.hash(source) == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", "SHA-256")
            try expect(Installer.safePath("Trinity/main.lua") && !Installer.safePath("../other"), "Archive path validation")
            try expect(Installer.values("path", in: #""path" "/Volumes/Steam Games""#) == ["/Volumes/Steam Games"], "Steam VDF library path")
            try expect(Installer.values("path", in: #""path" "/Volumes/A\"B""#) == ["/Volumes/A\"B"], "Steam VDF escapes")
            try expect(Installer.architectures(Data([0xcf, 0xfa, 0xed, 0xfe, 0x07, 0, 0, 0x01])) == ["x86_64"], "Intel Mach-O")
            try expect(Installer.architectures(Data([0xcf, 0xfa, 0xed, 0xfe, 0x0c, 0, 0, 0x01])) == ["arm64"], "Apple Silicon Mach-O")
            var fat = Data([0xca, 0xfe, 0xba, 0xbe, 0, 0, 0, 2])
            for cpu in [UInt8(0x07), 0x0c] { fat.append(contentsOf: [1, 0, 0, cpu] + Array(repeating: 0, count: 16)) }
            try expect(Installer.architectures(fat) == ["x86_64", "arm64"], "Universal Mach-O")
            try expect(Installer.architectures(Data(fat.prefix(8))).isEmpty, "Truncated Mach-O")

            let change = Installer.Change(source: source, target: target, backupName: "old-file")
            let missing = Installer.Change(source: root.appendingPathComponent("missing"),
                                           target: root.appendingPathComponent("unused"), backupName: "unused")
            let failed = (try? installer.commit([change, missing])) == nil
            try expect(try failed && Data(contentsOf: target) == Data("old".utf8), "Failed staging preserves original")
            try installer.commit([change])
            try expect(try Data(contentsOf: target) == ascii, "Installation applied")
            let backups = try installer.tree(installer.backups).filter { $0.lastPathComponent == "old-file" }
            try expect(!backups.isEmpty, "Backup preserved")
            try expect(Installer.steamOptions.contains("%command%"), "Steam launch option")
            let cancellation = SetupTask()
            cancellation.cancel()
            try expect((try? cancellation.check()) == nil, "Cancellation")
            print("PASS: macOS setup VDF, architecture, integrity, backup and cancellation")
            return 0
        } catch {
            fputs("macOS self-test: \(error.localizedDescription)\n", stderr)
            return 1
        }
    }
}
