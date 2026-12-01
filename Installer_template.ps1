#requires -Version 5.1
# EMMANUEL OPTIMIZER - Instalador / Installer  (by Emmanuel MTA)
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms, System.Drawing
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

$global:AppName   = 'Emmanuel Optimizer'
$global:AppVer    = '__VERSION__'
$global:SiteUrl   = 'https://emmanueloptimizer.vercel.app/'
$global:DiscordUrl = 'https://discord.gg/asWjgY7uPB'
$global:ExeName   = 'EmmanuelOptimizer.exe'
$global:RegKey    = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\EmmanuelOptimizer'
$global:LogoB64   = '__LOGO__'
$global:PayloadB64 = '__PAYLOAD__'
$global:DefaultDir = Join-Path $env:LOCALAPPDATA 'Programs\Emmanuel Optimizer'

# ---------------------------------------------------------------- IDIOMAS
$global:lc = [System.Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName
if (@('es', 'en', 'pt', 'fr', 'de', 'it') -notcontains $global:lc) { $global:lc = 'en' }
$global:S = @{
 es = @{ inst = 'Instalar Emmanuel Optimizer'; already = 'Emmanuel Optimizer ya está instalado'; ver = 'Versión'; folder = 'Carpeta de instalación:'; change = 'Cambiar'
         accept1 = 'Acepto los '; terms = 'Términos de uso'; accept2 = ' y la '; priv = 'Política de privacidad'; accept3 = ' y confirmo que tengo al menos 18 años'
         btnInstall = 'Instalar'; btnReinstall = 'Reinstalar / Actualizar'; btnUninstall = 'Desinstalar'; installing = 'Instalando...'; done = 'Instalación completada'
         open = 'Abrir ahora'; close = 'Cerrar'; confirmUn = '¿Desinstalar Emmanuel Optimizer? Tus ajustes de Windows NO se revierten (hazlo antes desde la app con "Revertir TODO").'; uninstalled = 'Desinstalado correctamente'; err = 'Error' }
 en = @{ inst = 'Install Emmanuel Optimizer'; already = 'Emmanuel Optimizer is already installed'; ver = 'Version'; folder = 'Install folder:'; change = 'Change'
         accept1 = 'I accept the '; terms = 'Terms of use'; accept2 = ' and the '; priv = 'Privacy policy'; accept3 = ' and confirm I am at least 18 years old'
         btnInstall = 'Install'; btnReinstall = 'Reinstall / Update'; btnUninstall = 'Uninstall'; installing = 'Installing...'; done = 'Installation complete'
         open = 'Open now'; close = 'Close'; confirmUn = 'Uninstall Emmanuel Optimizer? Your Windows tweaks are NOT reverted (do it first in the app with "Revert ALL").'; uninstalled = 'Uninstalled successfully'; err = 'Error' }
 pt = @{ inst = 'Instalar Emmanuel Optimizer'; already = 'Emmanuel Optimizer já está instalado'; ver = 'Versão'; folder = 'Pasta de instalação:'; change = 'Alterar'
         accept1 = 'Aceito os '; terms = 'Termos de uso'; accept2 = ' e a '; priv = 'Política de privacidade'; accept3 = ' e confirmo que tenho pelo menos 18 anos'
         btnInstall = 'Instalar'; btnReinstall = 'Reinstalar / Atualizar'; btnUninstall = 'Desinstalar'; installing = 'Instalando...'; done = 'Instalação concluída'
         open = 'Abrir agora'; close = 'Fechar'; confirmUn = 'Desinstalar o Emmanuel Optimizer? Seus ajustes do Windows NÃO são revertidos (faça isso antes no app com "Reverter TUDO").'; uninstalled = 'Desinstalado com sucesso'; err = 'Erro' }
 fr = @{ inst = 'Installer Emmanuel Optimizer'; already = 'Emmanuel Optimizer est déjà installé'; ver = 'Version'; folder = 'Dossier d installation :'; change = 'Changer'
         accept1 = 'J accepte les '; terms = 'Conditions d utilisation'; accept2 = ' et la '; priv = 'Politique de confidentialité'; accept3 = ' et je confirme avoir au moins 18 ans'
         btnInstall = 'Installer'; btnReinstall = 'Réinstaller / Mettre à jour'; btnUninstall = 'Désinstaller'; installing = 'Installation...'; done = 'Installation terminée'
         open = 'Ouvrir'; close = 'Fermer'; confirmUn = 'Désinstaller Emmanuel Optimizer ? Vos réglages Windows ne sont PAS annulés (faites-le avant dans l appli avec "Tout annuler").'; uninstalled = 'Désinstallé avec succès'; err = 'Erreur' }
 de = @{ inst = 'Emmanuel Optimizer installieren'; already = 'Emmanuel Optimizer ist bereits installiert'; ver = 'Version'; folder = 'Installationsordner:'; change = 'Ändern'
         accept1 = 'Ich akzeptiere die '; terms = 'Nutzungsbedingungen'; accept2 = ' und die '; priv = 'Datenschutzerklärung'; accept3 = ' und bestätige, dass ich mindestens 18 Jahre alt bin'
         btnInstall = 'Installieren'; btnReinstall = 'Neu installieren / Aktualisieren'; btnUninstall = 'Deinstallieren'; installing = 'Installiere...'; done = 'Installation abgeschlossen'
         open = 'Jetzt öffnen'; close = 'Schließen'; confirmUn = 'Emmanuel Optimizer deinstallieren? Deine Windows-Tweaks werden NICHT zurückgesetzt (zuerst in der App mit "ALLES zurücksetzen").'; uninstalled = 'Erfolgreich deinstalliert'; err = 'Fehler' }
 it = @{ inst = 'Installa Emmanuel Optimizer'; already = 'Emmanuel Optimizer è già installato'; ver = 'Versione'; folder = 'Cartella di installazione:'; change = 'Cambia'
         accept1 = 'Accetto i '; terms = 'Termini di utilizzo'; accept2 = ' e la '; priv = 'Informativa sulla privacy'; accept3 = ' e confermo di avere almeno 18 anni'
         btnInstall = 'Installa'; btnReinstall = 'Reinstalla / Aggiorna'; btnUninstall = 'Disinstalla'; installing = 'Installazione...'; done = 'Installazione completata'
         open = 'Apri ora'; close = 'Chiudi'; confirmUn = 'Disinstallare Emmanuel Optimizer? Le modifiche a Windows NON vengono annullate (fallo prima nell app con "Annulla TUTTO").'; uninstalled = 'Disinstallato con successo'; err = 'Errore' }
}
$global:T = $global:S[$global:lc]

# ---------------------------------------------------------------- ESTADO
$global:installed = $false; $global:curDir = $global:DefaultDir; $global:curVer = ''
try {
    $rk = Get-ItemProperty -Path $global:RegKey -ErrorAction Stop
    if ($rk.InstallLocation -and (Test-Path (Join-Path $rk.InstallLocation $global:ExeName))) { $global:installed = $true; $global:curDir = [string]$rk.InstallLocation; $global:curVer = [string]$rk.DisplayVersion }
} catch {}
$global:selfExe = ''
try { $global:selfExe = [System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName } catch {}

# ---------------------------------------------------------------- XAML
$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Emmanuel Optimizer" Width="820" Height="540" WindowStartupLocation="CenterScreen"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" ResizeMode="NoResize" FontFamily="Segoe UI">
  <Window.Resources>
    <Style x:Key="Btn" TargetType="Button">
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="Background" Value="#1E8CFF"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="FontSize" Value="14"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Padding" Value="22,13"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" CornerRadius="12" Padding="{TemplateBinding Padding}" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bd" Property="Opacity" Value="0.88"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="bd" Property="Opacity" Value="0.38"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="BtnGhost" TargetType="Button" BasedOn="{StaticResource Btn}">
      <Setter Property="Background" Value="#08080B"/>
      <Setter Property="BorderBrush" Value="#383843"/>
      <Setter Property="BorderThickness" Value="1"/>
    </Style>
    <Style x:Key="Round" TargetType="Button">
      <Setter Property="Width" Value="40"/><Setter Property="Height" Value="40"/>
      <Setter Property="Foreground" Value="#9A9AA6"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FontFamily" Value="Segoe MDL2 Assets"/>
      <Setter Property="FontSize" Value="18"/>
      <Setter Property="Margin" Value="0,0,10,0"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" CornerRadius="20" Background="Transparent">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#1C1C23"/>
                <Setter Property="Foreground" Value="#FFFFFF"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>
  <Border Margin="10" CornerRadius="18" BorderBrush="#23232B" BorderThickness="1">
    <Border.Background>
      <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
        <GradientStop Color="#0B1630" Offset="0"/>
        <GradientStop Color="#050507" Offset="0.45"/>
        <GradientStop Color="#050507" Offset="1"/>
      </LinearGradientBrush>
    </Border.Background>
    <Border.Effect><DropShadowEffect Color="#1E8CFF" BlurRadius="26" ShadowDepth="0" Opacity="0.30"/></Border.Effect>
    <Grid Margin="38,26,38,28">
      <Grid.RowDefinitions>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="*"/>
        <RowDefinition Height="Auto"/>
      </Grid.RowDefinitions>
      <Grid x:Name="TitleBar" Grid.Row="0" Background="Transparent">
        <StackPanel Orientation="Horizontal">
          <Image x:Name="imgLogo" Width="44" Height="44"/>
          <TextBlock VerticalAlignment="Center" Margin="12,0,0,0" FontSize="20" FontWeight="Bold">
            <Run Foreground="White" Text="Emmanuel "/><Run Foreground="#2F9BFF" Text="Optimizer"/>
          </TextBlock>
        </StackPanel>
        <Button x:Name="btnX" Content="&#xE711;" Style="{StaticResource Round}" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0" Width="34" Height="34" FontSize="12"/>
      </Grid>
      <StackPanel Grid.Row="1" Margin="0,44,0,0">
        <TextBlock x:Name="txtTitle" Foreground="White" FontSize="32" FontWeight="Bold" TextWrapping="Wrap"/>
        <TextBlock x:Name="txtVersion" Foreground="#6E6E7A" FontSize="14" Margin="0,6,0,0"/>
      </StackPanel>
      <StackPanel Grid.Row="2" VerticalAlignment="Center" Margin="0,22,0,0">
        <Border CornerRadius="14" Background="#0B0B0F" BorderBrush="#23232B" BorderThickness="1">
          <StackPanel>
            <Grid Margin="22,18,22,16">
              <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
              <StackPanel>
                <TextBlock x:Name="txtFolderLabel" Foreground="#6E6E7A" FontSize="13"/>
                <TextBlock x:Name="txtPath" Foreground="White" FontSize="16" FontWeight="SemiBold" Margin="0,4,0,0" TextTrimming="CharacterEllipsis"/>
              </StackPanel>
              <Button x:Name="btnChange" Grid.Column="1" Style="{StaticResource BtnGhost}" Padding="14,8" FontSize="12.5" VerticalAlignment="Center"/>
            </Grid>
            <Border Height="1" Background="#23232B"/>
            <StackPanel Margin="22,16,22,18">
              <CheckBox x:Name="chk" VerticalAlignment="Center"/>
              <ProgressBar x:Name="prog" Height="6" Margin="0,16,0,0" Minimum="0" Maximum="100" Visibility="Collapsed" Foreground="#1E8CFF" Background="#1C1C23" BorderThickness="0"/>
              <TextBlock x:Name="txtStatus" Foreground="#3DDC84" FontSize="13" Margin="0,10,0,0" Visibility="Collapsed"/>
            </StackPanel>
          </StackPanel>
        </Border>
      </StackPanel>
      <Grid Grid.Row="3" Margin="0,18,0,0">
        <StackPanel Orientation="Horizontal" HorizontalAlignment="Left" VerticalAlignment="Center">
          <Button x:Name="btnWeb" Content="&#xE774;" Style="{StaticResource Round}" ToolTip="Web"/>
          <Button x:Name="btnDiscord" Content="&#xE8F2;" Style="{StaticResource Round}" ToolTip="Discord"/>
        </StackPanel>
        <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
          <Button x:Name="btnUninstall" Style="{StaticResource BtnGhost}" MinWidth="170" Margin="0,0,12,0"/>
          <Button x:Name="btnInstall" Style="{StaticResource Btn}" MinWidth="210"/>
        </StackPanel>
      </Grid>
    </Grid>
  </Border>
</Window>
'@

$reader = New-Object System.Xml.XmlNodeReader ([xml]$xaml)
$global:win = [Windows.Markup.XamlReader]::Load($reader)
$global:ui = @{}
foreach ($n in @('TitleBar', 'imgLogo', 'btnX', 'txtTitle', 'txtVersion', 'txtFolderLabel', 'txtPath', 'btnChange', 'chk', 'prog', 'txtStatus', 'btnWeb', 'btnDiscord', 'btnUninstall', 'btnInstall')) { $global:ui[$n] = $global:win.FindName($n) }

try {
    $bytes = [Convert]::FromBase64String($global:LogoB64)
    $ms = New-Object System.IO.MemoryStream (, $bytes)
    $bmp = New-Object System.Windows.Media.Imaging.BitmapImage
    $bmp.BeginInit(); $bmp.CacheOption = 'OnLoad'; $bmp.StreamSource = $ms; $bmp.EndInit(); $bmp.Freeze()
    $global:ui.imgLogo.Source = $bmp; $global:win.Icon = $bmp
} catch {}

# checkbox con enlaces
$wrap = New-Object System.Windows.Controls.WrapPanel
function New-Txt($t, $link) {
    $tb = New-Object System.Windows.Controls.TextBlock
    $tb.Text = $t; $tb.FontSize = 13.5
    if ($link) {
        $tb.Foreground = [System.Windows.Media.Brushes]::DeepSkyBlue; $tb.Cursor = [System.Windows.Input.Cursors]::Hand
        $tb.Add_MouseLeftButtonDown({ param($s, $e) $e.Handled = $true; Start-Process $global:SiteUrl })
    } else { $tb.Foreground = (New-Object System.Windows.Media.SolidColorBrush ([System.Windows.Media.ColorConverter]::ConvertFromString('#9A9AA6'))) }
    return $tb
}
[void]$wrap.Children.Add((New-Txt $global:T.accept1 $false)); [void]$wrap.Children.Add((New-Txt $global:T.terms $true))
[void]$wrap.Children.Add((New-Txt $global:T.accept2 $false)); [void]$wrap.Children.Add((New-Txt $global:T.priv $true))
[void]$wrap.Children.Add((New-Txt $global:T.accept3 $false))
$global:ui.chk.Content = $wrap
$global:ui.chk.Margin = '0,0,0,0'

$global:dir = $global:curDir
function Refresh-Mode {
    if ($global:installed) {
        $global:ui.txtTitle.Text = $global:T.already
        $global:ui.txtVersion.Text = $global:T.ver + ' ' + $global:curVer
        $global:ui.btnInstall.Content = $global:T.btnReinstall
        $global:ui.btnUninstall.Content = $global:T.btnUninstall
        $global:ui.btnUninstall.Visibility = 'Visible'
        $global:ui.btnChange.Visibility = 'Collapsed'
    } else {
        $global:ui.txtTitle.Text = $global:T.inst
        $global:ui.txtVersion.Text = $global:T.ver + ' ' + $global:AppVer
        $global:ui.btnInstall.Content = $global:T.btnInstall
        $global:ui.btnUninstall.Visibility = 'Collapsed'
        $global:ui.btnChange.Visibility = 'Visible'
    }
    $global:ui.txtFolderLabel.Text = $global:T.folder
    $global:ui.txtPath.Text = $global:dir
    $global:ui.btnChange.Content = $global:T.change
    $global:ui.btnInstall.IsEnabled = [bool]$global:ui.chk.IsChecked
}
Refresh-Mode
$global:ui.chk.Add_Click({ $global:ui.btnInstall.IsEnabled = [bool]$global:ui.chk.IsChecked })

$global:ui.TitleBar.Add_MouseLeftButtonDown({ try { $global:win.DragMove() } catch {} })
$global:ui.btnX.Add_Click({ $global:win.Close() })
$global:ui.btnWeb.Add_Click({ Start-Process $global:SiteUrl })
$global:ui.btnDiscord.Add_Click({ Start-Process $global:DiscordUrl })
$global:ui.btnChange.Add_Click({
    $fd = New-Object System.Windows.Forms.FolderBrowserDialog
    $fd.SelectedPath = $global:dir
    if ($fd.ShowDialog() -eq 'OK') {
        $p = $fd.SelectedPath
        if ((Split-Path $p -Leaf) -notlike '*Emmanuel*') { $p = Join-Path $p 'Emmanuel Optimizer' }
        $global:dir = $p; $global:ui.txtPath.Text = $p
    }
})

function Set-Progress($v, $msg) {
    $global:ui.prog.Visibility = 'Visible'; $global:ui.prog.Value = $v
    $global:ui.txtStatus.Visibility = 'Visible'; $global:ui.txtStatus.Foreground = [System.Windows.Media.Brushes]::LightSkyBlue; $global:ui.txtStatus.Text = $msg
    try { $global:win.Dispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::Background) } catch {}
}
function New-Shortcut($lnk, $target, $icon, $workdir) {
    $ws = New-Object -ComObject WScript.Shell
    $sc = $ws.CreateShortcut($lnk)
    $sc.TargetPath = $target; $sc.WorkingDirectory = $workdir; $sc.IconLocation = $icon; $sc.Description = 'Emmanuel Optimizer'
    $sc.Save()
}
function Do-Install {
    $global:ui.btnInstall.IsEnabled = $false; $global:ui.btnUninstall.IsEnabled = $false
    try {
        $dir = $global:dir
        Set-Progress 8 $global:T.installing
        Get-Process -Name 'EmmanuelOptimizer' -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill(); $_.WaitForExit(3000) } catch {} }
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        Set-Progress 20 $global:T.installing
        $zbytes = [Convert]::FromBase64String($global:PayloadB64)
        $zms = New-Object System.IO.MemoryStream (, $zbytes)
        $zip = New-Object System.IO.Compression.ZipArchive ($zms, [System.IO.Compression.ZipArchiveMode]::Read)
        $total = $zip.Entries.Count; $i = 0
        foreach ($en in $zip.Entries) {
            $i++
            if (-not $en.Name) { continue }
            $dest = Join-Path $dir $en.FullName
            New-Item -ItemType Directory -Force -Path (Split-Path $dest) | Out-Null
            $in = $en.Open(); $out = [System.IO.File]::Create($dest)
            try { $in.CopyTo($out) } finally { $out.Dispose(); $in.Dispose() }
            Set-Progress (20 + [int](50 * $i / $total)) $global:T.installing
        }
        $zip.Dispose()
        # copia del instalador como desinstalador
        $unExe = Join-Path $dir 'Uninstall.exe'
        if ($global:selfExe -and ($global:selfExe -like '*.exe') -and ($global:selfExe -notlike '*powershell*') -and ($global:selfExe -ne $unExe)) { Copy-Item -Path $global:selfExe -Destination $unExe -Force -ErrorAction SilentlyContinue }
        Set-Progress 78 $global:T.installing
        $exe = Join-Path $dir $global:ExeName; $ico = Join-Path $dir 'icon.ico'
        $desk = [Environment]::GetFolderPath('DesktopDirectory')
        New-Shortcut (Join-Path $desk 'Emmanuel Optimizer.lnk') $exe $ico $dir
        $sm = Join-Path ([Environment]::GetFolderPath('Programs')) 'Emmanuel Optimizer'
        New-Item -ItemType Directory -Force -Path $sm | Out-Null
        New-Shortcut (Join-Path $sm 'Emmanuel Optimizer.lnk') $exe $ico $dir
        Set-Progress 90 $global:T.installing
        if (-not (Test-Path $global:RegKey)) { New-Item -Path $global:RegKey -Force | Out-Null }
        $size = [int]((Get-ChildItem $dir -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum / 1KB)
        $vals = @{ DisplayName = $global:AppName; DisplayVersion = $global:AppVer; Publisher = 'Emmanuel MTA'; InstallLocation = $dir; DisplayIcon = $ico; URLInfoAbout = $global:SiteUrl; HelpLink = $global:DiscordUrl }
        foreach ($k in $vals.Keys) { Set-ItemProperty -Path $global:RegKey -Name $k -Value $vals[$k] }
        if (Test-Path $unExe) { Set-ItemProperty -Path $global:RegKey -Name 'UninstallString' -Value ('"' + $unExe + '" /uninstall') }
        New-ItemProperty -Path $global:RegKey -Name 'NoModify' -Value 1 -PropertyType DWord -Force | Out-Null
        New-ItemProperty -Path $global:RegKey -Name 'NoRepair' -Value 1 -PropertyType DWord -Force | Out-Null
        New-ItemProperty -Path $global:RegKey -Name 'EstimatedSize' -Value $size -PropertyType DWord -Force | Out-Null
        Set-Progress 100 $global:T.done
        $global:ui.txtStatus.Foreground = [System.Windows.Media.Brushes]::LightGreen
        $global:installedNow = $exe
        $global:ui.btnUninstall.Content = $global:T.close; $global:ui.btnUninstall.Visibility = 'Visible'; $global:ui.btnUninstall.IsEnabled = $true
        $global:ui.btnUninstall.Tag = 'close'
        $global:ui.btnInstall.Content = $global:T.open; $global:ui.btnInstall.IsEnabled = $true; $global:ui.btnInstall.Tag = 'open'
    } catch {
        $global:ui.txtStatus.Visibility = 'Visible'; $global:ui.txtStatus.Foreground = [System.Windows.Media.Brushes]::OrangeRed
        $global:ui.txtStatus.Text = $global:T.err + ': ' + $_.Exception.Message
        $global:ui.btnInstall.IsEnabled = $true; $global:ui.btnUninstall.IsEnabled = $true
    }
}
function Do-Uninstall {
    $q = [System.Windows.MessageBox]::Show($global:T.confirmUn, 'Emmanuel Optimizer', 'YesNo', 'Question')
    if ($q -ne 'Yes') { return }
    try {
        Get-Process -Name 'EmmanuelOptimizer' -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill(); $_.WaitForExit(3000) } catch {} }
        $desk = [Environment]::GetFolderPath('DesktopDirectory')
        Remove-Item (Join-Path $desk 'Emmanuel Optimizer.lnk') -Force -ErrorAction SilentlyContinue
        Remove-Item (Join-Path ([Environment]::GetFolderPath('Programs')) 'Emmanuel Optimizer') -Recurse -Force -ErrorAction SilentlyContinue
        Remove-Item -Path $global:RegKey -Recurse -Force -ErrorAction SilentlyContinue
        $d = $global:dir
        if ($d -and (Test-Path $d) -and ($d -like '*Emmanuel*')) {
            Start-Process cmd.exe -ArgumentList ('/c ping 127.0.0.1 -n 3 >nul & rmdir /s /q "' + $d + '"') -WindowStyle Hidden
        }
        $global:ui.prog.Visibility = 'Collapsed'
        $global:ui.txtStatus.Visibility = 'Visible'; $global:ui.txtStatus.Foreground = [System.Windows.Media.Brushes]::LightGreen; $global:ui.txtStatus.Text = $global:T.uninstalled
        $global:ui.btnInstall.Visibility = 'Collapsed'; $global:ui.btnUninstall.Content = $global:T.close; $global:ui.btnUninstall.Tag = 'close'
    } catch {
        $global:ui.txtStatus.Visibility = 'Visible'; $global:ui.txtStatus.Foreground = [System.Windows.Media.Brushes]::OrangeRed; $global:ui.txtStatus.Text = $global:T.err + ': ' + $_.Exception.Message
    }
}
$global:ui.btnInstall.Add_Click({
    if ($global:ui.btnInstall.Tag -eq 'open') { Start-Process $global:installedNow; $global:win.Close(); return }
    Do-Install
})
$global:ui.btnUninstall.Add_Click({
    if ($global:ui.btnUninstall.Tag -eq 'close') { $global:win.Close(); return }
    Do-Uninstall
})

if ($args -contains '/uninstall' -and $global:installed) { $global:win.Add_ContentRendered({ Do-Uninstall }) }
[void]$global:win.ShowDialog()
