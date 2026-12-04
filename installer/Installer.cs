using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Net;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using Microsoft.Win32;

namespace TrinityInstaller {
    sealed class Installer {
        public const string Repository = "JoyBoyra/trinity-balatro-coop";
        public readonly string Home, BackupRoot;
        readonly Action<string> report;
        readonly Dictionary<string, object> dependencies;
        static readonly JavaScriptSerializer Json = new JavaScriptSerializer { MaxJsonLength = 8 * 1024 * 1024 };
        public Installer(Action<string> output, string home = null) {
            Home = home ?? Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "TrinityInstaller");
            BackupRoot = Path.Combine(Home, "backups"); report = output ?? delegate { };
            using (var input = typeof(Installer).Assembly.GetManifestResourceStream("dependencies.json"))
            using (var reader = new StreamReader(input)) dependencies = Parse(reader.ReadToEnd());
            ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;
        }
        public static Dictionary<string, object> Parse(string text) { return Json.Deserialize<Dictionary<string, object>>(text); }
        public static string Serialize(object value) { return Json.Serialize(value); }
        internal static string S(IDictionary<string, object> d, string key) { object value; return d.TryGetValue(key, out value) && value != null ? Convert.ToString(value) : ""; }
        internal static Dictionary<string, object> D(IDictionary<string, object> d, string key) { object value; if (!d.TryGetValue(key, out value) || !(value is Dictionary<string, object>)) throw new Exception("Ungültiges Release-Feld: " + key); return (Dictionary<string, object>)value; }
        internal static IEnumerable<Dictionary<string, object>> Items(object value) { var list = value as IEnumerable; if (list == null || value is string) throw new Exception("Ungültige Release-Liste."); foreach (object entry in list) { var d = entry as Dictionary<string, object>; if (d == null) throw new Exception("Ungültiger Release-Eintrag."); yield return d; } }
        public static string Hash(string path) { using (var input = File.OpenRead(path)) using (var sha = SHA256.Create()) return BitConverter.ToString(sha.ComputeHash(input)).Replace("-", "").ToLowerInvariant(); }
        public static void Verify(string path, string expected) { if (!Regex.IsMatch(expected ?? "", "^[a-fA-F0-9]{64}$") || !Hash(path).Equals(expected, StringComparison.OrdinalIgnoreCase)) throw new Exception("SHA-256-Prüfung fehlgeschlagen. Das Paket wird nicht installiert."); }
        public static string Child(string root, string relative) {
            string parent = Path.GetFullPath(root).TrimEnd(Path.DirectorySeparatorChar) + Path.DirectorySeparatorChar;
            string target = Path.GetFullPath(Path.Combine(parent, relative.Replace('/', Path.DirectorySeparatorChar)));
            if (!target.StartsWith(parent, StringComparison.OrdinalIgnoreCase)) throw new Exception("Unsicherer Dateipfad abgewiesen.");
            return target;
        }
        public static void SafeExtract(string zip, string destination) {
            Directory.CreateDirectory(destination); long total = 0;
            using (var archive = ZipFile.OpenRead(zip)) {
                if (archive.Entries.Count > 15000) throw new Exception("Archiv enthält zu viele Dateien.");
                foreach (var entry in archive.Entries) {
                    string name = entry.FullName.Replace('/', '\\');
                    if (Regex.IsMatch(name, @"(^[\\/]|:|(^|[\\/])\.\.([\\/]|$))") || ((entry.ExternalAttributes >> 16) & 0xF000) == 0xA000) throw new Exception("Unsicherer Archiveintrag.");
                    string target = Child(destination, name); total += entry.Length;
                    if (total > 400L * 1024 * 1024 || entry.Length > 128L * 1024 * 1024) throw new Exception("Archivgrößenlimit überschritten.");
                    if (name.EndsWith("\\")) { Directory.CreateDirectory(target); continue; }
                    Directory.CreateDirectory(Path.GetDirectoryName(target)); entry.ExtractToFile(target, false);
                }
            }
        }
        static IWebProxy DownloadProxy() {
            string setting = Environment.GetEnvironmentVariable("HTTPS_PROXY");
            if (String.IsNullOrWhiteSpace(setting)) return WebRequest.DefaultWebProxy;
            var uri = new Uri(setting); var proxy = new WebProxy(uri);
            if (!String.IsNullOrEmpty(uri.UserInfo)) {
                var parts = uri.UserInfo.Split(new[] {':'}, 2);
                proxy.Credentials = new NetworkCredential(Uri.UnescapeDataString(parts[0]), parts.Length > 1 ? Uri.UnescapeDataString(parts[1]) : "");
            }
            return proxy;
        }
        // Direct Windows networking. No shell, remote scripts or insecure redirects.
        public void Download(string url, string destination, CancellationToken cancel) {
            for (int attempt = 1; attempt <= 3; attempt++) {
                cancel.ThrowIfCancellationRequested();
                try {
                    using (var deadline = CancellationTokenSource.CreateLinkedTokenSource(cancel)) {
                        deadline.CancelAfter(TimeSpan.FromMinutes(3)); Uri uri = new Uri(url);
                        for (int redirects = 0; redirects <= 8; redirects++) {
                            if (uri.Scheme != "https") throw new Exception("Nur HTTPS-Downloads sind erlaubt.");
                            var request = (HttpWebRequest)WebRequest.Create(uri);
                            request.Timeout = request.ReadWriteTimeout = 45000; request.AllowAutoRedirect = false;
                            request.UserAgent = "TrinityInstaller/2.2.1"; request.Proxy = DownloadProxy();
                            using (deadline.Token.Register(request.Abort))
                            using (var response = (HttpWebResponse)request.GetResponse()) {
                                int status = (int)response.StatusCode;
                                string location = response.Headers[HttpResponseHeader.Location];
                                if (status >= 300 && status < 400 && !String.IsNullOrEmpty(location)) { uri = new Uri(uri, location); continue; }
                                if (status < 200 || status >= 300) throw new Exception("Download-Server meldet HTTP " + status + ".");
                                if (response.ContentLength > 400L * 1024 * 1024) throw new Exception("Downloadgroessenlimit ueberschritten.");
                                using (var source = response.GetResponseStream())
                                using (var target = File.Create(destination)) {
                                    byte[] buffer = new byte[81920]; long total = 0; int count;
                                    while ((count = source.Read(buffer, 0, buffer.Length)) > 0) {
                                        deadline.Token.ThrowIfCancellationRequested(); total += count;
                                        if (total > 400L * 1024 * 1024) throw new Exception("Downloadgroessenlimit ueberschritten.");
                                        target.Write(buffer, 0, count);
                                    }
                                }
                                return;
                            }
                        }
                        throw new Exception("Zu viele Download-Weiterleitungen.");
                    }
                } catch (OperationCanceledException) {
                    cancel.ThrowIfCancellationRequested(); if (attempt == 3) throw new Exception("Download-Zeitlimit erreicht. Verbindung pruefen und erneut versuchen.");
                } catch (WebException e) {
                    cancel.ThrowIfCancellationRequested(); var response = e.Response as HttpWebResponse;
                    int status = response != null ? (int)response.StatusCode : 0; if (response != null) response.Dispose();
                    if (status == 400 || status == 401 || status == 403 || status == 404) throw new Exception("Download nicht verfuegbar (HTTP " + status + "). Fuer private Releases zuerst mit GitHub anmelden; Repository-Berechtigung pruefen.");
                    if (attempt == 3) throw new Exception("Download nicht erreichbar oder Zeitlimit erreicht. Verbindung pruefen und erneut versuchen.", e);
                } catch (IOException) {
                    cancel.ThrowIfCancellationRequested(); if (attempt == 3) throw;
                }
                report("Download wird wiederholt (" + (attempt + 1) + "/3) ...");
            }
        }
        internal bool Cached(string hash, string destination) {
            if (!Regex.IsMatch(hash ?? "", "^[a-fA-F0-9]{64}$")) throw new Exception("Ungültige Paketprüfsumme.");
            string cached = Child(Path.Combine(Home, "packages"), hash.ToLowerInvariant() + ".zip");
            if (!File.Exists(cached)) return false;
            try { Verify(cached, hash); } catch { File.Delete(cached); return false; }
            File.Copy(cached, destination, true); return true;
        }
        internal void Remember(string hash, string file) {
            string root = Path.Combine(Home, "packages"); Directory.CreateDirectory(root);
            string target = Child(root, hash.ToLowerInvariant() + ".zip"), temp = target + "." + Guid.NewGuid().ToString("N") + ".tmp";
            try { File.Copy(file, temp); Verify(temp, hash); if (File.Exists(target)) File.Replace(temp, target, null); else File.Move(temp, target); }
            finally { if (File.Exists(temp)) File.Delete(temp); }
        }
        void PinnedDownload(string url, string destination, string hash, CancellationToken ct) {
            if (Cached(hash, destination)) return;
            Download(url, destination, ct); Verify(destination, hash); Remember(hash, destination);
        }
        string GitHubCli(CancellationToken ct) {
            // Prefer the official CLI already installed by the user; otherwise install a hash-pinned copy.
            var locations = (Environment.GetEnvironmentVariable("PATH") ?? "").Split(Path.PathSeparator)
                .Concat(new[] {Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), "GitHub CLI")});
            foreach (string location in locations) { try { string p = Path.Combine(location.Trim('"'), "gh.exe"); if (File.Exists(p)) return p; } catch (ArgumentException) { } }
            string root = Path.Combine(Home, "tools", "gh"), exe = Path.Combine(root, "bin", "gh.exe"), receipt = Path.Combine(root, "gh.sha256");
            if (File.Exists(exe) && File.Exists(receipt)) { Verify(exe, File.ReadAllText(receipt).Trim()); return exe; }
            string work = Cache("github");
            try {
                var dep = D(dependencies, "githubCli"); string zip = Path.Combine(work, "gh.zip"); report("GitHub-Anmeldung wird vorbereitet …");
                PinnedDownload(S(dep, "url"), zip, S(dep, "sha256"), ct); SafeExtract(zip, Path.Combine(work, "expanded"));
                var found = Directory.GetFiles(Path.Combine(work, "expanded"), "gh.exe", SearchOption.AllDirectories);
                if (found.Length != 1) throw new Exception("Ungültiges GitHub-Paket.");
                Directory.CreateDirectory(Path.GetDirectoryName(exe)); File.Copy(found[0], exe, true); File.WriteAllText(receipt, Hash(exe)); return exe;
            } finally { DeleteTree(Path.Combine(Home, "cache"), work); }
        }
        static string Quote(string arg) {
            var result = new StringBuilder("\""); int slashes = 0;
            foreach (char c in arg) {
                if (c == '\\') { slashes++; continue; }
                if (c == '"') result.Append('\\', slashes * 2 + 1).Append(c);
                else result.Append('\\', slashes).Append(c);
                slashes = 0;
            }
            return result.Append('\\', slashes * 2).Append('"').ToString();
        }
        internal static string RunCli(string executable, string[] args, string output, CancellationToken ct, int timeout = 120000) {
            var info = new ProcessStartInfo(executable, String.Join(" ", args.Select(Quote))) { UseShellExecute = false, CreateNoWindow = true, RedirectStandardOutput = true, RedirectStandardError = true };
            using (var process = Process.Start(info)) {
                var errors = process.StandardError.ReadToEndAsync(); Stream file = null;
                try {
                    Task copying; Task<string> text = null;
                    if (output != null) { file = File.Create(output); copying = process.StandardOutput.BaseStream.CopyToAsync(file); }
                    else { text = process.StandardOutput.ReadToEndAsync(); copying = text; }
                    var watch = Stopwatch.StartNew();
                    while (!process.WaitForExit(100)) { ct.ThrowIfCancellationRequested(); if (watch.ElapsedMilliseconds > timeout) throw new Exception("GitHub-Anfrage hat das Zeitlimit überschritten."); }
                    copying.GetAwaiter().GetResult(); errors.GetAwaiter().GetResult();
                    if (process.ExitCode != 0) throw new Exception("GitHub-Zugriff fehlgeschlagen. Anmeldung und Repository-Berechtigung prüfen.");
                    return text != null ? text.Result : "";
                } finally { if (!process.HasExited) { process.Kill(); process.WaitForExit(); } if (file != null) file.Dispose(); }
            }
        }
        public void Login(Action<string> deviceCode, CancellationToken ct) {
            string exe = GitHubCli(ct);
            var info = new ProcessStartInfo(exe, "auth login --hostname github.com --git-protocol https --web") { UseShellExecute = false, CreateNoWindow = true, RedirectStandardInput = true, RedirectStandardOutput = true, RedirectStandardError = true };
            // Let the official GitHub CLI perform OAuth and keep credentials in its Windows credential store.
            // Neither passwords nor access tokens pass through this installer.
            using (var process = Process.Start(info)) {
                int browserOpened = 0;
                Action<string> line = delegate(string value) {
                    if (value == null) return;
                    var match = Regex.Match(value, @"\b[A-Z0-9]{4}-[A-Z0-9]{4}\b"); if (match.Success) deviceCode(match.Value);
                    // gh runs without a terminal and therefore prints the URL instead of opening it.
                    // Open only the fixed official device page; never execute URLs from arbitrary output.
                    if (value.Contains("https://github.com/login/device") && Interlocked.Exchange(ref browserOpened, 1) == 0) {
                        try { Process.Start(new ProcessStartInfo("https://github.com/login/device") { UseShellExecute = true }); }
                        catch { report("Browser konnte nicht geöffnet werden. https://github.com/login/device öffnen und den angezeigten Code bestätigen."); }
                    }
                };
                process.OutputDataReceived += delegate(object sender, DataReceivedEventArgs e) { line(e.Data); };
                process.ErrorDataReceived += delegate(object sender, DataReceivedEventArgs e) { line(e.Data); };
                process.BeginOutputReadLine(); process.BeginErrorReadLine(); process.StandardInput.WriteLine(); process.StandardInput.Flush();
                report("GitHub im Browser bestätigen. Danach kehrst du automatisch zur App zurück.");
                var watch = Stopwatch.StartNew();
                try {
                    while (!process.WaitForExit(100)) { ct.ThrowIfCancellationRequested(); if (watch.Elapsed > TimeSpan.FromMinutes(16)) throw new Exception("GitHub-Anmeldung abgelaufen. Bitte erneut versuchen."); }
                    process.WaitForExit(); if (process.ExitCode != 0) throw new Exception("GitHub-Anmeldung wurde nicht abgeschlossen. Bitte erneut versuchen.");
                    Directory.CreateDirectory(Home); File.WriteAllText(Path.Combine(Home, "github-enabled"), "GitHub CLI browser login completed");
                } finally { if (!process.HasExited) { process.Kill(); process.WaitForExit(); } }
            }
        }
        public string Steam(CancellationToken ct) {
            using (var steam = Registry.CurrentUser.OpenSubKey(@"Software\Valve\Steam")) {
                if (steam != null) {
                    Process.Start(new ProcessStartInfo("steam://install/2379780") {UseShellExecute = true});
                    return "Balatro in Steam installieren. Danach hier den Spielordner auswählen.";
                }
            }
            string folder = Cache("steam"), setup = Path.Combine(folder, "SteamSetup.exe");
            report("Lade den offiziellen Steam-Installer …");
            Download("https://cdn.fastly.steamstatic.com/client/installer/SteamSetup.exe", setup, ct);
            SteamSignature.Verify(setup); ct.ThrowIfCancellationRequested();
            Process.Start(new ProcessStartInfo(setup) {UseShellExecute = true});
            return "Offizieller Steam-Installer geöffnet. Steam einrichten, Balatro installieren und hierher zurückkehren.";
        }
        object Api(string route, bool privateAccess, CancellationToken ct) {
            if (privateAccess) return Json.DeserializeObject(RunCli(GitHubCli(ct), new[] {"api", "--hostname", "github.com", route}, null, ct));
            string work = Cache("api"), path = Path.Combine(work, "response.json");
            try { Download("https://api.github.com/" + route, path, ct); return Json.DeserializeObject(File.ReadAllText(path)); }
            catch (WebException) { throw new Exception("Release nicht erreichbar. Für das private Repository zuerst mit GitHub anmelden."); }
            finally { DeleteTree(Path.Combine(Home, "cache"), work); }
        }
        Dictionary<string, object> Latest(bool privateAccess, CancellationToken ct) {
            report("Suche das neueste TRINITY-Release …");
            object value = Api("repos/" + Repository + "/releases?per_page=30", privateAccess, ct);
            foreach (var release in Items(value)) {
                object draft; if (release.TryGetValue("draft", out draft) && Convert.ToBoolean(draft)) continue;
                if (Items(release["assets"]).Count(a => S(a, "name") == "TRINITY-release.json") == 1) return release;
            }
            throw new Exception("Noch kein installierbares TRINITY-Release verfügbar.");
        }
        void Asset(Dictionary<string, object> asset, string path, bool privateAccess, string expected, CancellationToken ct) {
            var match = Regex.Match(S(asset, "digest"), "^sha256:([a-fA-F0-9]{64})$"); string hash = match.Success ? match.Groups[1].Value : expected;
            if (!Regex.IsMatch(hash ?? "", "^[a-fA-F0-9]{64}$") || (!String.IsNullOrEmpty(expected) && !hash.Equals(expected, StringComparison.OrdinalIgnoreCase))) throw new Exception("Release-Prüfsummen stimmen nicht überein.");
            if (Cached(hash, path)) return;
            if (privateAccess) RunCli(GitHubCli(ct), new[] {"api", "--hostname", "github.com", "repos/" + Repository + "/releases/assets/" + S(asset, "id"), "-H", "Accept: application/octet-stream"}, path, ct);
            else Download(S(asset, "browser_download_url"), path, ct);
            Verify(path, hash); Remember(hash, path);
        }
        public string Check(bool privateAccess, CancellationToken ct) {
            var release = Latest(privateAccess, ct); string installed = "noch nicht installiert";
            string state = Path.Combine(Home, "installed.json"); if (File.Exists(state)) { try { installed = S(Parse(File.ReadAllText(state)), "tag"); } catch { } }
            return "Verfügbar: " + S(release, "tag_name") + " · Installiert: " + installed;
        }
        // Structured result for the in-game updater. Anonymous access is tried first so a
        // public repository needs no login at all; private access is simply the fallback.
        public Dictionary<string, object> CheckInfo(bool privateAccess, CancellationToken ct) {
            var release = Latest(privateAccess, ct);
            string installed = "";
            string state = Path.Combine(Home, "installed.json");
            if (File.Exists(state)) { try { installed = S(Parse(File.ReadAllText(state)), "tag"); } catch { } }
            string latest = S(release, "tag_name");
            var info = new Dictionary<string, object>();
            info["schema"] = 1; info["release"] = latest; info["installed"] = installed;
            info["available"] = IsNewer(latest, installed); info["private"] = privateAccess;
            return info;
        }
        // Updates must not depend on the download staying in place after setup.
        internal static string PersistHelper(string helper) {
            try {
                if (String.IsNullOrWhiteSpace(helper) || !File.Exists(helper)) return helper;
                string folder = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "TRINITY Setup");
                string target = Path.Combine(folder, "TRINITY-Setup.exe");
                if (String.Equals(Path.GetFullPath(helper), Path.GetFullPath(target), StringComparison.OrdinalIgnoreCase)) return target;
                Directory.CreateDirectory(folder);
                File.Copy(helper, target, true);
                return File.Exists(target) ? target : helper;
            } catch { return helper; }
        }
        static bool IsNewer(string latest, string installed) {
            if (String.IsNullOrWhiteSpace(installed)) return true;
            string a = (latest ?? "").Trim().TrimStart('v', 'V'), b = installed.Trim().TrimStart('v', 'V');
            int cut = a.IndexOf('-'); if (cut >= 0) a = a.Substring(0, cut);
            cut = b.IndexOf('-'); if (cut >= 0) b = b.Substring(0, cut);
            string[] left = a.Split('.'), right = b.Split('.');
            for (int i = 0; i < 3; i++) {
                int x, y;
                Int32.TryParse(i < left.Length ? left[i] : "0", out x);
                Int32.TryParse(i < right.Length ? right[i] : "0", out y);
                if (x != y) return x > y;
            }
            return false;
        }
        // The mod reads this file from Balatro's save directory to find the updater.
        // A missing or locked save folder must never fail an otherwise good install.
        internal void RecordUpdater(string balatro, string helper, string tag, string version) {
            helper = PersistHelper(helper);
            if (String.IsNullOrWhiteSpace(helper) || String.IsNullOrWhiteSpace(balatro)) return;
            try {
                string folder = Path.Combine(balatro, "Trinity"); Directory.CreateDirectory(folder);
                var info = new Dictionary<string, object>();
                info["schema"] = 1; info["helper"] = helper; info["tag"] = tag; info["version"] = version;
                info["repository"] = Repository; info["updatedUtc"] = DateTime.UtcNow.ToString("o");
                string target = Path.Combine(folder, "updater.json"), temp = target + ".tmp";
                File.WriteAllText(temp, Serialize(info));
                if (File.Exists(target)) File.Replace(temp, target, null); else File.Move(temp, target);
            } catch (Exception error) { report("Updater-Eintrag konnte nicht geschrieben werden: " + error.Message); }
        }
        internal static readonly string[] AnimeFiles = {
            "assets/1x/anime_faces.png", "assets/1x/anime_faces_hc.png",
            "assets/2x/anime_faces.png", "assets/2x/anime_faces_hc.png"
        };
        internal static bool IncludeAnimeByDefault(string trinity) {
            return !Directory.Exists(trinity) || AnimeFiles.All(path => File.Exists(Child(trinity, path)));
        }
        internal static void ApplyAnimeChoice(string trinity, bool includeAnime) {
            if (includeAnime) return;
            foreach (string path in AnimeFiles) File.Delete(Child(trinity, path));
        }
        public string Install(string game, bool privateAccess, CancellationToken ct, bool includeAnime = true, string helper = null) {
            if (!Environment.Is64BitOperatingSystem) throw new Exception("TRINITY Setup benötigt Windows x64.");
            if (String.IsNullOrWhiteSpace(game)) game = FindBalatro();
            if (String.IsNullOrWhiteSpace(game) || !File.Exists(Path.Combine(game, "Balatro.exe"))) throw new Exception("Balatro fehlt. Über Steam installieren oder den richtigen Ordner auswählen.");
            if (Process.GetProcessesByName("Balatro").Length != 0) throw new Exception("Bitte Balatro schließen und erneut versuchen. Dein laufender Run wird nicht beendet.");
            using (var mutex = new Mutex(false, "Local\\TrinityInstallerTransaction")) {
                bool locked; try { locked = mutex.WaitOne(0); } catch (AbandonedMutexException) { locked = true; }
                if (!locked) throw new Exception("Eine andere Installation läuft bereits.");
                string work = null;
                try {
                    var release = Latest(privateAccess, ct); work = Cache("install"); string manifestPath = Path.Combine(work, "release.json");
                    Asset(Items(release["assets"]).Single(a => S(a, "name") == "TRINITY-release.json"), manifestPath, privateAccess, null, ct);
                    var manifest = Parse(File.ReadAllText(manifestPath));
                    if (S(manifest, "schema") != "1" || !Regex.IsMatch(S(manifest, "packageAsset"), @"^TRINITY-[a-zA-Z0-9._-]+\.zip$")) throw new Exception("Unbekanntes Release-Manifest.");
                    report("Lade und prüfe das Modpaket …");
                    string package = Path.Combine(work, "trinity.zip");
                    Asset(Items(release["assets"]).Single(a => S(a, "name") == S(manifest, "packageAsset")), package, privateAccess, S(manifest, "sha256"), ct);
                    string expanded = Path.Combine(work, "mod"); SafeExtract(package, expanded); ValidatePackage(expanded, manifest);
                    ApplyAnimeChoice(Child(expanded, "Trinity"), includeAnime);
                    foreach (string name in new[] {"lovely", "steamodded"}) {
                        var dep = D(D(manifest, "dependencies"), name); var pin = D(dependencies, name);
                        if (S(dep, "url") != S(pin, "url") || !S(dep, "sha256").Equals(S(pin, "sha256"), StringComparison.OrdinalIgnoreCase)) throw new Exception("Neue Framework-Version benötigt einen aktualisierten Installer.");
                        report("Lade und prüfe " + name + " …"); string zip = Path.Combine(work, name + ".zip");
                        PinnedDownload(S(pin, "url"), zip, S(pin, "sha256"), ct); SafeExtract(zip, Path.Combine(work, name));
                    }
                    string[] loaders = Directory.GetFiles(Path.Combine(work, "lovely"), "winmm.dll", SearchOption.AllDirectories), smods = Directory.GetDirectories(Path.Combine(work, "steamodded"));
                    if (loaders.Length != 1 || smods.Length != 1 || !File.Exists(Path.Combine(smods[0], "src", "game_object.lua"))) throw new Exception("Framework-Archivlayout ungültig.");
                    ct.ThrowIfCancellationRequested(); report("Downloads geprüft. Sichere und installiere …");
                    string backup = Path.Combine(BackupRoot, DateTime.Now.ToString("yyyyMMdd-HHmmss") + "-" + Guid.NewGuid().ToString("N").Substring(0, 8));
                    Transaction(game, Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "Balatro", "Mods"), Path.Combine(expanded, "Trinity"), smods[0], loaders[0], backup, 0);
                    // Cancellation is intentionally deferred until the atomic transaction completes.
                    string state = Serialize(new { schema = 1, tag = S(release, "tag_name"), version = S(manifest, "modVersion"), game = game, backup = backup, updatedUtc = DateTime.UtcNow.ToString("o") });
                    string statePath = Path.Combine(Home, "installed.json"), temp = statePath + ".tmp";
                    File.WriteAllText(temp, state); if (File.Exists(statePath)) File.Replace(temp, statePath, null); else File.Move(temp, statePath);
                    RecordUpdater(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "Balatro"), helper, S(release, "tag_name"), S(manifest, "modVersion"));
                    return "Installiert: " + S(release, "tag_name") + ". Balatro jetzt über Steam starten. Backup erstellt.";
                } finally {
                    try { if (work != null) CleanupTree(Path.Combine(Home, "cache"), work); }
                    finally { mutex.ReleaseMutex(); }
                }
            }
        }
        internal static void ValidatePackage(string root, Dictionary<string, object> manifest) {
            string trinity = Child(root, "Trinity"), meta = Path.Combine(trinity, "Trinity.json");
            if (!File.Exists(meta) || S(Parse(File.ReadAllText(meta)), "version") != S(manifest, "modVersion")) throw new Exception("Modversion passt nicht zum Manifest.");
            var declared = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            foreach (var file in Items(manifest["files"])) {
                string path = S(file, "path"); if (!path.StartsWith("Trinity/", StringComparison.Ordinal) || !declared.Add(path.Replace('\\', '/'))) throw new Exception("Ungültiger Moddateipfad im Manifest.");
                Verify(Child(root, path), S(file, "sha256"));
            }
            foreach (string file in Directory.GetFiles(trinity, "*", SearchOption.AllDirectories)) {
                string relative = "Trinity/" + file.Substring(trinity.Length + 1).Replace('\\', '/');
                if (!declared.Contains(relative) || Regex.IsMatch(file, @"(?i)\.(exe|dll|jkr|zip|request)$")) throw new Exception("Nicht erlaubte oder ungeprüfte Datei im Modpaket.");
            }
        }
        internal static string CachePath(string home, string name) { string path = Child(Path.Combine(home, "cache"), name + "-" + Guid.NewGuid().ToString("N")); Directory.CreateDirectory(path); return path; }
        string Cache(string name) { return CachePath(Home, name); }
        internal static void DeleteTree(string root, string target) { string path = Child(root, target); if (Directory.Exists(path)) Directory.Delete(path, true); }
        static void CleanupTree(string root, string target) {
            string path = Child(root, target);
            try { if (Directory.Exists(path)) Directory.Delete(path, true); }
            catch (IOException) { /* Retain a locked temporary folder rather than misreport a committed installation. */ }
            catch (UnauthorizedAccessException) { }
        }
        public static string FindBalatro() {
            var roots = new List<string>();
            foreach (var key in new[] {Registry.CurrentUser.OpenSubKey(@"Software\Valve\Steam"), Registry.LocalMachine.OpenSubKey(@"SOFTWARE\WOW6432Node\Valve\Steam")}) {
                if (key == null) continue; using (key) foreach (string name in new[] {"SteamPath", "InstallPath"}) { string value = key.GetValue(name) as string; if (!String.IsNullOrWhiteSpace(value)) roots.Add(value); }
            }
            roots.Add(System.IO.Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86), "Steam"));
            foreach (string root in roots.ToArray()) {
                string vdf = System.IO.Path.Combine(root, "steamapps", "libraryfolders.vdf");
                if (File.Exists(vdf)) foreach (Match match in Regex.Matches(File.ReadAllText(vdf), "\"path\"\\s+\"([^\"]+)\"")) roots.Add(match.Groups[1].Value.Replace("\\\\", "\\"));
            }
            foreach (string root in roots.Distinct(StringComparer.OrdinalIgnoreCase)) {
                string folder = "Balatro", manifest = System.IO.Path.Combine(root, "steamapps", "appmanifest_2379780.acf");
                if (File.Exists(manifest)) { Match match = Regex.Match(File.ReadAllText(manifest), "\"installdir\"\\s+\"([^\"]+)\""); if (match.Success) folder = match.Groups[1].Value; }
                string candidate = System.IO.Path.Combine(root, "steamapps", "common", folder); if (File.Exists(System.IO.Path.Combine(candidate, "Balatro.exe"))) return System.IO.Path.GetFullPath(candidate);
            }
            return "";
        }
        sealed class Change { public string Target, Stage, Old, Name; public bool Moved, Applied; }
        static void CopyDirectory(string source, string target) {
            if ((File.GetAttributes(source) & FileAttributes.ReparsePoint) != 0) throw new Exception("Verknüpfte Ordner werden nicht automatisch kopiert.");
            Directory.CreateDirectory(target);
            foreach (string path in Directory.GetFiles(source)) { if ((File.GetAttributes(path) & FileAttributes.ReparsePoint) != 0) throw new Exception("Verknüpfte Dateien werden nicht automatisch kopiert."); File.Copy(path, System.IO.Path.Combine(target, System.IO.Path.GetFileName(path))); }
            foreach (string path in Directory.GetDirectories(source)) CopyDirectory(path, System.IO.Path.Combine(target, System.IO.Path.GetFileName(path)));
        }
        internal static void Transaction(string game, string mods, string trinity, string smods, string lovely, string backup, int failAfter) {
            if (Process.GetProcessesByName("Balatro").Length != 0) throw new Exception("Bitte Balatro vor der Installation schließen.");
            string exe = System.IO.Path.Combine(game, "Balatro.exe"); if (!File.Exists(exe)) throw new Exception("Balatro.exe fehlt.");
            string originalHash = Hash(exe); Directory.CreateDirectory(mods); Directory.CreateDirectory(backup);
            string id = Guid.NewGuid().ToString("N"), dll = Child(game, "winmm.dll"), dllBackup = Child(backup, "winmm.dll"), dllStage = Child(game, ".trinity-loader-" + id + ".tmp");
            bool hadDll = File.Exists(dll), dllWritten = false, success = false; var changes = new List<Change>();
            if (hadDll) { if ((File.GetAttributes(dll) & FileAttributes.ReparsePoint) != 0) throw new Exception("Verknüpfter Loader wird nicht ersetzt."); File.Copy(dll, dllBackup); }
            try {
                foreach (var pair in new[] {new[] {"Trinity", trinity}, new[] {"Steamodded", smods}}) {
                    var c = new Change { Name = pair[0], Target = Child(mods, pair[0]), Stage = Child(mods, "." + pair[0] + "-stage-" + id), Old = Child(mods, "." + pair[0] + "-previous-" + id) }; changes.Add(c);
                    if (Directory.Exists(c.Target) && (File.GetAttributes(c.Target) & FileAttributes.ReparsePoint) != 0) throw new Exception("Verknüpfter Modordner wird nicht ersetzt.");
                    CopyDirectory(pair[1], c.Stage);
                    // Finish persistent backups before touching the installed files.
                    if (Directory.Exists(c.Target)) CopyDirectory(c.Target, Child(backup, c.Name));
                    if (Directory.Exists(c.Target)) { Directory.Move(c.Target, c.Old); c.Moved = true; }
                    Directory.Move(c.Stage, c.Target); c.Applied = true;
                    if (changes.Count == failAfter) throw new Exception("Injected transaction failure");
                }
                File.Copy(lovely, dllStage); Verify(dllStage, Hash(lovely));
                if (hadDll) File.Replace(dllStage, dll, null); else File.Move(dllStage, dll); dllWritten = true;
                if (failAfter == 3) throw new Exception("Injected loader failure");
                if (Hash(exe) != originalHash) throw new Exception("Originalspiel-Prüfsumme hat sich verändert."); success = true;
            } catch (Exception error) {
                var failures = new List<string>();
                try { if (dllWritten) { if (hadDll) File.Copy(dllBackup, dll, true); else File.Delete(dll); } } catch (Exception e) { failures.Add(e.Message); }
                foreach (var c in changes.AsEnumerable().Reverse()) {
                    try { if (c.Applied) DeleteTree(mods, c.Target); if (c.Moved) Directory.Move(c.Old, c.Target); } catch (Exception e) { failures.Add(e.Message); }
                }
                if (failures.Count != 0) throw new Exception(error.Message + " Rücknahme unvollständig; vorherige Ordner zur Wiederherstellung behalten. " + String.Join("; ", failures));
                throw;
            } finally {
                if (File.Exists(dllStage)) File.Delete(dllStage);
                foreach (var c in changes) { CleanupTree(mods, c.Stage); if (success) CleanupTree(mods, c.Old); }
            }
        }
    }
}
