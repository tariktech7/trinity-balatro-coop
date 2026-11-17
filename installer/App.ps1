param([string]$SmokeTest)
$ErrorActionPreference='Stop'
try{
  Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Windows.Forms
  . (Join-Path $PSScriptRoot 'Core.ps1')
  New-Item -ItemType Directory -Force -Path $script:HomePath|Out-Null
  $configPath=Join-Path $script:HomePath 'preferences.json'
  $script:preferences=@{privateGitHub=$false;gamePath=''}
  if(Test-Path -LiteralPath $configPath){try{$saved=Get-Content -LiteralPath $configPath -Raw|ConvertFrom-Json;$script:preferences.privateGitHub=$saved.privateGitHub -eq $true;$script:preferences.gamePath=[string]$saved.gamePath}catch{}}
  [xml]$xaml=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="TRINITY Installer" Width="680" Height="640" MinWidth="580" MinHeight="600" WindowStartupLocation="CenterScreen" Background="#142429" Foreground="#F6F2E8" FontFamily="Segoe UI">
 <Window.Resources>
  <Style TargetType="Button"><Setter Property="Padding" Value="16,10"/><Setter Property="Margin" Value="0,0,8,8"/><Setter Property="Foreground" Value="White"/><Setter Property="Background" Value="#356D62"/><Setter Property="BorderThickness" Value="0"/><Setter Property="Cursor" Value="Hand"/></Style>
  <Style TargetType="TextBox"><Setter Property="Padding" Value="10"/><Setter Property="Foreground" Value="#EFF4EF"/><Setter Property="Background" Value="#20363C"/><Setter Property="BorderBrush" Value="#3C555B"/></Style>
 </Window.Resources>
 <Grid Margin="28"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
  <StackPanel Grid.Row="0" Margin="0,0,0,20"><TextBlock Text="TRINITY" FontSize="34" FontWeight="Bold" Foreground="#5FD4A1"/><TextBlock Text="Mod-Installer &amp; Updater" FontSize="16"/><TextBlock Text="Lovely + Steamodded + Trinity. Deine Spielstaende bleiben erhalten." Foreground="#A8BCB9" Margin="0,8,0,0" TextWrapping="Wrap"/><TextBlock Text="Koop-Runs vor Versionswechsel beenden. Alte Zwischenstaende benoetigen gegebenenfalls die alte Modversion." Foreground="#A8BCB9" Margin="0,6,0,0" TextWrapping="Wrap"/></StackPanel>
  <StackPanel Grid.Row="1"><TextBlock Text="Balatro-Spielordner" Margin="0,0,0,6"/><DockPanel><Button x:Name="Browse" Content="Auswaehlen" DockPanel.Dock="Right" Margin="8,0,0,0"/><TextBox x:Name="GamePath"/></DockPanel><TextBlock x:Name="Status" Text="Bereit." Margin="0,12,0,12" TextWrapping="Wrap" Foreground="#F9CB77"/></StackPanel>
  <WrapPanel Grid.Row="2"><Button x:Name="Install" Content="Installieren / Aktualisieren" FontWeight="SemiBold"/><Button x:Name="Check" Content="Nach Updates suchen" Background="#304C60"/></WrapPanel>
  <TextBox Grid.Row="3" x:Name="Log" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" MinHeight="110" Margin="0,6,0,14" Text="Alle Pakete werden vor der Installation geprueft. Vorhandene Moddateien werden gesichert."/>
  <StackPanel Grid.Row="4" x:Name="SettingsPanel" Visibility="Collapsed" Margin="0,0,0,10"><TextBlock Text="Sicherungen und Installationsdaten liegen lokal unter TrinityInstaller." TextWrapping="Wrap" Foreground="#A8BCB9"/><WrapPanel Margin="0,8,0,0"><Button x:Name="Backups" Content="Backups oeffnen" Background="#304C60"/><Button x:Name="Steam" Content="Steam / Balatro installieren" Background="#304C60"/></WrapPanel></StackPanel>
  <DockPanel Grid.Row="5"><Button x:Name="Settings" Content="Einstellungen" Background="#253C42" DockPanel.Dock="Left"/><TextBlock Text="Windows x64  |  1.0.1" Foreground="#8DA5A2" HorizontalAlignment="Right" VerticalAlignment="Center"/></DockPanel>
 </Grid>
</Window>
'@
  $reader=New-Object Xml.XmlNodeReader $xaml;$window=[Windows.Markup.XamlReader]::Load($reader)
  $controls=@{};foreach($name in @('Browse','GamePath','Status','Install','Check','Log','SettingsPanel','Settings','Backups','Steam')){$controls[$name]=$window.FindName($name)}
  $controls.GamePath.Text=if($script:preferences.gamePath){$script:preferences.gamePath}else{Find-Balatro}
  $script:job=$null;$script:loginWindow=$null;$script:settingsClicks=0;$script:lastClick=[DateTime]::MinValue
  function Save-Preferences {
    $script:preferences.gamePath=$controls.GamePath.Text
    [IO.File]::WriteAllText($configPath,($script:preferences|ConvertTo-Json))
  }
  function Start-InstallerJob([string]$Mode){
    if($script:job -and -not $script:job.process.HasExited){return}
    Save-Preferences
    $directory=Join-Path $script:HomePath ('jobs\'+[guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $directory|Out-Null
    $info=New-Object Diagnostics.ProcessStartInfo
    $info.FileName=Join-Path ([Environment]::GetFolderPath('System')) 'WindowsPowerShell\v1.0\powershell.exe'
    $arguments=@('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path $PSScriptRoot 'Worker.ps1'),'-Mode',$Mode,'-JobPath',$directory)
    if($controls.GamePath.Text){$arguments+=@('-GamePath',$controls.GamePath.Text)}
    if($script:preferences.privateGitHub){$arguments+='-PrivateGitHub'}
    $info.Arguments=($arguments|ForEach-Object {'"'+$_.Replace('"','\"')+'"'}) -join ' '
    $info.UseShellExecute=$false;$info.CreateNoWindow=$true
    $script:job=@{process=[Diagnostics.Process]::Start($info);directory=$directory;mode=$Mode}
    $controls.Status.Text='Bitte warten ...';$controls.Install.IsEnabled=$false;$controls.Check.IsEnabled=$false;$controls.Browse.IsEnabled=$false
    $controls.Log.Text=''
  }
  $controls.Browse.Add_Click({
    $dialog=New-Object Windows.Forms.FolderBrowserDialog;$dialog.Description='Ordner auswaehlen, in dem Balatro.exe liegt.'
    if($dialog.ShowDialog() -eq [Windows.Forms.DialogResult]::OK){$controls.GamePath.Text=$dialog.SelectedPath;Save-Preferences};$dialog.Dispose()
  })
  $controls.Install.Add_Click({
    if(-not $controls.GamePath.Text){$controls.GamePath.Text=Find-Balatro}
    if(-not $controls.GamePath.Text -or -not (Test-Path -LiteralPath (Join-Path $controls.GamePath.Text 'Balatro.exe'))){
      $controls.SettingsPanel.Visibility='Visible';Start-InstallerJob 'Steam';return
    }
    Start-InstallerJob 'Install'
  })
  $controls.Check.Add_Click({Start-InstallerJob 'Check'})
  $controls.Steam.Add_Click({Start-InstallerJob 'Steam'})
  $controls.Backups.Add_Click({$path=Join-Path $script:HomePath 'backups';New-Item -ItemType Directory -Force -Path $path|Out-Null;Start-Process explorer.exe -ArgumentList ('"'+$path+'"') -WindowStyle Normal})
  $controls.Settings.Add_Click({
    $time=[DateTime]::UtcNow
    if(($time-$script:lastClick).TotalSeconds -gt 1.8){$script:settingsClicks=0}
    $script:lastClick=$time;$script:settingsClicks++
    $controls.SettingsPanel.Visibility='Visible'
    if($script:settingsClicks -ge 3){
      $script:settingsClicks=0
      if($script:job -and -not $script:job.process.HasExited){return}
      $script:loginWindow=New-Object Windows.Window
      $script:loginWindow.Title='GitHub-Anmeldung';$script:loginWindow.Width=560;$script:loginWindow.Height=260
      $script:loginWindow.Owner=$window;$script:loginWindow.WindowStartupLocation='CenterOwner';$script:loginWindow.Background='#142429';$script:loginWindow.Foreground='White'
      $panel=New-Object Windows.Controls.StackPanel;$panel.Margin='24'
      $message=New-Object Windows.Controls.TextBlock;$message.Text='Im GitHub-Browserfenster anmelden und den angezeigten Code bestaetigen. Dein Passwort wird ausschliesslich bei GitHub eingegeben.';$message.TextWrapping='Wrap';$message.Margin='0,0,0,14';$panel.Children.Add($message)|Out-Null
      $script:deviceCode=New-Object Windows.Controls.TextBlock;$script:deviceCode.FontSize=28;$script:deviceCode.FontWeight='Bold';$script:deviceCode.Text='Login wird vorbereitet ...';$panel.Children.Add($script:deviceCode)|Out-Null
      $copy=New-Object Windows.Controls.Button;$copy.Content='Code kopieren';$copy.Margin='0,15,0,0';$copy.Padding='8'
      $copy.Add_Click({if($script:deviceCode.Text -match '^[A-Z0-9]{4}-[A-Z0-9]{4}$'){[Windows.Clipboard]::SetText($script:deviceCode.Text)}});$panel.Children.Add($copy)|Out-Null
      $script:loginWindow.Add_Closed({
        if($script:job -and $script:job.mode -eq 'Login' -and -not $script:job.process.HasExited){[IO.File]::WriteAllText((Join-Path $script:job.directory 'cancel.request'),'cancel')}
      })
      $script:loginWindow.Content=$panel;$script:loginWindow.Show();Start-InstallerJob 'Login'
    }
  })
  $timer=New-Object Windows.Threading.DispatcherTimer;$timer.Interval=[TimeSpan]::FromMilliseconds(250)
  $timer.Add_Tick({
    if(-not $script:job){return}
    $progress=Join-Path $script:job.directory 'progress.txt'
    if(Test-Path -LiteralPath $progress){
      try{$contents=[IO.File]::ReadAllText($progress)}catch{return}
      $controls.Log.Text=$contents;$controls.Log.ScrollToEnd()
      if($script:loginWindow -and $contents -match '\b([A-Z0-9]{4}-[A-Z0-9]{4})\b'){$script:deviceCode.Text=$Matches[1]}
    }
    if($script:job.process.HasExited){
      $resultPath=Join-Path $script:job.directory 'result.json'
      if(Test-Path -LiteralPath $resultPath){
        try{
          $result=Get-Content -LiteralPath $resultPath -Raw|ConvertFrom-Json;$controls.Status.Text=$result.message
          if($result.gamePath -and -not $controls.GamePath.Text){$controls.GamePath.Text=$result.gamePath}
          if($result.authenticated){$script:preferences.privateGitHub=$true;Save-Preferences;if($script:loginWindow){$script:loginWindow.Close();$script:loginWindow=$null}}
        }catch{$controls.Status.Text='Antwort konnte nicht gelesen werden. Details im Protokoll.'}
      }else{$controls.Status.Text='Vorgang wurde abgebrochen. Keine erfolgreiche Installation bestaetigt.'}
      $script:job=$null;$controls.Install.IsEnabled=$true;$controls.Check.IsEnabled=$true;$controls.Browse.IsEnabled=$true
      if($script:closeAfterCancel){$window.Close()}
    }
  });$timer.Start()
  $window.Add_Closing({param($sender,$event)
    if($script:job -and -not $script:job.process.HasExited){
      $event.Cancel=$true
      if($script:job.mode -eq 'Login'){$script:closeAfterCancel=$true;[IO.File]::WriteAllText((Join-Path $script:job.directory 'cancel.request'),'cancel')}
      else{$controls.Status.Text='Vorgang noch aktiv. Bitte bis zum Abschluss warten, damit ein Update sicher beendet wird.'}
    }
  })
  if($SmokeTest){$window.Add_ContentRendered({[IO.File]::WriteAllText($SmokeTest,'WPF window rendered');$window.Close()})}
  else{$window.Add_ContentRendered({Start-InstallerJob 'Check'})}
  $null=$window.ShowDialog();$timer.Stop()
}catch{
  if($SmokeTest){[IO.File]::WriteAllText($SmokeTest,('ERROR: '+$_))}
  else{[Windows.MessageBox]::Show($_.Exception.Message,'TRINITY Installer')|Out-Null}
  exit 1
}
