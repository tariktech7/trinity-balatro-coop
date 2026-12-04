// TRINITY Windows installer. GPL-3.0; no PowerShell host or scripts at runtime.
using System;
using System.Collections.Generic;
using System.IO;
using System.Diagnostics;
using System.Drawing;
using System.Reflection;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;

[assembly: AssemblyTitle("TRINITY Setup")]
[assembly: AssemblyDescription("TRINITY mod installer and updater")]
[assembly: AssemblyVersion("2.2.1.0")]
[assembly: AssemblyFileVersion("2.2.1.0")]

namespace TrinityInstaller {
    static class Program {
        [STAThread] static int Main(string[] args) {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            try {
                if (args.Length == 2 && args[0] == "--self-test") return SelfTests.Run(args[1]);
                if (args.Length == 2 && args[0] == "--network-test") return SelfTests.Network(args[1]);
                if (args.Length == 3 && args[0] == "--install-test") return SelfTests.Install(args[1], args[2]);
                if (args.Length >= 2 && (args[0] == "--check-update" || args[0] == "--login-update" || args[0] == "--apply-update")) return Headless(args);
                bool created;
                using (var mutex = new Mutex(true, "Local\\TrinityInstallerWindow", out created)) {
                    if (!created) { MessageBox.Show("TRINITY Setup ist bereits geöffnet.", "TRINITY"); return 1; }
                    using (var form = new SetupForm()) {
                        if ((args.Length == 2 || args.Length == 3) && args[0] == "--smoke-test") {
                            string path = args[1];
                            form.Shown += delegate { form.BeginInvoke(new Action(delegate {
                                try {
                                    form.VerifyLayout(args.Length == 3 ? args[2] : null);
                                    File.WriteAllText(path, "Native C# window rendered");
                                } catch (Exception e) { File.WriteAllText(path, e.Message); }
                                finally { form.Close(); }
                            })); };
                        }
                        Application.Run(form);
                    }
                }
                return 0;
            } catch (Exception e) { MessageBox.Show(e.Message, "TRINITY Setup", MessageBoxButtons.OK, MessageBoxIcon.Error); return 1; }
        }
        // Headless modes for the in-game updater. They write one JSON result file that
        // the mod reads from Balatro's save directory; no window is created.
        static int Headless(string[] args) {
            string mode = args[0], output = args[1];
            var engine = new Installer(delegate(string text) { WriteResult(output, new Dictionary<string, object> { { "schema", 1 }, { "ok", false }, { "state", "running" }, { "message", text } }); });
            try {
                if (mode == "--check-update") {
                    bool loggedIn = File.Exists(Path.Combine(engine.Home, "github-enabled"));
                    Dictionary<string, object> info;
                    try { info = engine.CheckInfo(false, CancellationToken.None); }
                    catch (Exception) {
                        if (!loggedIn) { WriteResult(output, new Dictionary<string, object> { { "schema", 1 }, { "ok", false }, { "needsLogin", true } }); return 2; }
                        info = engine.CheckInfo(true, CancellationToken.None);
                    }
                    info["ok"] = true; info["needsLogin"] = false;
                    WriteResult(output, info); return 0;
                }
                if (mode == "--login-update") {
                    engine.Login(delegate(string code) { WriteResult(output, new Dictionary<string, object> { { "schema", 1 }, { "ok", false }, { "state", "login" }, { "code", code } }); }, CancellationToken.None);
                    WriteResult(output, new Dictionary<string, object> { { "schema", 1 }, { "ok", true } }); return 0;
                }
                bool wait = Array.IndexOf(args, "--wait-exit") >= 0;
                string game = Value(args, "--game");
                string animeArg = Value(args, "--include-anime");
                bool anime = animeArg == null
                    ? Installer.IncludeAnimeByDefault(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "Balatro", "Mods", "Trinity"))
                    : animeArg != "false";
                var watch = Stopwatch.StartNew();
                while (wait && Process.GetProcessesByName("Balatro").Length != 0) {
                    if (watch.Elapsed > TimeSpan.FromMinutes(10)) throw new Exception("Balatro wurde nicht beendet. Das Update startet beim nächsten Versuch.");
                    Thread.Sleep(500);
                }
                string message;
                bool authenticated = File.Exists(Path.Combine(engine.Home, "github-enabled"));
                try { message = engine.Install(game, false, CancellationToken.None, anime, Application.ExecutablePath); }
                catch (Exception) {
                    if (!authenticated) throw;
                    message = engine.Install(game, true, CancellationToken.None, anime, Application.ExecutablePath);
                }
                WriteResult(output, new Dictionary<string, object> { { "schema", 1 }, { "ok", true }, { "state", "installed" }, { "message", message } });
                try { Process.Start(new ProcessStartInfo("steam://rungameid/2379780") { UseShellExecute = true }); } catch { }
                return 0;
            } catch (Exception e) {
                // The mod quits before an apply, so never leave the player outside the game.
                if (mode == "--apply-update") {
                    try { Process.Start(new ProcessStartInfo("steam://rungameid/2379780") { UseShellExecute = true }); } catch { }
                }
                WriteResult(output, new Dictionary<string, object> { { "schema", 1 }, { "ok", false }, { "state", "error" }, { "error", e.Message } });
                return 1;
            }
        }
        static string Value(string[] args, string name) {
            int index = Array.IndexOf(args, name);
            return index >= 0 && index + 1 < args.Length ? args[index + 1] : null;
        }
        static void WriteResult(string path, object value) {
            try {
                string temp = path + ".tmp"; File.WriteAllText(temp, Installer.Serialize(value));
                if (File.Exists(path)) File.Replace(temp, path, null); else File.Move(temp, path);
            } catch (IOException) { }
        }
    }

    sealed class SetupForm : Form {
        readonly TextBox path = new TextBox();
        readonly Label state = new Label(), account = new Label(), loginHint = new Label();
        readonly Button install = new Button(), check = new Button(), login = new Button(), browse = new Button(), steam = new Button(), backups = new Button(), cancel = new Button();
        readonly CheckBox anime = new CheckBox();
        readonly ProgressBar progress = new ProgressBar();
        readonly Installer engine;
        CancellationTokenSource cancellation;
        bool busy, loggedIn;
        static readonly Color Ink = Color.FromArgb(25, 38, 36), Muted = Color.FromArgb(75, 94, 90),
            Accent = Color.FromArgb(0, 100, 81), Paper = Color.White, Surface = Color.FromArgb(241, 246, 244),
            Border = Color.FromArgb(207, 222, 216);
        readonly TableLayoutPanel content;

        public SetupForm() {
            SuspendLayout();
            Text = "TRINITY Setup";
            Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            StartPosition = FormStartPosition.CenterScreen;
            Font = new Font("Segoe UI", 10);
            AutoScaleDimensions = new SizeF(96, 96);
            AutoScaleMode = AutoScaleMode.Dpi;
            ClientSize = new Size(616, 472);
            MinimumSize = new Size(510, 400);
            BackColor = Surface;
            ForeColor = Ink;

            var shell = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 1, RowCount = 2, Margin = Padding.Empty };
            shell.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
            shell.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
            shell.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            Controls.Add(shell);
            var scroll = new Panel { Dock = DockStyle.Fill, AutoScroll = true, Margin = Padding.Empty, Padding = new Padding(24, 18, 24, 12) };
            shell.Controls.Add(scroll, 0, 0);

            content = new TableLayoutPanel { Dock = DockStyle.Top, AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink,
                ColumnCount = 1, Margin = Padding.Empty };
            content.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
            scroll.Controls.Add(content);
            Add(new Label { Text = "TRINITY", AutoSize = true, Font = new Font("Segoe UI", 28, FontStyle.Bold),
                ForeColor = Accent, Margin = Padding.Empty });
            Add(Caption("Installer für Balatro", new Padding(0, 0, 0, 14)));

            var card = new TableLayoutPanel { AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink,
                Dock = DockStyle.Top, ColumnCount = 1, BackColor = Paper, Padding = new Padding(16, 12, 16, 12),
                Margin = new Padding(0, 0, 0, 12), BorderStyle = BorderStyle.FixedSingle };
            card.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
            var folderLabel = Caption("Balatro-Ordner", new Padding(0, 0, 0, 6));
            folderLabel.ForeColor = Ink;
            card.Controls.Add(folderLabel);
            var folder = new TableLayoutPanel { AutoSize = true, Dock = DockStyle.Top, ColumnCount = 2, Margin = Padding.Empty };
            folder.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
            folder.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            path.Dock = DockStyle.Fill; path.Margin = new Padding(0, 6, 10, 0); path.AccessibleName = "Balatro-Ordner";
            Style(browse, "Auswählen");
            folder.Controls.Add(path, 0, 0); folder.Controls.Add(browse, 1, 0);
            card.Controls.Add(folder);
            anime.Text = "Anime-Kartenpaket installieren";
            anime.AutoSize = true;
            anime.Margin = new Padding(0, 10, 0, 0);
            anime.Checked = Installer.IncludeAnimeByDefault(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "Balatro", "Mods", "Trinity"));
            card.Controls.Add(anime);
            Add(card);

            account.AutoSize = true; account.ForeColor = Muted; account.Margin = new Padding(0, 0, 0, 5);
            account.Text = "GitHub-Zugang für private Releases";
            Add(account);
            Style(login, "Mit GitHub anmelden");
            Style(steam, "Steam / Balatro");
            Style(backups, "Backups");
            Add(Buttons(login, steam, backups));
            loginHint.AutoSize = true; loginHint.ForeColor = Muted; loginHint.Margin = new Padding(0, 6, 0, 0); loginHint.Visible = false;
            Add(loginHint);

            var footer = new TableLayoutPanel { Dock = DockStyle.Fill, AutoSize = true, ColumnCount = 1,
                Margin = Padding.Empty, Padding = new Padding(24, 10, 24, 12), BackColor = Paper };
            footer.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
            shell.Controls.Add(footer, 0, 1);
            state.Text = "Bereit.";
            state.AutoSize = true; state.ForeColor = Muted; state.Margin = new Padding(0, 0, 0, 10);
            footer.Controls.Add(state);
            footer.ClientSizeChanged += delegate { state.MaximumSize = new Size(Math.Max(1, footer.ClientSize.Width - footer.Padding.Horizontal), 0); };
            progress.Dock = DockStyle.Top; progress.Height = 4; progress.Style = ProgressBarStyle.Marquee; progress.Visible = false;
            progress.Margin = new Padding(0, 0, 0, 8);
            footer.Controls.Add(progress);
            Style(install, "Installieren / Aktualisieren", true);
            Style(check, "Update prüfen"); Style(cancel, "Abbrechen"); cancel.Visible = false;
            footer.Controls.Add(Buttons(install, check, cancel));
            AcceptButton = install;
            ResumeLayout(true);
            engine = new Installer(Report);
            loggedIn = File.Exists(Path.Combine(engine.Home, "github-enabled"));
            if (loggedIn) { account.Text = "Mit GitHub verbunden"; login.Text = "GitHub-Konto wechseln"; }
            path.Text = Installer.FindBalatro();
            browse.Click += delegate { using (var dialog = new FolderBrowserDialog { Description = "Ordner mit Balatro.exe auswählen", SelectedPath = path.Text }) if (dialog.ShowDialog(this) == DialogResult.OK) path.Text = dialog.SelectedPath; };
            check.Click += async delegate { await Run(delegate(CancellationToken ct) { return engine.Check(loggedIn, ct); }); };
            install.Click += async delegate { string game = path.Text; bool includeAnime = anime.Checked; await Run(delegate(CancellationToken ct) { return engine.Install(game, loggedIn, ct, includeAnime, Application.ExecutablePath); }); };
            login.Click += async delegate {
                bool completed = false;
                await Run(delegate(CancellationToken ct) {
                    engine.Login(delegate(string code) { BeginInvoke(new Action(delegate {
                        loginHint.Visible = true;
                        loginHint.Text = "GitHub-Code: " + code + " (kopiert)\nIm Browser bestätigen. Dieses Fenster wartet auf dich.";
                        try { Clipboard.SetText(code); } catch { loginHint.Text = "GitHub-Code: " + code + "\nDiesen Code im Browser bestätigen."; }
                    })); }, ct);
                    loggedIn = completed = true; return engine.Check(true, ct);
                });
                if (completed) { account.Text = "Mit GitHub verbunden"; login.Text = "GitHub-Konto wechseln"; loginHint.Visible = false; Activate(); }
                else { loginHint.Text = ""; loginHint.Visible = false; }
            };
            cancel.Click += delegate { if (cancellation != null) cancellation.Cancel(); };
            backups.Click += delegate { Directory.CreateDirectory(engine.BackupRoot); Process.Start(new ProcessStartInfo(engine.BackupRoot) { UseShellExecute = true }); };
            steam.Click += async delegate { await Run(delegate(CancellationToken ct) { return engine.Steam(ct); }); };
            FormClosing += delegate(object sender, FormClosingEventArgs e) { if (busy) { e.Cancel = true; Report("Bitte warten, bis der aktuelle Vorgang abgeschlossen ist."); } };
        }
        internal void VerifyLayout(string previewPath) {
            foreach (Control control in new Control[] { path, browse, anime, login, steam, backups, install, check, state }) {
                Rectangle bounds = RectangleToClient(control.RectangleToScreen(control.ClientRectangle));
                if (!control.Visible || bounds.Width < 20 || bounds.Height < 10 || !ClientRectangle.Contains(bounds))
                    throw new Exception("Installer control outside the window: " + control.Text);
            }
            if (previewPath == null) return;
            path.Text = @"C:\Program Files (x86)\Steam\steamapps\common\Balatro";
            using (var bitmap = new Bitmap(ClientSize.Width, ClientSize.Height)) {
                DrawToBitmap(bitmap, ClientRectangle);
                bitmap.Save(previewPath, System.Drawing.Imaging.ImageFormat.Png);
            }
        }
        void Add(Control control) { content.Controls.Add(control); }
        static Label Caption(string text, Padding margin) {
            return new Label { Text = text, AutoSize = true, ForeColor = Muted, Margin = margin };
        }
        static FlowLayoutPanel Buttons(params Control[] controls) {
            var row = new FlowLayoutPanel { Dock = DockStyle.Top, AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink,
                Margin = Padding.Empty, WrapContents = true };
            row.Controls.AddRange(controls);
            return row;
        }
        static void Style(Button button, string text, bool primary = false) {
            button.Text = text; button.AutoSize = true; button.AutoSizeMode = AutoSizeMode.GrowAndShrink;
            button.MinimumSize = new Size(0, 36); button.Padding = new Padding(12, 0, 12, 0);
            button.Margin = new Padding(0, 0, 8, 0);
            button.FlatStyle = FlatStyle.Flat;
            button.FlatAppearance.BorderColor = primary ? Accent : Border;
            button.FlatAppearance.MouseOverBackColor = primary ? Color.FromArgb(0, 83, 68) : Surface;
            button.BackColor = primary ? Accent : Paper;
            button.ForeColor = primary ? Paper : Ink;
            button.UseVisualStyleBackColor = false;
            button.Cursor = Cursors.Hand;
        }
        void Report(string text) { if (IsDisposed) return; if (InvokeRequired) { BeginInvoke(new Action<string>(Report), text); return; } state.Text = text; }
        async Task Run(Func<CancellationToken, string> action) {
            if (busy) return; busy = true; cancellation = new CancellationTokenSource();
            install.Enabled = check.Enabled = login.Enabled = browse.Enabled = steam.Enabled = backups.Enabled = false; anime.Enabled = path.Enabled = false;
            progress.Visible = true; cancel.Visible = true;
            try { Report(await Task.Run(delegate { return action(cancellation.Token); })); }
            catch (OperationCanceledException) { Report("Abgebrochen. Du kannst es erneut versuchen."); }
            catch (Exception e) { Report(e.Message); }
            finally { busy = false; cancellation.Dispose(); cancellation = null; install.Enabled = check.Enabled = login.Enabled = browse.Enabled = steam.Enabled = backups.Enabled = true; anime.Enabled = path.Enabled = true; progress.Visible = cancel.Visible = false; }
        }
    }
}
