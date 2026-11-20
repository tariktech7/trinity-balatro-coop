// TRINITY Windows installer. GPL-3.0; no PowerShell host or scripts at runtime.
using System;
using System.IO;
using System.Diagnostics;
using System.Drawing;
using System.Reflection;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;

[assembly: AssemblyTitle("TRINITY Setup")]
[assembly: AssemblyDescription("TRINITY mod installer and updater")]
[assembly: AssemblyVersion("2.1.0.0")]
[assembly: AssemblyFileVersion("2.1.0.0")]

namespace TrinityInstaller {
    static class Program {
        [STAThread] static int Main(string[] args) {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            try {
                if (args.Length == 2 && args[0] == "--self-test") return SelfTests.Run(args[1]);
                if (args.Length == 2 && args[0] == "--network-test") return SelfTests.Network(args[1]);
                if (args.Length == 3 && args[0] == "--install-test") return SelfTests.Install(args[1], args[2]);
                bool created;
                using (var mutex = new Mutex(true, "Local\\TrinityInstallerWindow", out created)) {
                    if (!created) { MessageBox.Show("TRINITY Setup ist bereits geöffnet.", "TRINITY"); return 1; }
                    using (var form = new SetupForm()) {
                        if (args.Length == 2 && args[0] == "--smoke-test") {
                            string path = args[1];
                            form.Shown += delegate { File.WriteAllText(path, "Native C# window rendered"); form.BeginInvoke(new Action(form.Close)); };
                        }
                        Application.Run(form);
                    }
                }
                return 0;
            } catch (Exception e) { MessageBox.Show(e.Message, "TRINITY Setup", MessageBoxButtons.OK, MessageBoxIcon.Error); return 1; }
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
        static readonly Color Green = Color.FromArgb(53, 206, 149), Background = Color.FromArgb(21, 32, 37), Panel = Color.FromArgb(33, 48, 54);

        public SetupForm() {
            Text = "TRINITY Setup 2.1"; ClientSize = new Size(650, 565); MinimumSize = new Size(610, 600);
            StartPosition = FormStartPosition.CenterScreen; BackColor = Background; ForeColor = Color.White;
            Font = new Font("Segoe UI", 10); AutoScaleMode = AutoScaleMode.Dpi;
            var layout = new TableLayoutPanel { Dock = DockStyle.Fill, Padding = new Padding(30, 25, 30, 22), ColumnCount = 1, RowCount = 11 };
            layout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
            foreach (int height in new[] {46, 45, 26, 42, 45, 40, 40, 55, 72, 20, 42}) layout.RowStyles.Add(new RowStyle(SizeType.Absolute, height));
            Controls.Add(layout);
            layout.Controls.Add(new Label { Text = "TRINITY", Font = new Font("Segoe UI", 25, FontStyle.Bold), ForeColor = Green, AutoSize = true }, 0, 0);
            layout.Controls.Add(new Label { Text = "Balatro gemeinsam spielen. Einfach installieren und aktuell halten.", Dock = DockStyle.Fill }, 0, 1);
            layout.Controls.Add(new Label { Text = "Balatro-Ordner", AutoSize = true, ForeColor = Color.Silver }, 0, 2);
            var folder = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 2, Margin = Padding.Empty };
            folder.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100)); folder.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 110));
            path.Dock = DockStyle.Fill; path.BackColor = Panel; path.ForeColor = Color.White; path.BorderStyle = BorderStyle.FixedSingle; path.Margin = new Padding(0, 3, 10, 0); path.AccessibleName = "Balatro-Ordner";
            Style(browse, "Auswählen"); browse.Dock = DockStyle.Fill; browse.Margin = new Padding(0, 0, 0, 6); folder.Controls.Add(path, 0, 0); folder.Controls.Add(browse, 1, 0); layout.Controls.Add(folder, 0, 3);
            var commands = new FlowLayoutPanel { Dock = DockStyle.Fill, Margin = Padding.Empty };
            Style(install, "Installieren / Updaten"); install.Width = 218; install.BackColor = Green; install.ForeColor = Background;
            Style(check, "Update prüfen"); check.Width = 146; commands.Controls.Add(install); commands.Controls.Add(check); layout.Controls.Add(commands, 0, 4);
            anime.Text = "Anime-Kartenpaket installieren";
            anime.Checked = Installer.IncludeAnimeByDefault(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "Balatro", "Mods", "Trinity"));
            anime.AutoSize = true; anime.ForeColor = Color.White; anime.Margin = new Padding(0, 4, 0, 0);
            layout.Controls.Add(anime, 0, 5);
            account.Text = "Öffentliche Releases benötigen keine Anmeldung."; account.Dock = DockStyle.Fill; account.ForeColor = Color.Silver; layout.Controls.Add(account, 0, 6);
            var auth = new FlowLayoutPanel { Dock = DockStyle.Fill, Margin = Padding.Empty };
            Style(login, "Mit GitHub anmelden"); login.Width = 218; Style(cancel, "Abbrechen"); cancel.Visible = false; auth.Controls.Add(login); auth.Controls.Add(cancel); layout.Controls.Add(auth, 0, 7);
            loginHint.Text = "Privater Zugang? Mit GitHub im Browser anmelden.\nNach der Bestätigung geht es hier automatisch weiter.";
            loginHint.Dock = DockStyle.Fill; loginHint.ForeColor = Color.Silver; layout.Controls.Add(loginHint, 0, 8);
            progress.Dock = DockStyle.Fill; progress.Style = ProgressBarStyle.Marquee; progress.Visible = false; layout.Controls.Add(progress, 0, 9);
            var bottom = new FlowLayoutPanel { Dock = DockStyle.Fill, Margin = new Padding(0, 5, 0, 0) };
            Style(steam, "Steam / Balatro installieren"); steam.Width = 240; Style(backups, "Backups öffnen"); backups.Width = 150; bottom.Controls.Add(steam); bottom.Controls.Add(backups); layout.Controls.Add(bottom, 0, 10);
            state.Text = "Bereit. Deine Spielstände bleiben erhalten."; state.Dock = DockStyle.Bottom; state.Height = 66; state.Padding = new Padding(30, 10, 30, 8); state.BackColor = Panel;
            // Keep status separate from the fixed action layout so wrapped errors stay visible.
            var outer = new Panel { Dock = DockStyle.Bottom, Height = 72 }; outer.Controls.Add(state); Controls.Add(outer); outer.BringToFront();
            ClientSize = new Size(650, 650); MinimumSize = new Size(650, 690);
            engine = new Installer(Report);
            loggedIn = File.Exists(Path.Combine(engine.Home, "github-enabled"));
            if (loggedIn) { account.Text = "GitHub-Zugang gespeichert · öffentliche und private Releases."; login.Text = "GitHub-Konto wechseln"; }
            path.Text = Installer.FindBalatro();
            browse.Click += delegate { using (var dialog = new FolderBrowserDialog { Description = "Ordner mit Balatro.exe auswählen", SelectedPath = path.Text }) if (dialog.ShowDialog(this) == DialogResult.OK) path.Text = dialog.SelectedPath; };
            check.Click += async delegate { await Run(delegate(CancellationToken ct) { return engine.Check(loggedIn, ct); }); };
            install.Click += async delegate { string game = path.Text; bool includeAnime = anime.Checked; await Run(delegate(CancellationToken ct) { return engine.Install(game, loggedIn, ct, includeAnime); }); };
            login.Click += async delegate {
                bool completed = false;
                await Run(delegate(CancellationToken ct) {
                    engine.Login(delegate(string code) { BeginInvoke(new Action(delegate {
                        loginHint.Text = "GitHub-Code: " + code + " (kopiert)\nIm Browser bestätigen. Dieses Fenster wartet auf dich.";
                        try { Clipboard.SetText(code); } catch { loginHint.Text = "GitHub-Code: " + code + "\nDiesen Code im Browser bestätigen."; }
                    })); }, ct);
                    loggedIn = completed = true; return engine.Check(true, ct);
                });
                if (completed) { account.Text = "Mit GitHub verbunden · privater Release-Zugriff aktiviert."; login.Text = "GitHub-Konto wechseln"; loginHint.Text = "Anmeldung abgeschlossen. Jetzt Installieren / Updaten anklicken."; Activate(); }
                else loginHint.Text = "Anmeldung nicht abgeschlossen. Erneut auf Mit GitHub anmelden klicken.";
            };
            cancel.Click += delegate { if (cancellation != null) cancellation.Cancel(); };
            backups.Click += delegate { Directory.CreateDirectory(engine.BackupRoot); Process.Start(new ProcessStartInfo(engine.BackupRoot) { UseShellExecute = true }); };
            steam.Click += async delegate { await Run(delegate(CancellationToken ct) { return engine.Steam(ct); }); };
            FormClosing += delegate(object sender, FormClosingEventArgs e) { if (busy) { e.Cancel = true; Report("Bitte warten, bis der aktuelle Vorgang abgeschlossen ist."); } };
        }
        void Style(Button b, string text) { b.Text = text; b.Height = 34; b.Dock = DockStyle.None; b.FlatStyle = FlatStyle.Flat; b.FlatAppearance.BorderSize = 0; b.BackColor = Panel; b.ForeColor = Color.White; b.Margin = new Padding(0, 0, 10, 0); b.Cursor = Cursors.Hand; }
        void Report(string text) { if (IsDisposed) return; if (InvokeRequired) { BeginInvoke(new Action<string>(Report), text); return; } state.Text = text; }
        async Task Run(Func<CancellationToken, string> action) {
            if (busy) return; busy = true; cancellation = new CancellationTokenSource();
            install.Enabled = check.Enabled = login.Enabled = browse.Enabled = steam.Enabled = false; anime.Enabled = path.Enabled = false;
            progress.Visible = true; cancel.Visible = true;
            try { Report(await Task.Run(delegate { return action(cancellation.Token); })); }
            catch (OperationCanceledException) { Report("Abgebrochen. Du kannst es erneut versuchen."); }
            catch (Exception e) { Report(e.Message); }
            finally { busy = false; cancellation.Dispose(); cancellation = null; install.Enabled = check.Enabled = login.Enabled = browse.Enabled = steam.Enabled = true; anime.Enabled = path.Enabled = true; progress.Visible = cancel.Visible = false; }
        }
    }
}
