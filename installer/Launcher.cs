using System;
using System.IO;
using System.IO.Compression;
using System.Diagnostics;
using System.Security.Cryptography;
using System.Threading;
using System.Windows.Forms;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
class TrinitySetup {
  [STAThread] static int Main(string[] args) {
    bool created;
    using (var mutex=new Mutex(true,"Local\\TrinityInstallerWindow",out created)) {
      if(!created){MessageBox.Show("Der TRINITY Installer ist bereits geoeffnet.");return 1;}
      try {
        byte[] payload;
        using(var source=typeof(TrinitySetup).Assembly.GetManifestResourceStream("installer.zip"))
        using(var memory=new MemoryStream()){source.CopyTo(memory);payload=memory.ToArray();}
        string hash;
        using(var sha=SHA256.Create()){hash=BitConverter.ToString(sha.ComputeHash(payload)).Replace("-","").Substring(0,16);}
        var root=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"TrinityInstaller","app",hash);
        Directory.CreateDirectory(root);
        using(var zip=new ZipArchive(new MemoryStream(payload),ZipArchiveMode.Read)) {
          foreach(var entry in zip.Entries) {
            var target=Path.GetFullPath(Path.Combine(root,entry.FullName));
            if(!target.StartsWith(root+Path.DirectorySeparatorChar,StringComparison.OrdinalIgnoreCase))throw new Exception("Invalid embedded path");
            Directory.CreateDirectory(Path.GetDirectoryName(target));
            using(var input=entry.Open())using(var output=File.Create(target)){input.CopyTo(output);}
          }
        }
        var state=InitialSessionState.CreateDefault();
        state.ExecutionPolicy=Microsoft.PowerShell.ExecutionPolicy.Bypass;
        using(var runspace=RunspaceFactory.CreateRunspace(state)) {
          runspace.ApartmentState=ApartmentState.STA;runspace.ThreadOptions=PSThreadOptions.UseCurrentThread;runspace.Open();
          using(var shell=PowerShell.Create()) {
            shell.Runspace=runspace;shell.AddCommand(Path.Combine(root,"App.ps1"));
            if(args.Length==2 && args[0]=="--smoke-test")shell.AddParameter("SmokeTest",args[1]);
            shell.Invoke();
            if(shell.HadErrors)throw new Exception(shell.Streams.Error[0].ToString());
            return 0;
          }
        }
      }catch(Exception e){MessageBox.Show(e.Message,"TRINITY Installer",MessageBoxButtons.OK,MessageBoxIcon.Error);return 1;}
    }
  }
}
