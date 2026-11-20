using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Reflection;
using System.Threading;

namespace TrinityInstaller {
    static class SelfTests {
        static int passed;
        static void Check(bool condition, string name) { if (!condition) throw new Exception("FAIL: " + name); passed++; }
        static void Reject(Action action, string name) { bool rejected = false; try { action(); } catch { rejected = true; } Check(rejected, name); }
        static void Write(string root, string relative, string value) { string path = Installer.Child(root, relative); Directory.CreateDirectory(Path.GetDirectoryName(path)); File.WriteAllText(path, value); }
        static void Zip(string file, string name, string value, int attributes = 0) {
            using (var archive = ZipFile.Open(file, ZipArchiveMode.Create)) { var entry = archive.CreateEntry(name); entry.ExternalAttributes = attributes; using (var writer = new StreamWriter(entry.Open())) writer.Write(value); }
        }
        public static int Run(string resultPath) {
            string root = Path.Combine(Path.GetTempPath(), "trinity-csharp-tests-" + Guid.NewGuid().ToString("N")); Directory.CreateDirectory(root);
            try {
                string exe = Assembly.GetExecutingAssembly().Location;
                Check(!Assembly.GetExecutingAssembly().GetReferencedAssemblies().Any(a => a.Name.IndexOf("Automation", StringComparison.OrdinalIgnoreCase) >= 0), "no PowerShell dependency");
                Check(Assembly.GetExecutingAssembly().GetManifestResourceNames().SequenceEqual(new[] {"dependencies.json"}), "only dependency pins embedded, no scripts");
                string hashFile = Path.Combine(root, "hash.txt"); File.WriteAllText(hashFile, "verified"); Installer.Verify(hashFile, Installer.Hash(hashFile)); Check(true, "valid SHA-256 accepted");
                Reject(delegate { Installer.Verify(hashFile, new string('0', 64)); }, "bad hash rejected");
                var cache = new Installer(delegate { }, Path.Combine(root, "home")); string cachedOutput = Path.Combine(root, "cached.zip"), cachedHash = Installer.Hash(hashFile);
                cache.Remember(cachedHash, hashFile); Check(cache.Cached(cachedHash, cachedOutput) && Installer.Hash(cachedOutput) == cachedHash, "verified cache reuse");
                File.WriteAllText(Path.Combine(cache.Home, "packages", cachedHash + ".zip"), "tampered"); Check(!cache.Cached(cachedHash, cachedOutput), "tampered cache rejected");
                Check(!File.Exists(Path.Combine(cache.Home, "packages", cachedHash + ".zip")), "corrupt cached package removed");
                Reject(delegate { SteamSignature.Verify(exe); }, "unsigned installer rejected as Steam setup");
                Reject(delegate { Installer.Child(root, "..\\escape"); }, "parent path rejected");
                Reject(delegate { Installer.DeleteTree(root, Path.GetDirectoryName(root)); }, "deletion outside workspace rejected");
                foreach (string name in new[] {"../escape.txt", "C:/escape.txt", "nested/../../escape.txt"}) {
                    string zip = Path.Combine(root, Guid.NewGuid().ToString("N") + ".zip"); Zip(zip, name, "bad");
                    Reject(delegate { Installer.SafeExtract(zip, Path.Combine(root, "unzip")); }, "archive traversal rejected");
                }
                string linked = Path.Combine(root, "link.zip"); Zip(linked, "link", "target", unchecked((int)0xA0000000));
                Reject(delegate { Installer.SafeExtract(linked, Path.Combine(root, "unzip")); }, "zip symlink rejected");
                string good = Path.Combine(root, "good.zip"); Zip(good, "nested/good.txt", "good"); Installer.SafeExtract(good, Path.Combine(root, "good")); Check(File.ReadAllText(Path.Combine(root, "good", "nested", "good.txt")) == "good", "safe extraction");
                string pkg = Path.Combine(root, "pkg"); Write(pkg, "Trinity/Trinity.json", "{\"version\":\"test\"}"); Write(pkg, "Trinity/main.lua", "return true");
                var files = Directory.GetFiles(Path.Combine(pkg, "Trinity")).Select(p => new Dictionary<string, object> { {"path", "Trinity/" + Path.GetFileName(p)}, {"sha256", Installer.Hash(p)} }).ToArray();
                var manifest = new Dictionary<string, object> {{"modVersion", "test"}, {"files", files}};
                Installer.ValidatePackage(pkg, manifest); Check(true, "complete package verified");
                Write(pkg, "Trinity/extra.lua", "unlisted"); Reject(delegate { Installer.ValidatePackage(pkg, manifest); }, "unlisted package file rejected"); File.Delete(Path.Combine(pkg, "Trinity", "extra.lua"));
                Write(pkg, "Trinity/main.lua", "changed"); Reject(delegate { Installer.ValidatePackage(pkg, manifest); }, "changed package file rejected");
                string art = Path.Combine(root, "art");
                Check(Installer.IncludeAnimeByDefault(art), "fresh install includes optional anime pack by default");
                foreach (string path in Installer.AnimeFiles) Write(art, path, "anime sheet");
                Write(art, "assets/1x/regular_jokers.png", "regular Joker sheet");
                Installer.ApplyAnimeChoice(art, true);
                Check(Installer.IncludeAnimeByDefault(art), "opt-in keeps all anime textures");
                Installer.ApplyAnimeChoice(art, false);
                Check(Installer.AnimeFiles.All(path => !File.Exists(Installer.Child(art, path))), "opt-out removes every anime texture");
                Check(!Installer.IncludeAnimeByDefault(art), "opt-out remains selected when installer reopens");
                Check(File.Exists(Installer.Child(art, "assets/1x/regular_jokers.png")), "regular artwork remains installed");
                string game = Path.Combine(root, "game"), mods = Path.Combine(root, "mods"), source = Path.Combine(root, "source"), smods = Path.Combine(root, "smods");
                Write(game, "Balatro.exe", "original game canary"); Write(mods, "OtherMod/main.lua", "other mod canary"); Write(root, "save.jkr", "solo canary"); Write(source, "main.lua", "new mod"); Write(smods, "src/main.lua", "new framework"); Write(root, "loader.dll", "new loader");
                string gameHash = Installer.Hash(Path.Combine(game, "Balatro.exe"));
                Installer.Transaction(game, mods, source, smods, Path.Combine(root, "loader.dll"), Path.Combine(root, "fresh-backup"), 0);
                Check(File.ReadAllText(Path.Combine(mods, "Trinity", "main.lua")) == "new mod", "fresh mod installation");
                Check(File.ReadAllText(Path.Combine(game, "winmm.dll")) == "new loader", "fresh loader installation");
                Write(source, "main.lua", "updated mod"); Write(smods, "src/main.lua", "updated framework"); Write(root, "loader.dll", "updated loader");
                string backup = Path.Combine(root, "update-backup"); Installer.Transaction(game, mods, source, smods, Path.Combine(root, "loader.dll"), backup, 0);
                Check(File.ReadAllText(Path.Combine(backup, "Trinity", "main.lua")) == "new mod", "old mod backed up");
                Check(File.ReadAllText(Path.Combine(backup, "Steamodded", "src", "main.lua")) == "new framework", "old framework backed up");
                Check(File.ReadAllText(Path.Combine(backup, "winmm.dll")) == "new loader", "old loader backed up");
                Write(source, "main.lua", "must rollback");
                for (int phase = 1; phase <= 3; phase++) {
                    int failure = phase;
                    Reject(delegate { Installer.Transaction(game, mods, source, smods, Path.Combine(root, "loader.dll"), Path.Combine(root, "failure-" + failure), failure); }, "injected transaction failure");
                    Check(File.ReadAllText(Path.Combine(mods, "Trinity", "main.lua")) == "updated mod", "mod rollback");
                    Check(File.ReadAllText(Path.Combine(mods, "Steamodded", "src", "main.lua")) == "updated framework", "framework rollback");
                    Check(File.ReadAllText(Path.Combine(game, "winmm.dll")) == "updated loader", "loader rollback");
                }
                Check(Installer.Hash(Path.Combine(game, "Balatro.exe")) == gameHash, "original game unchanged");
                Check(File.ReadAllText(Path.Combine(mods, "OtherMod", "main.lua")) == "other mod canary", "unrelated mod unchanged");
                Check(File.ReadAllText(Path.Combine(root, "save.jkr")) == "solo canary", "save unchanged");
                Check(!Directory.GetDirectories(mods, ".*-*").Any(), "transaction staging cleaned");
                string blocked = Path.Combine(root, "Blocked.cs"), blockedExe = Path.Combine(root, "Blocked.exe");
                File.WriteAllText(blocked, "class Blocked { static void Main() { System.Threading.Thread.Sleep(30000); } }");
                string compiler = Path.Combine(System.Runtime.InteropServices.RuntimeEnvironment.GetRuntimeDirectory(), "csc.exe");
                using (var p = Process.Start(new ProcessStartInfo(compiler, "/nologo /out:\"" + blockedExe + "\" \"" + blocked + "\"") {UseShellExecute = false, CreateNoWindow = true})) { p.WaitForExit(); if (p.ExitCode != 0) throw new Exception("Test process compilation failed"); }
                var watch = Stopwatch.StartNew(); Reject(delegate { Installer.RunCli(blockedExe, new string[0], null, CancellationToken.None, 500); }, "bounded child process"); Check(watch.Elapsed < TimeSpan.FromSeconds(5), "deadline enforced");
                File.WriteAllText(resultPath, "PASS: " + passed + " native C# installer checks. No runtime scripts or PowerShell dependency."); return 0;
            } catch (Exception e) { File.WriteAllText(resultPath, e.ToString()); return 1; }
            finally { Installer.DeleteTree(Path.GetTempPath(), root); }
        }
        public static int Network(string resultPath) {
            try { var installer = new Installer(delegate { }); File.WriteAllText(resultPath, installer.Check(true, CancellationToken.None)); return 0; }
            catch (Exception e) { File.WriteAllText(resultPath, e.ToString()); return 1; }
        }
        public static int Install(string game, string resultPath) {
            try { var installer = new Installer(delegate(string message) { File.AppendAllText(resultPath + ".progress", message + Environment.NewLine); }); File.WriteAllText(resultPath, installer.Install(game, true, CancellationToken.None)); return 0; }
            catch (Exception e) { File.WriteAllText(resultPath, e.ToString()); return 1; }
        }
    }
}
