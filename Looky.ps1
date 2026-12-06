param([switch]$ApplyLive)
# Looky - Windows 11 | PowerShell 5.1 / 7+ | WPF
$ErrorActionPreference = 'Stop'
trap {
    $m = "Looky could not start:`n$($_.Exception.Message)`n(line $($_.InvocationInfo.ScriptLineNumber))"
    try { Add-Content "$env:APPDATA\Looky\error.log" "$(Get-Date -Format s)  $m" } catch { }
    try { if ($script:SplashSync) { $script:SplashSync.Close = $true; Start-Sleep -Milliseconds 500 } } catch { }
    if (-not $ApplyLive) { try { Add-Type -AssemblyName PresentationFramework; [void][Windows.MessageBox]::Show($m, 'Looky') } catch { } }
    [Environment]::Exit(1)
}
$Dir = "$env:APPDATA\Looky"; $CfgFile = "$Dir\config.json"
$Old = "$env:APPDATA\PCCustomiser"; if (-not (Test-Path $Dir) -and (Test-Path $Old)) { Copy-Item $Old $Dir -Recurse -ErrorAction SilentlyContinue }
New-Item $Dir -ItemType Directory -Force | Out-Null
$IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not ([Management.Automation.PSTypeName]'Win').Type) {
Add-Type -TypeDefinition @'
using System; using System.Diagnostics; using System.Runtime.InteropServices;
public class Win {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [StructLayout(LayoutKind.Sequential)] public struct AccentPolicy { public int AccentState; public int AccentFlags; public int GradientColor; public int AnimationId; }
  [StructLayout(LayoutKind.Sequential)] public struct WCAD { public int Attribute; public IntPtr Data; public int SizeOfData; }
  [DllImport("user32.dll")] static extern int SetWindowCompositionAttribute(IntPtr h, ref WCAD d);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr FindWindow(string c, string n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr FindWindowEx(IntPtr p, IntPtr a, string c, string n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int SystemParametersInfo(int a, int b, string c, int d);
  static void Set(IntPtr h, int state, int color) {
    var p = new AccentPolicy { AccentState = state, AccentFlags = 2, GradientColor = color };
    int sz = Marshal.SizeOf(p); IntPtr ptr = Marshal.AllocHGlobal(sz); Marshal.StructureToPtr(p, ptr, false);
    var d = new WCAD { Attribute = 19, Data = ptr, SizeOfData = sz };
    SetWindowCompositionAttribute(h, ref d); Marshal.FreeHGlobal(ptr);
  }
  [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h, int a, ref int v, int s);
  [StructLayout(LayoutKind.Sequential)] public struct MARGINS { public int l, r, t, b; }
  [DllImport("dwmapi.dll")] static extern int DwmExtendFrameIntoClientArea(IntPtr h, ref MARGINS m);
  public static void Backdrop(IntPtr h, int type) {
    int dark = 1, bt = type; DwmSetWindowAttribute(h, 20, ref dark, 4); DwmSetWindowAttribute(h, 38, ref bt, 4); int rc = 2; DwmSetWindowAttribute(h, 33, ref rc, 4);
    var m = new MARGINS { l = -1, r = -1, t = -1, b = -1 }; DwmExtendFrameIntoClientArea(h, ref m);
  }
  public static void Taskbar(int state, int color) {
    IntPtr h = FindWindow("Shell_TrayWnd", null); if (h != IntPtr.Zero) Set(h, state, color);
    IntPtr s = IntPtr.Zero;
    while ((s = FindWindowEx(IntPtr.Zero, s, "Shell_SecondaryTrayWnd", null)) != IntPtr.Zero) Set(s, state, color);
  }
  [DllImport("psapi.dll")] static extern bool EmptyWorkingSet(IntPtr h);
  [DllImport("ntdll.dll")] static extern int NtSetSystemInformation(int cls, ref int info, int len);
  [DllImport("advapi32.dll", SetLastError=true)] static extern bool OpenProcessToken(IntPtr p, int acc, out IntPtr tok);
  [DllImport("advapi32.dll", SetLastError=true, CharSet=CharSet.Unicode)] static extern bool LookupPrivilegeValue(string sys, string name, out long luid);
  [DllImport("advapi32.dll", SetLastError=true)] static extern bool AdjustTokenPrivileges(IntPtr tok, bool dis, ref TokPriv n, int len, IntPtr prev, IntPtr ret);
  [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
  [StructLayout(LayoutKind.Sequential, Pack=1)] struct TokPriv { public int Count; public long Luid; public int Attr; }
  public static int TrimAll() {
    int n = 0;
    foreach (Process p in Process.GetProcesses()) { try { if (EmptyWorkingSet(p.Handle)) n++; } catch { } finally { p.Dispose(); } }
    return n;
  }
  public static void TrimSelf() { try { EmptyWorkingSet(Process.GetCurrentProcess().Handle); } catch { } }
  [DllImport("user32.dll", CharSet=CharSet.Unicode, SetLastError=true)] static extern IntPtr SendMessageTimeout(IntPtr h, uint msg, UIntPtr w, string l, uint flags, uint timeout, out UIntPtr res);
  public static void Broadcast(string what) { UIntPtr r; SendMessageTimeout(new IntPtr(0xffff), 0x1A, UIntPtr.Zero, what, 2, 3000, out r); }
  static bool Priv() {
    IntPtr tok; if (!OpenProcessToken(Process.GetCurrentProcess().Handle, 0x28, out tok)) return false;
    try {
      TokPriv tp = new TokPriv(); tp.Count = 1; tp.Attr = 2;
      if (!LookupPrivilegeValue(null, "SeProfileSingleProcessPrivilege", out tp.Luid)) return false;
      return AdjustTokenPrivileges(tok, false, ref tp, 0, IntPtr.Zero, IntPtr.Zero) && Marshal.GetLastWin32Error() == 0;
    } finally { CloseHandle(tok); }
  }
  public static int Purge(int cmd) { if (!Priv()) return -1; int c = cmd; return NtSetSystemInformation(80, ref c, 4); }

}
'@
}

try { [Win]::SetProcessDPIAware() | Out-Null } catch { }
# ---------- config + live taskbar effect ----------
$Conf = @{ Style = 'Default Windows'; Tint = '000000'; Opacity = 120; Page = 0; Glow = $true; Theme = 'Midnight'; Shadows = $true; Anim = $true; Scale = 1.0; Wallpaper = 'None'; GlowShift = $true; WallPath = ''; WallDim = 0.55; CAccent = '4CC2FF'; CAcc2 = 'B14CFF'; CBg1 = '141626'; CBg2 = '1E1230'; PgFade = $true; PgSlide = $true; PgZoom = $false; PgStagger = $true; Clock = $true; Clock24 = $true; AutoTrim = $true; PauseMin = $true; BulkKill = $false; RPAsked = $false; PgSide = $false; PgBlur = $false; PgBounce = $false; PgSlow = $false; DiscordRP = $true; DiscordId = ''; SmoothScroll = $true; LastNet = ''; ScanAsked = $false; ScanAuto = $false }
if (Test-Path $CfgFile) { (Get-Content $CfgFile -Raw | ConvertFrom-Json).psobject.Properties | ForEach-Object { $Conf[$_.Name] = $_.Value } }
function Save-Conf { if ($script:NoSave) { return }; $Conf | ConvertTo-Json | Set-Content $CfgFile }
$Themes = [ordered]@{ 'Liquid Glass Lite' = @('8FD3FF','D4A5FF','0B1A33','1D0F3A'); 'Midnight' = @('1FB6FF','A64CFF','0E1030','1F0B3D'); 'Ocean' = @('0FE6CC','3A7BFF','06202E','0B2A4A'); 'Rose' = @('FF3D7F','C23CFF','2E0F22','320D3A'); 'Emerald' = @('34F27A','0FD9C2','07261A','06322E'); 'Sunset' = @('FF7A1F','FF3D7F','331408','35101F'); 'Graphite' = @('9AA0B4','6C728A','1A1A1A','262626') }
$ThmCol = if ($Conf.Theme -eq 'Custom') { @($Conf.CAccent, $Conf.CAcc2, $Conf.CBg1, $Conf.CBg2) } elseif ($Themes.Contains([string]$Conf.Theme)) { $Themes[[string]$Conf.Theme] } else { $Themes['Midnight'] }
if ($ThmCol.Count -ne 4 -or @($ThmCol | Where-Object { "$_" -notmatch '^[0-9A-Fa-f]{6}$' }).Count -gt 0) { $ThmCol = $Themes['Midnight'] }
$LG = ([string]$Conf.Theme -eq 'Liquid Glass Lite')
$Conf.Scale = [math]::Min(1.4, [math]::Max(0.8, [double]$Conf.Scale))
function ABGR($a, $hex) {
    $r = [Convert]::ToInt32($hex.Substring(0,2),16); $g = [Convert]::ToInt32($hex.Substring(2,2),16); $b = [Convert]::ToInt32($hex.Substring(4,2),16)
    [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]($a*16777216 + $b*65536 + $g*256 + $r)), 0)
}
function Apply-Style {
    switch ($Conf.Style) {
        'Clear / Transparent' { [Win]::Taskbar(2, 0) }
        'Acrylic Blur'        { [Win]::Taskbar(4, (ABGR ([int]$Conf.Opacity) $Conf.Tint)) }
        'Fluent Dark'         { [Win]::Taskbar(4, (ABGR 204 '202020')) }
        'Solid Tint'          { [Win]::Taskbar(1, (ABGR ([int]$Conf.Opacity) $Conf.Tint)) }
        default               { [Win]::Taskbar(0, 0) }
    }
}
$LookyVer = '1.3.0'; $LookyRepo = 'wilesvi/Looky'
$DiscordId = '1578943273068666920'   # Discord Application ID for Looky Rich Presence
$DiscordArt = $false   # set to $true after uploading an Art Asset named looky in the Discord developer portal
$BulkProcs = @('ms-teams','Teams','Widgets','WidgetService','PhoneExperienceHost','YourPhone','GameBar','GameBarFTServer','Copilot','Cortana','FeedbackHub','HxOutlook','Skype','SkypeApp','CCXProcess','CCLibrary','AdobeIPCBroker','AdobeCollabSync','AcrobatNotification','jusched','MicrosoftEdgeUpdate','EdgeUpdate','GoogleUpdate')
function Stop-Bulk { $n = 0; foreach ($p in @(Get-Process -Name $BulkProcs -ErrorAction SilentlyContinue)) { try { $p.Kill(); $n++ } catch { } }; $n }
if ($ApplyLive) {
    # the hidden startup task: only ever one copy alive (duplicates each hold ~100 MB of PowerShell)
    $script:LiveMx = New-Object Threading.Mutex($false, 'Local\LookyLiveTaskbar')
    if (-not $script:LiveMx.WaitOne(0)) { [Environment]::Exit(0) }
    [GC]::Collect(); while ($true) { try { if (Test-Path $CfgFile) { (Get-Content $CfgFile -Raw | ConvertFrom-Json).psobject.Properties | ForEach-Object { $Conf[$_.Name] = $_.Value } } } catch { }; if ($Conf.Style -ne 'Default Windows') { Apply-Style }; if ($Conf.BulkKill -eq $true) { [void](Stop-Bulk) }; [Win]::TrimSelf(); Start-Sleep 8 }
}

# ---------- colour helpers (shared by the loading screen and the main window) ----------
function HexC($h, $a) { [Windows.Media.Color]::FromArgb([byte]$a, [Convert]::ToByte($h.Substring(0,2),16), [Convert]::ToByte($h.Substring(2,2),16), [Convert]::ToByte($h.Substring(4,2),16)) }
function Shift-Hue($hex, $deg) {
    $r = [Convert]::ToInt32($hex.Substring(0,2),16) / 255.0; $g = [Convert]::ToInt32($hex.Substring(2,2),16) / 255.0; $b = [Convert]::ToInt32($hex.Substring(4,2),16) / 255.0
    $mx = [Math]::Max($r, [Math]::Max($g, $b)); $mn = [Math]::Min($r, [Math]::Min($g, $b)); $d = $mx - $mn
    if ($d -eq 0) { $h = 0.0 } elseif ($mx -eq $r) { $h = 60 * ((($g - $b) / $d) % 6) } elseif ($mx -eq $g) { $h = 60 * ((($b - $r) / $d) + 2) } else { $h = 60 * ((($r - $g) / $d) + 4) }
    if ($h -lt 0) { $h += 360 }
    $sat = $(if ($mx -eq 0) { 0.0 } else { $d / $mx }); $h = ($h + $deg + 720) % 360
    $c = $mx * $sat; $x = $c * (1 - [Math]::Abs((($h / 60) % 2) - 1)); $m = $mx - $c
    switch ([int][Math]::Floor($h / 60)) { 0 { $rr = $c; $gg = $x; $bb = 0 } 1 { $rr = $x; $gg = $c; $bb = 0 } 2 { $rr = 0; $gg = $c; $bb = $x } 3 { $rr = 0; $gg = $x; $bb = $c } 4 { $rr = $x; $gg = 0; $bb = $c } default { $rr = $c; $gg = 0; $bb = $x } }
    '{0:X2}{1:X2}{2:X2}' -f [int][Math]::Round(($rr + $m) * 255), [int][Math]::Round(($gg + $m) * 255), [int][Math]::Round(($bb + $m) * 255)
}
# glow palette: used by the app glow AND the loading screen, so both shift through the same colours
$GlowPal = @(@($ThmCol[0], $ThmCol[1], (Shift-Hue $ThmCol[0] 70), $ThmCol[0]), @($ThmCol[1], (Shift-Hue $ThmCol[1] -70), $ThmCol[0], $ThmCol[1]))

# wallpaper definitions live in one string so the loading screen thread can build the same wallpaper as the app
$WallLib = @'
$WallDefs = [ordered]@{
 'Aurora'         = @('0B1E3F','1B8F8A','7B3FE4','2D9CFF')
 'Sunset Glass'   = @('2A1030','FF7A3D','FF3D8B','8B3DFF')
 'Deep Ocean'     = @('03162B','0E6BA8','19C3D6','3D5BFF')
 'Neon City'      = @('0B0B1A','FF2E93','2EE6FF','7A3DFF')
 'Forest Mist'    = @('071A14','1FAE6B','2DD4BF','7ED957')
 'Graphite Glass' = @('141417','4A5068','8A92B0','2E3350')
}
function Make-Stop($h, $a, $o) { New-Object Windows.Media.GradientStop -ArgumentList @((HexC $h $a), [double]$o) }
function New-WallBitmap($name, $pw, $ph) {
    $c = $WallDefs[$name]
    $dv = New-Object Windows.Media.DrawingVisual; $dc = $dv.RenderOpen()
    $bg = New-Object Windows.Media.LinearGradientBrush; $bg.StartPoint = [Windows.Point]::new(0, 0); $bg.EndPoint = [Windows.Point]::new(1, 1)
    $bg.GradientStops.Add((Make-Stop $c[0] 255 0.0)); $bg.GradientStops.Add((Make-Stop $c[3] 255 1.6))
    $dc.DrawRectangle($bg, $null, [Windows.Rect]::new(0, 0, $pw, $ph))
    foreach ($bl in @(@(0.18, 0.25, 0.55, 1, 235), @(0.82, 0.78, 0.62, 2, 225), @(0.68, 0.12, 0.34, 3, 190), @(0.35, 0.95, 0.30, 1, 150))) {
        $rb = New-Object Windows.Media.RadialGradientBrush
        $rb.GradientStops.Add((Make-Stop $c[$bl[3]] $bl[4] 0.0)); $rb.GradientStops.Add((Make-Stop $c[$bl[3]] 0 1.0))
        $dc.DrawEllipse($rb, $null, [Windows.Point]::new($bl[0] * $pw, $bl[1] * $ph), $bl[2] * $pw, $bl[2] * $pw)
    }
    $dc.Close()
    $rtb = New-Object Windows.Media.Imaging.RenderTargetBitmap -ArgumentList @([int]$pw, [int]$ph, 96.0, 96.0, [Windows.Media.PixelFormats]::Pbgra32)
    $rtb.Render($dv); $rtb.Freeze(); $rtb
}
'@
. ([scriptblock]::Create($WallLib))

# ---------- loading screen ----------
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
try { [Windows.Media.Animation.Timeline]::DesiredFrameRateProperty.OverrideMetadata([Windows.Media.Animation.Timeline], (New-Object Windows.PropertyMetadata -ArgumentList ([object][int]144))) } catch { }   # smoother animations on 120/144Hz screens
$script:SplashT0 = Get-Date
$IconB64 = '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'
try { $iconImg = New-Object Windows.Media.Imaging.BitmapImage; $iconImg.BeginInit(); $iconImg.StreamSource = New-Object IO.MemoryStream (,[Convert]::FromBase64String($IconB64)); $iconImg.CacheOption = 'OnLoad'; $iconImg.EndInit(); $iconImg.Freeze() } catch { $iconImg = $null }
$splashXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" ResizeMode="NoResize" Width="540" Height="400"
        WindowStartupLocation="CenterScreen" Topmost="True" ShowInTaskbar="False" UseLayoutRounding="True" SnapsToDevicePixels="True"
        FontFamily="Segoe UI Variable Display, Segoe UI">
 <Grid Margin="28">
  <Border x:Name="Card" CornerRadius="30" BorderThickness="1" BorderBrush="#33FFFFFF">
   <Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#141626" Offset="0"/><GradientStop Color="#1E1230" Offset="1"/></LinearGradientBrush></Border.Background>
   <Border.Effect><DropShadowEffect BlurRadius="36" ShadowDepth="0" Opacity="0.7" Color="Black"/></Border.Effect>
   <Grid>
    <Grid.Clip><RectangleGeometry Rect="0,0,482,342" RadiusX="29" RadiusY="29"/></Grid.Clip>
    <Grid.RowDefinitions><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
    <Image x:Name="WallBg" Grid.RowSpan="2" Stretch="UniformToFill" Opacity="0" RenderOptions.BitmapScalingMode="HighQuality"/>
     <Rectangle x:Name="WallDim" Grid.RowSpan="2" Opacity="0"><Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#D8141626" Offset="0"/><GradientStop Color="#D81E1230" Offset="1"/></LinearGradientBrush></Rectangle.Fill></Rectangle>
    <Ellipse x:Name="E1" Grid.RowSpan="2" Width="360" Height="360" HorizontalAlignment="Left" VerticalAlignment="Top" Margin="-140,-160,0,0"><Ellipse.Fill><RadialGradientBrush><GradientStop Color="#AA4CC2FF" Offset="0"/><GradientStop Color="#004CC2FF" Offset="1"/></RadialGradientBrush></Ellipse.Fill>
     <Ellipse.RenderTransform><TranslateTransform x:Name="G1"/></Ellipse.RenderTransform></Ellipse>
    <Ellipse x:Name="E2" Grid.RowSpan="2" Width="380" Height="380" HorizontalAlignment="Right" VerticalAlignment="Bottom" Margin="0,0,-150,-170"><Ellipse.Fill><RadialGradientBrush><GradientStop Color="#AAB14CFF" Offset="0"/><GradientStop Color="#00B14CFF" Offset="1"/></RadialGradientBrush></Ellipse.Fill>
     <Ellipse.RenderTransform><TranslateTransform x:Name="G2"/></Ellipse.RenderTransform></Ellipse>
    <Rectangle x:Name="Sheen" Grid.RowSpan="2" Height="150" VerticalAlignment="Top" Visibility="Collapsed"><Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#3CFFFFFF" Offset="0"/><GradientStop Color="#00FFFFFF" Offset="1"/></LinearGradientBrush></Rectangle.Fill></Rectangle>
     <Ellipse x:Name="LogoGlow" Grid.Row="0" Width="190" Height="190" VerticalAlignment="Center" HorizontalAlignment="Center" Margin="0,-156,0,0" IsHitTestVisible="False"><Ellipse.Fill><RadialGradientBrush><GradientStop Color="#664CC2FF" Offset="0"/><GradientStop Color="#004CC2FF" Offset="1"/></RadialGradientBrush></Ellipse.Fill></Ellipse>
    <StackPanel Grid.Row="0" VerticalAlignment="Center" HorizontalAlignment="Center">
     <Image x:Name="Logo" Width="104" Height="104" HorizontalAlignment="Center" Margin="0,0,0,14" RenderOptions.BitmapScalingMode="HighQuality" RenderTransformOrigin="0.5,0.5">
      <Image.RenderTransform><ScaleTransform x:Name="LS" ScaleX="0.85" ScaleY="0.85"/></Image.RenderTransform>
      <Image.Effect><DropShadowEffect BlurRadius="22" ShadowDepth="5" Direction="270" Opacity="0.5" Color="Black"/></Image.Effect></Image>
     <TextBlock x:Name="Ttl" Text="Looky" FontSize="44" FontWeight="SemiBold" Foreground="White" HorizontalAlignment="Center">
      <TextBlock.Effect><DropShadowEffect BlurRadius="8" ShadowDepth="2" Direction="270" Opacity="0.5" Color="Black"/></TextBlock.Effect></TextBlock>
     <TextBlock Text="MAKE WINDOWS YOURS" FontSize="11" FontWeight="SemiBold" Foreground="#4CC2FF" HorizontalAlignment="Center" Margin="0,4,0,28"/>
     <Border Width="210" Height="4" CornerRadius="2" Background="#33FFFFFF" ClipToBounds="True" HorizontalAlignment="Center">
      <Border Width="90" Height="4" CornerRadius="2" HorizontalAlignment="Left"><Border.Background><LinearGradientBrush><GradientStop Color="#4CC2FF" Offset="0"/><GradientStop Color="#B14CFF" Offset="1"/></LinearGradientBrush></Border.Background>
       <Border.RenderTransform><TranslateTransform x:Name="Bar" X="-90"/></Border.RenderTransform></Border>
     </Border>
     <TextBlock x:Name="Msg" Text="Starting..." FontSize="12" Foreground="#D0FFFFFF" HorizontalAlignment="Center" Margin="0,16,0,0"/>
    </StackPanel>
    <TextBlock x:Name="Foot" Grid.Row="1" Text="Looky  v1.0.0" FontSize="11" Foreground="#99FFFFFF" HorizontalAlignment="Center" Margin="0,0,0,16"/>
   </Grid>
  </Border>
 </Grid>
</Window>
'@
$splashXaml = $splashXaml.Replace('4CC2FF','@@A@@').Replace('B14CFF','@@B@@').Replace('141626','@@C@@').Replace('1E1230','@@D@@').Replace('@@A@@',$ThmCol[0]).Replace('@@B@@',$ThmCol[1]).Replace('@@C@@',$ThmCol[2]).Replace('@@D@@',$ThmCol[3])
# The splash runs on its OWN thread so it animates smoothly even while the app is busy loading
$script:SplashSync = [hashtable]::Synchronized(@{ Xaml = $splashXaml; Icon = $iconImg; MsgText = 'Starting...'; Close = $false; Done = $false; Ready = $false; Fail = $false; LG = $LG; Wall = $null; Scale = $Conf.Scale; Anim = ($Conf.Anim -ne $false); Shadows = ($Conf.Shadows -ne $false); Glow = ($Conf.Glow -ne $false); GlowShift = ($Conf.GlowShift -ne $false); WallDim = [double]$Conf.WallDim; Pal = $GlowPal; WallName = [string]$Conf.Wallpaper; WallPath = [string]$Conf.WallPath; WallLib = $WallLib; ThemeName = [string]$Conf.Theme })
try {
    $splashRs = [runspacefactory]::CreateRunspace(); $splashRs.ApartmentState = 'STA'; $splashRs.ThreadOptions = 'ReuseThread'; $splashRs.Open()
    $splashRs.SessionStateProxy.SetVariable('Sync', $script:SplashSync)
    $script:SplashPS = [powershell]::Create(); $script:SplashPS.Runspace = $splashRs
    [void]$script:SplashPS.AddScript({
        try {
            Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
            $win = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader ([xml]$Sync.Xaml)))
            if ($Sync.Icon) { $win.FindName('Logo').Source = $Sync.Icon; $win.Icon = $Sync.Icon }
            $msgTb = $win.FindName('Msg'); $win.Opacity = 0
            function HexC($h, $a) { [Windows.Media.Color]::FromArgb([byte]$a, [Convert]::ToByte($h.Substring(0,2),16), [Convert]::ToByte($h.Substring(2,2),16), [Convert]::ToByte($h.Substring(4,2),16)) }
            # the splash mirrors the user's own UI settings: theme colours (already in the XAML), size, shadows, glow, glow shifting, animations, wallpaper dimming
            $anim = ($Sync.Anim -ne $false); $glowOn = ($Sync.Glow -ne $false)
            $sc = [Math]::Min(1.4, [Math]::Max(0.8, [double]$Sync.Scale))
            if ($sc -ne 1.0) { $win.Content.LayoutTransform = New-Object Windows.Media.ScaleTransform -ArgumentList $sc, $sc; $win.Width = 540 * $sc; $win.Height = 400 * $sc }
            if ($Sync.Shadows -eq $false) { foreach ($sn in 'Card', 'Logo', 'Ttl') { $win.FindName($sn).Effect = $null } }
            $e1 = $win.FindName('E1'); $e2 = $win.FindName('E2'); $lgl = $win.FindName('LogoGlow')
            if (-not $glowOn) { foreach ($ge in $e1, $e2, $lgl) { $ge.Visibility = 'Collapsed' } }
            if ($Sync.LG) {
                $rim = New-Object Windows.Media.LinearGradientBrush; $rim.StartPoint = [Windows.Point]::new(0, 0); $rim.EndPoint = [Windows.Point]::new(1, 1)
                foreach ($rp in @(@(0xC8, 0.0), @(0x30, 0.4), @(0x1C, 0.7), @(0x78, 1.0))) { $rim.GradientStops.Add((New-Object Windows.Media.GradientStop -ArgumentList @([Windows.Media.Color]::FromArgb([byte]$rp[0], 255, 255, 255), [double]$rp[1]))) }
                $card = $win.FindName('Card'); $card.BorderThickness = [Windows.Thickness]1.5; $card.BorderBrush = $rim; $win.FindName('Sheen').Visibility = 'Visible'
            }
            $script:wallSet = $false
            $win.FindName('Foot').Text = "Looky  v1.0.0   $([char]0x00B7)   $($Sync.ThemeName) theme"
            # build the user's wallpaper right here so the loading screen has it from the very first frame
            try {
                $ws = $null
                if ($Sync.WallName -eq 'Custom' -and $Sync.WallPath -and (Test-Path $Sync.WallPath)) {
                    $bi = New-Object Windows.Media.Imaging.BitmapImage; $bi.BeginInit(); $bi.UriSource = [Uri]$Sync.WallPath; $bi.DecodePixelWidth = 960; $bi.CacheOption = 'OnLoad'; $bi.EndInit(); $bi.Freeze(); $ws = $bi
                } else {
                    . ([scriptblock]::Create($Sync.WallLib))
                    if ($WallDefs.Contains([string]$Sync.WallName)) { $ws = New-WallBitmap ([string]$Sync.WallName) 960 540 }
                }
                if ($ws) {
                    $win.FindName('WallBg').Source = $ws; $win.FindName('WallBg').Opacity = 1
                    $win.FindName('WallDim').Opacity = [Math]::Max(0.1, [Math]::Min(0.95, [double]$Sync.WallDim)); $script:wallSet = $true
                }
            } catch { }
            $sEase = New-Object Windows.Media.Animation.SineEase -Property @{ EasingMode = 'EaseInOut' }
            $qEase = New-Object Windows.Media.Animation.QuinticEase -Property @{ EasingMode = 'EaseOut' }
            $ls = $win.FindName('LS')
            if ($anim) {
                $win.BeginAnimation([Windows.UIElement]::OpacityProperty, (New-Object Windows.Media.Animation.DoubleAnimation -Property @{ From = 0.0; To = 1.0; Duration = [TimeSpan]::FromMilliseconds(450) }))
                foreach ($p in 'ScaleXProperty','ScaleYProperty') { $ls.BeginAnimation([Windows.Media.ScaleTransform]::$p, (New-Object Windows.Media.Animation.DoubleAnimation -Property @{ From = 0.8; To = 1.0; Duration = [TimeSpan]::FromMilliseconds(800); EasingFunction = $qEase })) }
            } else { $win.Opacity = 1; $ls.ScaleX = 1.0; $ls.ScaleY = 1.0 }
            $win.FindName('Bar').BeginAnimation([Windows.Media.TranslateTransform]::XProperty, (New-Object Windows.Media.Animation.DoubleAnimation -Property @{ From = -90.0; To = 210.0; Duration = [TimeSpan]::FromMilliseconds(1100); RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever; EasingFunction = $sEase }))
            if ($anim -and $glowOn) {
                foreach ($n in 'G1','G2') { $g = $win.FindName($n); $dr = $(if ($n -eq 'G1') { 1 } else { -1 })
                    $g.BeginAnimation([Windows.Media.TranslateTransform]::XProperty, (New-Object Windows.Media.Animation.DoubleAnimation -Property @{ From = 0.0; To = 50.0 * $dr; Duration = [TimeSpan]::FromSeconds(3); AutoReverse = $true; RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever; EasingFunction = $sEase })) }
                $lgl.BeginAnimation([Windows.UIElement]::OpacityProperty, (New-Object Windows.Media.Animation.DoubleAnimation -Property @{ From = 0.55; To = 1.0; Duration = [TimeSpan]::FromMilliseconds(1400); AutoReverse = $true; RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever; EasingFunction = $sEase }))
                # glow colour shifting: same palette as the app, on a faster cycle so it is visible during a short splash
                if ($Sync.GlowShift -ne $false -and $Sync.Pal) {
                    try {
                        $cyc = @(5.0, 7.0)
                        for ($oi = 0; $oi -lt 2; $oi++) {
                            $st = $win.FindName("E$($oi + 1)").Fill.GradientStops
                            for ($si = 0; $si -lt 2; $si++) {
                                $alpha = $(if ($si -eq 0) { 0xAA } else { 0 })
                                $ca = New-Object Windows.Media.Animation.ColorAnimationUsingKeyFrames; $ca.Duration = [TimeSpan]::FromSeconds($cyc[$oi]); $ca.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever
                                for ($k = 0; $k -lt 4; $k++) {
                                    $kf = New-Object Windows.Media.Animation.SplineColorKeyFrame; $kf.Value = (HexC ([string]$Sync.Pal[$oi][$k]) $alpha); $kf.KeyTime = [Windows.Media.Animation.KeyTime]::FromPercent($k / 3.0)
                                    $kf.KeySpline = New-Object Windows.Media.Animation.KeySpline -ArgumentList @(0.4, 0.0, 0.6, 1.0); [void]$ca.KeyFrames.Add($kf)
                                }
                                $st[$si].BeginAnimation([Windows.Media.GradientStop]::ColorProperty, $ca)
                            }
                        }
                    } catch { }
                }
            }
            $script:lastMsg = ''; $script:closing = $false
            $timer = New-Object Windows.Threading.DispatcherTimer; $timer.Interval = [TimeSpan]::FromMilliseconds(40)
            $script:splashT0 = Get-Date
            $timer.Add_Tick({
                if (((Get-Date) - $script:splashT0).TotalSeconds -gt 10) { $Sync.Close = $true }
                if ($Sync.Wall -and -not $script:wallSet) {
                    $script:wallSet = $true; $wi = $win.FindName('WallBg'); $wi.Source = $Sync.Wall
                    $wo = $win.FindName('WallDim'); $wd = [Math]::Max(0.1, [Math]::Min(0.95, [double]$Sync.WallDim))
                    if ($anim) {
                        $wi.BeginAnimation([Windows.UIElement]::OpacityProperty, (New-Object Windows.Media.Animation.DoubleAnimation -Property @{ From = 0.0; To = 1.0; Duration = [TimeSpan]::FromMilliseconds(500) }))
                        $wo.BeginAnimation([Windows.UIElement]::OpacityProperty, (New-Object Windows.Media.Animation.DoubleAnimation -Property @{ From = 0.0; To = $wd; Duration = [TimeSpan]::FromMilliseconds(500) }))
                    } else { $wi.Opacity = 1; $wo.Opacity = $wd }
                }
                if ($Sync.MsgText -ne $script:lastMsg) { $script:lastMsg = $Sync.MsgText; $msgTb.Text = $script:lastMsg }
                if ($Sync.Close -and -not $script:closing) {
                    $script:closing = $true
                    if ($anim) {
                        $fo = New-Object Windows.Media.Animation.DoubleAnimation -Property @{ To = 0.0; Duration = [TimeSpan]::FromMilliseconds(300) }
                        $fo.Add_Completed({ $win.Close(); $Sync.Done = $true; $win.Dispatcher.InvokeShutdown() })
                        $win.BeginAnimation([Windows.UIElement]::OpacityProperty, $fo)
                    } else { $win.Close(); $Sync.Done = $true; $win.Dispatcher.InvokeShutdown() }
                }
            })
            $win.Add_ContentRendered({ $Sync.Ready = $true })
            $win.Show(); $timer.Start()
            [Windows.Threading.Dispatcher]::Run()
        } catch { $Sync.Fail = $true; $Sync.Err = $_.Exception.Message; $Sync.Done = $true }
    })
    [void]$script:SplashPS.BeginInvoke()
    $t0 = Get-Date
    while (-not $script:SplashSync.Ready -and -not $script:SplashSync.Fail -and ((Get-Date) - $t0).TotalMilliseconds -lt 3000) { Start-Sleep -Milliseconds 20 }
} catch { $script:SplashSync.Fail = $true }
function Splash-Msg($t) { if ($script:SplashSync) { $script:SplashSync.MsgText = $t } }
function Wait-Splash {
    try { if ($script:SplashSync -and -not $script:SplashSync.Fail) { $left = 1000 - ((Get-Date) - $script:SplashT0).TotalMilliseconds; if ($left -gt 0) { Start-Sleep -Milliseconds ([int]$left) } } } catch { }
}
function Close-Splash {
    # non-blocking: the splash fades out on its own thread while the app window fades in
    if ($script:SplashSync) { $script:SplashSync.MsgText = 'Welcome to Looky'; $script:SplashSync.Close = $true }
}
function Clean-Splash {
    try {
        if ($script:SplashSync.Fail -and $script:SplashSync.Err) { Add-Content "$Dir\splash-error.log" "$(Get-Date -Format s)  $($script:SplashSync.Err)" }
        foreach ($e in @($script:SplashPS.Streams.Error)) { Add-Content "$Dir\splash-error.log" "$(Get-Date -Format s)  $e" }
    } catch { }
}

Splash-Msg 'Loading settings...'
# ---------- tweak definitions ----------
$P = 'HKCU:\Software\Microsoft\Windows\CurrentVersion'; $Adv = "$P\Explorer\Advanced"; $Clsid = '{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}'
$HDI = "$P\Explorer\HideDesktopIcons\NewStartPanel"; $Pers = "$P\Themes\Personalize"
function T($page, $name, $path, $key, $on, $off, $def, $kind = 'Reg', $type = 'DWord') {
    @{ Page = $page; Name = $name; Path = $path; Key = $key; On = $on; Off = $off; Def = $def; Kind = $kind; Type = $type }
}
$TB = 'Taskbar Studio'; $TH = 'Theme & Colours'; $ST = 'Start & Menus'; $EX = 'Explorer & Desktop'; $PV = 'Privacy & System'; $OP = 'PC Optimization'; $SE = 'Settings'; $PF = 'Performance & Fixes'; $GM = 'FPS & Gaming'; $NT = 'Internet'; $DB = 'Debloat'
$Tweaks = @(
 (T $TB 'Left-align taskbar icons' $Adv 'TaskbarAl' 0 1 1),
 (T $TB 'Small taskbar icons' $Adv 'TaskbarSi' 0 1 1),
 (T $TB 'Auto-hide taskbar' "$P\Explorer\StuckRects3" 'Settings' $null $null $null 'AutoHide' 'Binary'),
 (T $TB 'Hide search box' "$P\Search" 'SearchboxTaskbarMode' 0 1 1),
 (T $TB 'Hide Task View button' $Adv 'ShowTaskViewButton' 0 1 1),
 (T $TB 'Hide Widgets button' $Adv 'TaskbarDa' 0 1 1),
 (T $TB 'End Task in taskbar right-click' "$Adv\TaskbarDeveloperSettings" 'TaskbarEndTask' 1 0 0),
 (T $TB 'Remove taskbar thumbnail hover delay' $Adv 'ExtendedUIHoverTime' 1 $null $null),
 (T $TH 'Dark mode: Windows' $Pers 'SystemUsesLightTheme' 0 1 1),
 (T $TH 'Dark mode: apps' $Pers 'AppsUseLightTheme' 0 1 1),
 (T $TH 'Coloured title bars and borders' 'HKCU:\Software\Microsoft\Windows\DWM' 'ColorPrevalence' 1 0 0),
 (T $TH 'Disable window animations' 'HKCU:\Control Panel\Desktop\WindowMetrics' 'MinAnimate' '0' '1' '1' 'Reg' 'String'),
 (T $TH 'Disable Aero Shake' $Adv 'DisallowShaking' 1 0 0),
 (T $TH 'Snap layouts flyout' $Adv 'EnableSnapAssistFlyout' 1 0 1),
 (T $TH 'Snap Assist suggestions' $Adv 'SnapAssist' 1 0 1),
 (T $ST 'Classic right-click menu' "HKCU:\Software\Classes\CLSID\$Clsid\InprocServer32" $null $null $null $null 'Classic'),
 (T $ST 'Hide Recommended in Start' $Adv 'Start_IrisRecommendations' 0 1 1),
 (T $ST 'More pins in Start (denser layout)' $Adv 'Start_Layout' 1 0 0),
 (T $ST 'Disable Bing in Start search' 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' 1 0 0),
 (T $EX 'Show file extensions' $Adv 'HideFileExt' 0 1 1),
 (T $EX 'Show hidden files' $Adv 'Hidden' 1 2 2),
 (T $EX 'Compact Explorer view' $Adv 'UseCompactMode' 1 0 0),
 (T $EX 'Folder windows in separate process' $Adv 'SeparateProcess' 1 0 0),
 (T $EX 'Desktop icon: This PC' $HDI '{20D04FE0-3AEA-1069-A2D8-08002B30309D}' 0 1 1),
 (T $EX 'Desktop icon: Recycle Bin' $HDI '{645FF040-5081-101B-9F08-00AA002F954E}' 0 1 0),
 (T $EX 'Desktop icon: Network' $HDI '{F02C1A0D-BE21-4350-88B0-7367FC96EF3C}' 0 1 1),
 (T $EX "Desktop icon: User's Files" $HDI '{59031a47-3f72-44a7-89c5-5595fe6b30ee}' 0 1 1),
 (T $EX 'Remove "- Shortcut" suffix' "$P\Explorer" 'link' $null $null $null 'Link' 'Binary'),
 (T $TB 'Show seconds in taskbar clock' $Adv 'ShowSecondsInSystemClock' 1 0 0),
 (T $TB 'Never combine taskbar buttons' $Adv 'TaskbarGlomLevel' 2 0 0),
 (T $TB 'Hide taskbar app badges' $Adv 'TaskbarBadges' 0 1 1),
 (T $TH 'Transparency effects' $Pers 'EnableTransparency' 1 0 1),
 (T $TH 'Accent colour on Start and taskbar' $Pers 'ColorPrevalence' 1 0 0),
 (T $TH 'Disable Sticky Keys shortcut popup' 'HKCU:\Control Panel\Accessibility\StickyKeys' 'Flags' '506' '510' '510' 'Reg' 'String'),
 (T $ST 'Hide recently added apps' $Adv 'Start_TrackProgs' 0 1 1),
 (T $ST 'Hide recent items in Start' $Adv 'Start_TrackDocs' 0 1 1),
 (T $ST 'Hide account notifications in Start' $Adv 'Start_AccountNotifications' 0 1 1)
   (T $ST 'Hide recently added apps (policy, admin)' 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer' 'HideRecentlyAddedApps' 1 0 0)
   (T $ST 'Hide Recent section in Start' 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Start' 'ShowRecentSection' 0 1 1),
 (T $EX 'Show full path in title bar' "$P\Explorer\CabinetState" 'FullPath' 1 0 0),
 (T $EX 'Show protected system files' $Adv 'ShowSuperHidden' 1 0 0),
 (T $EX 'Use checkboxes to select items' $Adv 'AutoCheckSelect' 1 0 0),
 (T $EX 'Hide Recent files in Quick access' "$P\Explorer" 'ShowRecent' 0 1 1),
 (T $EX 'Hide Frequent folders in Quick access' "$P\Explorer" 'ShowFrequent' 0 1 1),
 (T $PV 'Turn off advertising ID' "$P\AdvertisingInfo" 'Enabled' 0 1 1),
 (T $PV 'Turn off tips and suggestions' "$P\ContentDeliveryManager" 'SubscribedContent-338389Enabled' 0 1 1),
 (T $PV 'Turn off app suggestions in Settings' "$P\ContentDeliveryManager" 'SubscribedContent-338393Enabled' 0 1 1),
 (T $PV 'Turn off Start menu ads' "$P\ContentDeliveryManager" 'SystemPaneSuggestionsEnabled' 0 1 1),
 (T $PV 'Turn off lock screen tips and ads' "$P\ContentDeliveryManager" 'RotatingLockScreenOverlayEnabled' 0 1 1),
 (T $PV 'Turn off tailored experiences' "$P\Privacy" 'TailoredExperiencesWithDiagnosticDataEnabled' 0 1 1),
 (T $PV 'Disable Xbox Game Bar capture' 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled' 0 1 1),
 (T $OP 'Instant menu response (no menu delay)' 'HKCU:\Control Panel\Desktop' 'MenuShowDelay' '0' '400' '400' 'Reg' 'String'),
 (T $OP 'Skip startup app delay' "$P\Explorer\Serialize" 'StartupDelayInMSec' 0 $null $null),
 (T $OP 'Close hung apps faster at shutdown' 'HKCU:\Control Panel\Desktop' 'WaitToKillAppTimeout' '2000' '5000' '5000' 'Reg' 'String'),
 (T $OP 'Auto-end unresponsive apps' 'HKCU:\Control Panel\Desktop' 'AutoEndTasks' '1' '0' '0' 'Reg' 'String'),
 (T $OP 'Stop apps running in background (may delay notifications)' "$P\BackgroundAccessApplications" 'GlobalUserDisabled' 1 0 0),
 (T $OP 'Game Mode' 'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled' 1 0 1),
 (T $OP 'Turn off search highlights' "$P\SearchSettings" 'IsDynamicSearchBoxEnabled' 0 1 1),
 (T $OP 'Disable Windows Error Reporting' 'HKCU:\Software\Microsoft\Windows\Windows Error Reporting' 'Disabled' 1 0 0),
 (T $OP 'GPU hardware scheduling (admin, reboot)' 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 2 1 $null),
 (T $OP 'Favour foreground apps (admin)' 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl' 'Win32PrioritySeparation' 38 2 2),
 (T $OP 'Disable Fast Startup (admin)' 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled' 0 1 1),
 (T $OP 'Faster service shutdown (admin)' 'HKLM:\SYSTEM\CurrentControlSet\Control' 'WaitToKillServiceTimeout' '2000' '5000' '5000' 'Reg' 'String'),
 (T $OP 'Turn off taskbar animations' $Adv 'TaskbarAnimations' 0 1 1),
 (T $OP 'Turn off translucent selection box' $Adv 'ListviewAlphaSelect' 0 1 1),
 (T $OP 'Turn off icon label shadows' $Adv 'ListviewShadow' 0 1 1),
 (T $OP 'Turn off Game Bar startup panel' 'HKCU:\Software\Microsoft\GameBar' 'ShowStartupPanel' 0 1 1),
 (T $OP 'Turn off AutoPlay' "$P\Explorer\AutoplayHandlers" 'DisableAutoplay' 1 0 0),
 (T $OP 'Disable mouse acceleration (sign out to apply)' 'HKCU:\Control Panel\Mouse' 'MouseSpeed' $null $null $null 'Mouse'),
 (T $OP 'Windows Update downloads without peers (admin)' 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DeliveryOptimization\Config' 'DODownloadMode' 0 1 1),
 (T $OP 'Minimal telemetry (admin)' 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'AllowTelemetry' 0 $null $null),
 (T $OP 'Turn off Activity History (admin)' 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'EnableActivityFeed' 0 $null $null),
  (T $OP 'Keep Windows core in RAM (admin, reboot)' 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' 'DisablePagingExecutive' 1 0 0),
  (T $PF 'Turn off power throttling (admin)' 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' 'PowerThrottlingOff' 1 $null $null),
  (T $PF 'Fix flicker and colour glitches (admin, restart)' 'HKLM:\SOFTWARE\Microsoft\Windows\Dwm' 'OverlayTestMode' 5 $null $null),
   (T $GM 'Disable fullscreen optimisations' 'HKCU:\System\GameConfigStore' 'GameDVR_FSEBehaviorMode' 2 0 0),
   (T $GM 'Windowed game optimisations' 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences' 'DirectXUserGlobalSettings' 'SwapEffectUpgradeEnable=1;' $null $null 'Reg' 'String'),
   (T $GM 'Stop background game recording' "$P\GameDVR" 'AppCaptureEnabled' 0 1 1),
   (T $GM 'Games get more CPU time (admin)' 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' 'Priority' 6 2 2),
   (T $GM 'Games first, background second (admin)' 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' 'SystemResponsiveness' 0 20 20),
   (T $GM 'Network throttling off (admin)' 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' 'NetworkThrottlingIndex' -1 10 10),
   (T $NT 'Stop Windows sharing updates online (admin)' 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' 'DODownloadMode' 0 $null $null)
)
$ByName = @{}; $Tweaks | ForEach-Object { $ByName[$_.Name] = $_ }

function Get-Val($t) { (Get-ItemProperty -Path $t.Path -Name $t.Key -ErrorAction SilentlyContinue).($t.Key) }
function Get-State($t) {
    switch ($t.Kind) {
        'Classic'  { return (Test-Path $t.Path) }
        'Link'     { $v = Get-Val $t; return ($null -ne $v -and $v[0] -eq 0) }
        'AutoHide' { $v = Get-Val $t; return ($null -ne $v -and $v[8] -eq 3) }
        'Mouse'    { return ((Get-Val $t) -eq '0') }
    }
    $v = Get-Val $t
    if ($null -eq $v) { if ($null -eq $t.Def) { return $false }; $v = $t.Def }
    return ($v -eq $t.On)
}
function Set-Tweak($t, $on) {
    switch ($t.Kind) {
        'Classic'  { if ($on) { New-Item $t.Path -Force | Out-Null; Set-ItemProperty $t.Path '(default)' '' } else { Remove-Item "HKCU:\Software\Classes\CLSID\$Clsid" -Recurse -Force -ErrorAction SilentlyContinue }; return }
        'Link'     { if ($on) { Set-ItemProperty $t.Path 'link' ([byte[]](0,0,0,0)) -Type Binary } else { Remove-ItemProperty $t.Path 'link' -ErrorAction SilentlyContinue }; return }
        'AutoHide' { $v = Get-Val $t; $v[8] = $(if ($on) { 3 } else { 2 }); Set-ItemProperty $t.Path 'Settings' $v -Type Binary; return }
        'Mouse'    { $m = $(if ($on) { '0','0','0' } else { '1','6','10' }); Set-ItemProperty $t.Path 'MouseSpeed' $m[0] -Type String; Set-ItemProperty $t.Path 'MouseThreshold1' $m[1] -Type String; Set-ItemProperty $t.Path 'MouseThreshold2' $m[2] -Type String; return }
    }
    if (-not (Test-Path $t.Path)) { New-Item $t.Path -Force | Out-Null }
    $val = if ($on) { $t.On } else { $t.Off }
    if ($null -eq $val) { Remove-ItemProperty $t.Path $t.Key -ErrorAction SilentlyContinue } else { Set-ItemProperty $t.Path $t.Key $val -Type $t.Type }
}

Splash-Msg 'Backing up your current setup...'
# ---------- first-run backup ----------
function Latest-Backup { Get-ChildItem $Dir -Filter 'backup-*.json' -ErrorAction SilentlyContinue | Sort-Object Name | Select-Object -Last 1 }
$Known = @{}
foreach ($f in (Get-ChildItem $Dir -Filter 'backup-*.json' -ErrorAction SilentlyContinue)) { foreach ($e in (Get-Content $f.FullName -Raw | ConvertFrom-Json)) { $Known[$e.Name] = $true } }
$snap = @(foreach ($t in $Tweaks) { if (-not $Known[$t.Name]) { @{ Name = $t.Name; Present = (($t.Kind -ne 'Reg') -or ($null -ne (Get-Val $t))); State = (Get-State $t) } } })
if ($snap.Count) { ConvertTo-Json -InputObject $snap | Set-Content "$Dir\backup-$(Get-Date -Format yyyyMMdd-HHmmss).json" }

Splash-Msg 'Building the interface...'
# ---------- UI ----------
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
$xamlText = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Looky" Width="1000" Height="660" MinWidth="820" MinHeight="520" Background="Transparent" WindowStartupLocation="CenterScreen" FontFamily="Segoe UI Variable Text, Segoe UI" TextOptions.TextFormattingMode="Display" TextOptions.TextRenderingMode="ClearType" SnapsToDevicePixels="True" UseLayoutRounding="True">
 <Window.Resources>
  <Style TargetType="TextBlock"><Setter Property="FontWeight" Value="Medium"/></Style>
  <Style x:Key="SbBtn" TargetType="RepeatButton"><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RepeatButton"><Border Background="Transparent"/></ControlTemplate></Setter.Value></Setter></Style>
  <Style TargetType="ScrollBar"><Setter Property="Width" Value="12"/><Setter Property="Background" Value="Transparent"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ScrollBar"><Grid Background="Transparent"><Track x:Name="PART_Track" IsDirectionReversed="True"><Track.DecreaseRepeatButton><RepeatButton Command="ScrollBar.PageUpCommand" Style="{StaticResource SbBtn}"/></Track.DecreaseRepeatButton><Track.IncreaseRepeatButton><RepeatButton Command="ScrollBar.PageDownCommand" Style="{StaticResource SbBtn}"/></Track.IncreaseRepeatButton><Track.Thumb><Thumb><Thumb.Template><ControlTemplate TargetType="Thumb"><Border Margin="3,0" CornerRadius="3" Background="#55FFFFFF"/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb></Track></Grid></ControlTemplate></Setter.Value></Setter></Style>
  <Style TargetType="Slider"><Setter Property="Height" Value="24"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Slider"><Grid><Border Height="6" CornerRadius="3" Background="#44FFFFFF"/><Track x:Name="PART_Track"><Track.DecreaseRepeatButton><RepeatButton Command="Slider.DecreaseLarge" Style="{StaticResource SbBtn}"/></Track.DecreaseRepeatButton><Track.IncreaseRepeatButton><RepeatButton Command="Slider.IncreaseLarge" Style="{StaticResource SbBtn}"/></Track.IncreaseRepeatButton><Track.Thumb><Thumb Width="18" Height="18"><Thumb.Template><ControlTemplate TargetType="Thumb"><Ellipse Fill="#4CC2FF"/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb></Track></Grid></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="Tg" TargetType="CheckBox"><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
   <Border x:Name="T" Width="44" Height="24" CornerRadius="12" Cursor="Hand"><Border.Background><SolidColorBrush x:Name="TBg" Color="#66FFFFFF"/></Border.Background><Ellipse x:Name="K" Width="16" Height="16" Fill="White" HorizontalAlignment="Left" Margin="4,0"><Ellipse.RenderTransform><TranslateTransform/></Ellipse.RenderTransform></Ellipse></Border>
   <ControlTemplate.Triggers><Trigger Property="IsChecked" Value="True"><Trigger.EnterActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="K" Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.X)" To="20" Duration="0:0:0.3"><DoubleAnimation.EasingFunction><QuinticEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation><ColorAnimation Storyboard.TargetName="TBg" Storyboard.TargetProperty="Color" To="#4CC2FF" Duration="0:0:0.3"/></Storyboard></BeginStoryboard></Trigger.EnterActions><Trigger.ExitActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="K" Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.X)" To="0" Duration="0:0:0.3"><DoubleAnimation.EasingFunction><QuinticEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation><ColorAnimation Storyboard.TargetName="TBg" Storyboard.TargetProperty="Color" To="#66FFFFFF" Duration="0:0:0.3"/></Storyboard></BeginStoryboard></Trigger.ExitActions></Trigger></ControlTemplate.Triggers>
  </ControlTemplate></Setter.Value></Setter></Style>
  <Style TargetType="Button"><Setter Property="Foreground" Value="White"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Background" Value="#2EFFFFFF"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="B" Background="{TemplateBinding Background}" CornerRadius="11" Padding="{TemplateBinding Padding}" BorderThickness="1" BorderBrush="#26FFFFFF"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.82"/></Trigger><Trigger Property="IsPressed" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.6"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="Bt" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}"><Setter Property="Padding" Value="14,8"/><Setter Property="Margin" Value="8,0,0,0"/></Style>
  <Style TargetType="TextBox"><Setter Property="Background" Value="#26FFFFFF"/><Setter Property="Foreground" Value="White"/><Setter Property="CaretBrush" Value="White"/><Setter Property="Padding" Value="10,7"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox"><Border x:Name="Bd" Background="{TemplateBinding Background}" CornerRadius="12" BorderThickness="1" BorderBrush="#22FFFFFF"><Grid><ScrollViewer x:Name="PART_ContentHost"/><TextBlock x:Name="Hint" Text="{TemplateBinding Tag}" Foreground="#80FFFFFF" FontSize="{TemplateBinding FontSize}" Margin="{TemplateBinding Padding}" IsHitTestVisible="False" Visibility="Collapsed" VerticalAlignment="Center"/></Grid></Border><ControlTemplate.Triggers><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Bd" Property="BorderBrush" Value="#4CC2FF"/></Trigger><Trigger Property="Text" Value=""><Setter TargetName="Hint" Property="Visibility" Value="Visible"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style TargetType="ListBoxItem"><Setter Property="Foreground" Value="#F0FFFFFF"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ListBoxItem">
   <Border x:Name="Bd" CornerRadius="12" Padding="16,8" Margin="0,1" Cursor="Hand"><Border.Background><SolidColorBrush x:Name="BdB" Color="#00FFFFFF"/></Border.Background><Border.RenderTransform><TranslateTransform X="0"/></Border.RenderTransform>
    <Grid><Border x:Name="Hov" CornerRadius="12" Background="#18FFFFFF" Margin="-16,-8" Opacity="0"/><Border x:Name="Bar" Width="3" Height="18" CornerRadius="2" Background="#4CC2FF" HorizontalAlignment="Left" Margin="-10,0,0,0" Opacity="0" RenderTransformOrigin="0.5,0.5"><Border.RenderTransform><ScaleTransform ScaleY="0.3"/></Border.RenderTransform></Border><ContentPresenter VerticalAlignment="Center"/></Grid></Border>
   <ControlTemplate.Triggers>
    <Trigger Property="IsMouseOver" Value="True">
     <Trigger.EnterActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="Hov" Storyboard.TargetProperty="Opacity" To="1" Duration="0:0:0.16"/><DoubleAnimation Storyboard.TargetName="Bd" Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.X)" To="3" Duration="0:0:0.2"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation></Storyboard></BeginStoryboard></Trigger.EnterActions>
     <Trigger.ExitActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="Hov" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.24"/><DoubleAnimation Storyboard.TargetName="Bd" Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.X)" To="0" Duration="0:0:0.26"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation></Storyboard></BeginStoryboard></Trigger.ExitActions>
    </Trigger>
    <Trigger Property="IsSelected" Value="True"><Setter Property="Foreground" Value="White"/>
     <Trigger.EnterActions><BeginStoryboard><Storyboard><ColorAnimation Storyboard.TargetName="BdB" Storyboard.TargetProperty="Color" To="#2AFFFFFF" Duration="0:0:0.28"/><DoubleAnimation Storyboard.TargetName="Bar" Storyboard.TargetProperty="Opacity" To="1" Duration="0:0:0.22"/><DoubleAnimation Storyboard.TargetName="Bar" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleY)" To="1" Duration="0:0:0.38"><DoubleAnimation.EasingFunction><BackEase EasingMode="EaseOut" Amplitude="0.5"/></DoubleAnimation.EasingFunction></DoubleAnimation></Storyboard></BeginStoryboard></Trigger.EnterActions>
     <Trigger.ExitActions><BeginStoryboard><Storyboard><ColorAnimation Storyboard.TargetName="BdB" Storyboard.TargetProperty="Color" To="#00FFFFFF" Duration="0:0:0.25"/><DoubleAnimation Storyboard.TargetName="Bar" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.2"/><DoubleAnimation Storyboard.TargetName="Bar" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleY)" To="0.3" Duration="0:0:0.2"/></Storyboard></BeginStoryboard></Trigger.ExitActions>
    </Trigger>
   </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
   <Style TargetType="ToolTip"><Setter Property="Foreground" Value="White"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ToolTip"><Border x:Name="Tb" Background="#F01E1E2A" BorderBrush="#33FFFFFF" BorderThickness="1" CornerRadius="8" Padding="10,6"><ContentPresenter/></Border><ControlTemplate.Triggers><EventTrigger RoutedEvent="FrameworkElement.Loaded"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="Tb" Storyboard.TargetProperty="Opacity" From="0" To="1" Duration="0:0:0.28"/></Storyboard></BeginStoryboard></EventTrigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
</Window.Resources>
 <Grid>
  <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
  <Image x:Name="WallImg" Grid.RowSpan="3" Panel.ZIndex="-3" Stretch="UniformToFill" Visibility="Collapsed" RenderOptions.BitmapScalingMode="HighQuality"/>
  <Rectangle x:Name="BgRect" Grid.RowSpan="3" Panel.ZIndex="-2"><Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#D8141626" Offset="0"/><GradientStop Color="#D81E1230" Offset="1"/></LinearGradientBrush></Rectangle.Fill></Rectangle>
  <Canvas x:Name="Orbs" Grid.RowSpan="3" Panel.ZIndex="-1" IsHitTestVisible="False" ClipToBounds="True">
   <Ellipse Width="460" Height="460" Canvas.Left="-120" Canvas.Top="-140"><Ellipse.Fill><RadialGradientBrush><GradientStop Color="#E64CC2FF" Offset="0"/><GradientStop Color="#004CC2FF" Offset="1"/></RadialGradientBrush></Ellipse.Fill><Ellipse.RenderTransform><TranslateTransform x:Name="O1"/></Ellipse.RenderTransform></Ellipse>
   <Ellipse Width="520" Height="520" Canvas.Left="560" Canvas.Top="250"><Ellipse.Fill><RadialGradientBrush><GradientStop Color="#E6B14CFF" Offset="0"/><GradientStop Color="#00B14CFF" Offset="1"/></RadialGradientBrush></Ellipse.Fill><Ellipse.RenderTransform><TranslateTransform x:Name="O2"/></Ellipse.RenderTransform></Ellipse>
  </Canvas>
  <Grid Margin="16,14"><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
   <Grid><TextBox x:Name="Search" FontSize="14" Padding="40,10,38,10" ToolTip="Search all settings (Ctrl+F)" Tag="Search all settings...  (Ctrl+F)"/>
    <TextBlock Text="&#xE721;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" Foreground="#99FFFFFF" FontSize="14" Margin="15,0,0,0" VerticalAlignment="Center" HorizontalAlignment="Left" IsHitTestVisible="False"/>
    <TextBlock x:Name="Ph" Text="" Foreground="#80FFFFFF" FontSize="14" Margin="41,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
    <Border x:Name="ClrBtn" Width="24" Height="24" CornerRadius="12" Background="#26FFFFFF" HorizontalAlignment="Right" Margin="0,0,9,0" Cursor="Hand" Visibility="Collapsed" ToolTip="Clear (Esc)"><TextBlock Text="&#xE711;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" Foreground="White" FontSize="10" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border></Grid>
   <Button x:Name="BtnRestart" FontWeight="Normal" Grid.Column="1" Content="Restart Explorer" Style="{StaticResource Bt}"/>
   <Button x:Name="BtnRestore" Grid.Column="2" Content="Restore Windows Defaults" Style="{StaticResource Bt}"/>
   <Button x:Name="BtnUndo" Grid.Column="3" Content="Undo" ToolTip="Ctrl+Z" Style="{StaticResource Bt}"/>
  </Grid>
  <Grid Grid.Row="1"><Grid.ColumnDefinitions><ColumnDefinition Width="220"/><ColumnDefinition/></Grid.ColumnDefinitions>
   <Border x:Name="SideP" Margin="12,0,6,4" CornerRadius="22" Background="#14FFFFFF" BorderBrush="#1CFFFFFF" BorderThickness="1" Padding="10,12"><DockPanel><StackPanel DockPanel.Dock="Top" Orientation="Horizontal" Margin="8,0,0,16"><Image x:Name="BrandLogo" Width="44" Height="44" RenderOptions.BitmapScalingMode="HighQuality"/><StackPanel Margin="12,0,0,0" VerticalAlignment="Center"><TextBlock Text="Looky" FontSize="24" FontWeight="Bold" Foreground="White"/><TextBlock Text="Windows customiser" FontWeight="SemiBold" FontSize="11" Foreground="#4CC2FF"/></StackPanel></StackPanel><ListBox x:Name="Nav" Background="Transparent" Foreground="White" BorderThickness="0" FontSize="13" ScrollViewer.VerticalScrollBarVisibility="Hidden" ScrollViewer.HorizontalScrollBarVisibility="Disabled"/></DockPanel></Border>
   <ScrollViewer x:Name="Scroll" Grid.Column="1" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled"><StackPanel x:Name="Stack" Margin="10,0,20,10"/></ScrollViewer>
  </Grid>
  <Border x:Name="StatusBar" Grid.Row="2" Background="#33000000" CornerRadius="16" Margin="14,4,14,14" Padding="18,10"><Grid><TextBlock x:Name="Status" FontSize="13" Foreground="#F2F2F2" Text="Ready." TextTrimming="CharacterEllipsis" Margin="0,0,270,0"/><TextBlock x:Name="Clock" FontSize="12" Foreground="#E6FFFFFF" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,110,0"/><TextBlock Text="Looky v1.3.0" FontWeight="SemiBold" FontSize="12" Foreground="#4CC2FF" HorizontalAlignment="Right" VerticalAlignment="Center"/></Grid></Border>
 </Grid>
</Window>
'@
$xamlText = $xamlText.Replace('4CC2FF','@@A@@').Replace('B14CFF','@@B@@').Replace('141626','@@C@@').Replace('1E1230','@@D@@').Replace('@@A@@',$ThmCol[0]).Replace('@@B@@',$ThmCol[1]).Replace('@@C@@',$ThmCol[2]).Replace('@@D@@',$ThmCol[3])
[xml]$xaml = $xamlText
$w = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $xaml))
if ($iconImg) { $w.Icon = $iconImg; $w.FindName('BrandLogo').Source = $iconImg }
$Search = $w.FindName('Search'); $Ph = $w.FindName('Ph'); $ClrBtn = $w.FindName('ClrBtn'); $StatusBar = $w.FindName('StatusBar'); $Root = $w.Content; $Nav = $w.FindName('Nav'); $Stack = $w.FindName('Stack'); $StatusTb = $w.FindName('Status'); $ScrollV = $w.FindName('Scroll')
$StackT = New-Object Windows.Media.TranslateTransform; $StackS = New-Object Windows.Media.ScaleTransform; $StackG = New-Object Windows.Media.TransformGroup
$StackG.Children.Add($StackS) | Out-Null; $StackG.Children.Add($StackT) | Out-Null; $Stack.RenderTransform = $StackG; $Stack.RenderTransformOrigin = [Windows.Point]::new(0.5, 0.15)
# never let one failed handler freeze or kill the window
$w.Dispatcher.Add_UnhandledException({ param($sn, $ev) try { Add-Content "$Dir\error.log" "$(Get-Date -Format s)  UI: $($ev.Exception.Message)" } catch { }; $ev.Handled = $true })
# debounced save / style / scale: dragging a slider or typing no longer hammers the disk, registry and layout on every tick
$script:StyleDirty = $false
$script:SaveT = New-Object Windows.Threading.DispatcherTimer; $script:SaveT.Interval = [TimeSpan]::FromMilliseconds(350)
$script:SaveT.Add_Tick({ $script:SaveT.Stop(); try { Save-Conf } catch { }; if ($script:StyleDirty) { $script:StyleDirty = $false; try { Apply-Style } catch { } } })
function Save-Later { $script:SaveT.Stop(); $script:SaveT.Start() }
function Style-Later { $script:StyleDirty = $true; Save-Later }
$script:ScaleT = New-Object Windows.Threading.DispatcherTimer; $script:ScaleT.Interval = [TimeSpan]::FromMilliseconds(110)
$script:ScaleT.Add_Tick({ $script:ScaleT.Stop(); try { Set-Scale } catch { } })
function Scale-Later { $script:ScaleT.Stop(); $script:ScaleT.Start() }
# wait without freezing the window
function Sleep-UI($ms) {
    $fr = New-Object Windows.Threading.DispatcherFrame; $tm = New-Object Windows.Threading.DispatcherTimer; $tm.Interval = [TimeSpan]::FromMilliseconds($ms)
    $tm.Add_Tick({ $tm.Stop(); $fr.Continue = $false }.GetNewClosure()); $tm.Start(); [Windows.Threading.Dispatcher]::PushFrame($fr)
}
# run slow work on a background thread; $done runs back on the UI thread with ($result, $error)
$script:BgJobs = New-Object Collections.ArrayList
$script:BgT = New-Object Windows.Threading.DispatcherTimer; $script:BgT.Interval = [TimeSpan]::FromMilliseconds(120)
$script:BgT.Add_Tick({
    foreach ($j in @($script:BgJobs)) { if ($j.H.IsCompleted) {
        $script:BgJobs.Remove($j); $res = $null; $err = $null
        try { $res = $j.PS.EndInvoke($j.H); if ($j.PS.Streams.Error.Count -gt 0 -and -not $res) { $err = [string]$j.PS.Streams.Error[0] } } catch { $err = $_.Exception.Message }
        try { $j.PS.Dispose(); $j.Rs.Dispose() } catch { }
        try { & $j.Done $res $err } catch { Status "Error: $($_.Exception.Message)" }
    } }
    if ($script:BgJobs.Count -eq 0) { $script:BgT.Stop() }
})
function Invoke-Bg($work, $arg, $done) {
    $pre = "`$IsAdmin = `$$IsAdmin`nfunction Clean-Temp {" + ${function:Clean-Temp} + "}`nfunction Get-SysInfo {" + ${function:Get-SysInfo} + "}`n"
    $rs = [runspacefactory]::CreateRunspace(); $rs.ApartmentState = 'MTA'; $rs.Open()
    $ps = [powershell]::Create(); $ps.Runspace = $rs; [void]$ps.AddScript($pre + $work.ToString()).AddArgument($arg)
    [void]$script:BgJobs.Add(@{ PS = $ps; Rs = $rs; H = $ps.BeginInvoke(); Done = $done }); $script:BgT.Start()
}
# clock
# "must start as administrator" pop-in box
$AdminOv = [Windows.Markup.XamlReader]::Parse(@'
<Grid xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Visibility="Collapsed" Background="#A6000000" Panel.ZIndex="999" Grid.RowSpan="99" Grid.ColumnSpan="99">
 <Border HorizontalAlignment="Center" VerticalAlignment="Center" Width="560" MaxWidth="900" CornerRadius="26" Padding="30,26" Background="#F2202030" BorderBrush="#40FFFFFF" BorderThickness="1" RenderTransformOrigin="0.5,0.5">
  <Border.RenderTransform><ScaleTransform x:Name="AdmSc" ScaleX="0.9" ScaleY="0.9"/></Border.RenderTransform>
  <StackPanel>
   <TextBlock Text="Error: must start as administrator" FontSize="22" FontWeight="Bold" Foreground="#FFFF6B6B" TextWrapping="Wrap"/>
   <TextBlock Margin="0,8,0,0" Foreground="#E6FFFFFF" FontSize="14" TextWrapping="Wrap" Text="That action needs administrator rights, and Looky is not running as administrator."/>
   <Border CornerRadius="16" Background="#18FFFFFF" Padding="18,14" Margin="0,18,0,0">
    <StackPanel>
     <TextBlock Text="How to start Looky as administrator" FontSize="15" FontWeight="SemiBold" Foreground="White"/>
     <TextBlock Margin="0,8,0,0" Foreground="#E6FFFFFF" FontSize="13" TextWrapping="Wrap" LineHeight="21" Text="1. Close Looky.&#10;2. Right-click Looky.exe (or its shortcut).&#10;3. Click Run as administrator.&#10;4. Click Yes on the Windows prompt."/>
     <TextBlock Margin="0,10,0,0" Foreground="#B3FFFFFF" FontSize="12" TextWrapping="Wrap" Text="Running the .ps1 script? Press Start, type PowerShell, right-click it, choose Run as administrator, then run:  powershell -ExecutionPolicy Bypass -File .\Looky.ps1"/>
    </StackPanel>
   </Border>
   <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,20,0,0">
    <Button x:Name="AdmRestart" Content="Restart as administrator" Padding="16,8"/>
    <Button x:Name="AdmClose" Content="Close" Padding="16,8" Margin="8,0,0,0"/>
   </StackPanel>
  </StackPanel>
 </Border>
</Grid>
'@)
[void]$Root.Children.Add($AdminOv)
$AdmSc = $AdminOv.FindName('AdmSc')
function Show-AdminNeeded {
    if ($AdminOv.Visibility -eq 'Visible') { return }
    $AdminOv.Opacity = 0; $AdminOv.Visibility = 'Visible'; $AdmSc.ScaleX = 0.9; $AdmSc.ScaleY = 0.9
    $AdminOv.BeginAnimation([Windows.UIElement]::OpacityProperty, (New-Object Windows.Media.Animation.DoubleAnimation -Property @{ From = 0.0; To = 1.0; Duration = [TimeSpan]::FromMilliseconds(220) }))
    foreach ($p in 'ScaleXProperty','ScaleYProperty') { $AdmSc.BeginAnimation([Windows.Media.ScaleTransform]::$p, (Mk-Anim 0.9 1.0 460 0 $script:EzQ)) }
}
function Hide-AdminNeeded {
    $a = New-Object Windows.Media.Animation.DoubleAnimation -Property @{ From = 1.0; To = 0.0; Duration = [TimeSpan]::FromMilliseconds(160) }
    $a.Add_Completed({ $AdminOv.Visibility = 'Collapsed' }); $AdminOv.BeginAnimation([Windows.UIElement]::OpacityProperty, $a)
}
$AdminOv.FindName('AdmClose').Add_Click({ Hide-AdminNeeded })
$AdminOv.FindName('AdmRestart').Add_Click({
    try {
        if ($PSCommandPath -and $PSCommandPath -like '*.ps1') { Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" }
        else { Start-Process ([Diagnostics.Process]::GetCurrentProcess().MainModule.FileName) -Verb RunAs }
        try { Save-Conf } catch { }; [Environment]::Exit(0)
    } catch { Status 'Restart cancelled.' }
})
$AdminOv.Add_MouseLeftButtonDown({ param($s2, $e2) if ($e2.OriginalSource -eq $s2) { Hide-AdminNeeded } })
$w.Add_PreviewKeyDown({ param($s2, $e2) if ($e2.Key -eq 'Escape' -and $AdminOv.Visibility -eq 'Visible') { Hide-AdminNeeded; $e2.Handled = $true } })
# smooth (inertial) mouse-wheel scrolling
$ScrollV = $w.FindName('Scroll'); $script:ScTarget = 0.0; $script:ScOn = $false
$script:ScHandler = [EventHandler]{
    $cur = $ScrollV.VerticalOffset; $d = $script:ScTarget - $cur
    if ([Math]::Abs($d) -lt 0.6) { $ScrollV.ScrollToVerticalOffset($script:ScTarget); [Windows.Media.CompositionTarget]::remove_Rendering($script:ScHandler); $script:ScOn = $false }
    else { $ScrollV.ScrollToVerticalOffset($cur + $d * 0.22) }
}
$ScrollV.Add_PreviewMouseWheel({ param($s2, $e2)
    if ($Conf.SmoothScroll -eq $false -or $Conf.Anim -eq $false) { return }
    $e2.Handled = $true
    if (-not $script:ScOn) { $script:ScTarget = $ScrollV.VerticalOffset }
    $script:ScTarget = [Math]::Max(0, [Math]::Min($ScrollV.ScrollableHeight, $script:ScTarget - $e2.Delta * 0.9))
    if (-not $script:ScOn) { $script:ScOn = $true; [Windows.Media.CompositionTarget]::add_Rendering($script:ScHandler) }
})
$ClockTb = $w.FindName('Clock')
function Update-Clock {
    if ($Conf.Clock -eq $false) { $ClockTb.Visibility = 'Collapsed'; return }
    $ClockTb.Visibility = 'Visible'; $ClockTb.Text = (Get-Date).ToString($(if ($Conf.Clock24 -eq $false) { 'ddd d MMM  h:mm:ss tt' } else { 'ddd d MMM  HH:mm:ss' }))
}
# status line: its own brush + transform so text swaps can crossfade, recolour and slide
$script:StBrush = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(242, 242, 242)); $StatusTb.Foreground = $script:StBrush
$script:StT = New-Object Windows.Media.TranslateTransform; $StatusTb.RenderTransform = $script:StT
$script:StOut = $false; $script:StNext = $null
function Show-StatusIn {
    $n = $script:StNext; $script:StNext = $null; $script:StOut = $false
    if (-not $n) { return }
    $StatusTb.Text = $n.Text
    $col = [Windows.Media.Color][Windows.Media.ColorConverter]::ConvertFromString($n.Hex)
    if ($Conf.Anim -eq $false) {
        $script:StBrush.BeginAnimation([Windows.Media.SolidColorBrush]::ColorProperty, $null); $script:StBrush.Color = $col
        $StatusTb.BeginAnimation([Windows.UIElement]::OpacityProperty, $null); $StatusTb.Opacity = 1
        $script:StT.BeginAnimation([Windows.Media.TranslateTransform]::YProperty, $null); $script:StT.Y = 0
        return
    }
    $eo = New-Object Windows.Media.Animation.CubicEase -Property @{ EasingMode = 'EaseOut' }
    $script:StBrush.BeginAnimation([Windows.Media.SolidColorBrush]::ColorProperty, (New-Object Windows.Media.Animation.ColorAnimation -Property @{ To = $col; Duration = [TimeSpan]::FromMilliseconds(280); EasingFunction = $eo }))
    $StatusTb.BeginAnimation([Windows.UIElement]::OpacityProperty, (New-Object Windows.Media.Animation.DoubleAnimation -Property @{ From = 0.0; To = 1.0; Duration = [TimeSpan]::FromMilliseconds(320); EasingFunction = $eo }))
    $script:StT.BeginAnimation([Windows.Media.TranslateTransform]::YProperty, (New-Object Windows.Media.Animation.DoubleAnimation -Property @{ From = 5.0; To = 0.0; Duration = [TimeSpan]::FromMilliseconds(360); EasingFunction = $eo }))
}
function Set-StatusView($text, $hex) {
    $text = [string]$text
    if (-not $script:StOut -and $StatusTb.Text -eq $text) { $script:StNext = $null; return }
    $script:StNext = @{ Text = $text; Hex = $hex }
    if ($Conf.Anim -eq $false -or $StatusTb.Opacity -lt 0.05) { Show-StatusIn; return }
    if ($script:StOut) { return }   # a fade-out is already running; it will pick up the newest text (keeps slider drags responsive)
    $script:StOut = $true
    $ei = New-Object Windows.Media.Animation.CubicEase -Property @{ EasingMode = 'EaseIn' }
    $fo = New-Object Windows.Media.Animation.DoubleAnimation -Property @{ To = 0.0; Duration = [TimeSpan]::FromMilliseconds(170); EasingFunction = $ei }
    $fo.Add_Completed({ Show-StatusIn })
    $script:StT.BeginAnimation([Windows.Media.TranslateTransform]::YProperty, (New-Object Windows.Media.Animation.DoubleAnimation -Property @{ To = -4.0; Duration = [TimeSpan]::FromMilliseconds(170); EasingFunction = $ei }))
    $StatusTb.BeginAnimation([Windows.UIElement]::OpacityProperty, $fo)
}
function Status($m) { $script:LastStatus = $m; Set-StatusView $m '#F2F2F2' }
function New-C($type, $props) { New-Object "Windows.Controls.$type" -Property $props }
$Desc = @{
  'Left-align taskbar icons' = 'Moves the taskbar icons and Start button to the left side, like Windows 10.'
  'Small taskbar icons' = 'Shrinks the taskbar so it takes up less room on screen.'
  'Auto-hide taskbar' = 'Hides the taskbar until you move the mouse to the bottom edge of the screen.'
  'Hide search box' = 'Removes the search box from the taskbar for a cleaner look.'
  'Hide Task View button' = 'Removes the Task View button. Win+Tab still opens it.'
  'Hide Widgets button' = 'Removes the Widgets (weather and news) button from the taskbar.'
  'End Task in taskbar right-click' = 'Adds an End task option to the right-click menu of taskbar apps, so frozen apps close fast.'
  'Remove taskbar thumbnail hover delay' = 'Makes the preview popup appear instantly when you hover over a taskbar icon.'
  'Dark mode: Windows' = 'Switches Start, the taskbar and system menus to the dark theme.'
  'Dark mode: apps' = 'Makes apps like Settings and File Explorer use the dark theme.'
  'Coloured title bars and borders' = 'Shows your accent colour on window title bars and borders.'
  'Disable window animations' = 'Turns off the open, close and minimise animations so windows feel snappier.'
  'Disable Aero Shake' = 'Stops other windows minimising when you shake one by its title bar.'
  'Snap layouts flyout' = 'Shows the layout picker when you hover over a window maximise button.'
  'Snap Assist suggestions' = 'Suggests other open windows to fill the empty space after you snap a window.'
  'Classic right-click menu' = 'Brings back the full Windows 10 right-click menu, with no Show more options step.'
  'Hide Recommended in Start' = 'Hides the Recommended section in Start for a cleaner, smaller menu.'
  'More pins in Start (denser layout)' = 'Shows more pinned apps and fewer recommendations in the Start menu.'
  'Disable Bing in Start search' = 'Keeps Start search on your PC, so it stops showing Bing web results.'
  'Show file extensions' = 'Shows endings like .txt or .exe on file names so you can tell file types apart.'
  'Show hidden files' = 'Shows files and folders that Windows normally hides.'
  'Compact Explorer view' = 'Tightens the spacing in File Explorer lists so more items fit on screen.'
  'Folder windows in separate process' = 'Runs each folder window on its own, so one crash is less likely to close the rest.'
  'Desktop icon: This PC' = 'Shows or hides the This PC icon on your desktop.'
  'Desktop icon: Recycle Bin' = 'Shows or hides the Recycle Bin icon on your desktop.'
  'Desktop icon: Network' = 'Shows or hides the Network icon on your desktop.'
  'Desktop icon: User''s Files' = 'Shows or hides your personal folder icon on the desktop.'
  'Remove "- Shortcut" suffix' = 'Stops Windows adding "- Shortcut" to the name of new shortcuts.'
  'Show seconds in taskbar clock' = 'Adds seconds to the clock in the taskbar.'
  'Never combine taskbar buttons' = 'Shows a separate taskbar button for every window instead of grouping them.'
  'Hide taskbar app badges' = 'Removes the small notification badges and counters from taskbar icons.'
  'Transparency effects' = 'Turns the frosted see-through effect on windows and menus on or off.'
  'Accent colour on Start and taskbar' = 'Tints Start and the taskbar with your accent colour (works in dark mode).'
  'Disable Sticky Keys shortcut popup' = 'Stops the Sticky Keys prompt appearing when you tap Shift five times.'
  'Hide recently added apps' = 'Hides the Recently added list in Start.'
  'Hide recent items in Start' = 'Stops Start showing your recently opened files and apps.'
  'Hide account notifications in Start' = 'Removes account alerts from the profile icon in Start.'
  'Show full path in title bar' = 'Shows the full folder location in the File Explorer title bar.'
  'Show protected system files' = 'Reveals protected operating system files. Only turn this on if you know what you are doing.'
  'Use checkboxes to select items' = 'Adds tick boxes to files in Explorer so you can select several with the mouse.'
  'Hide Recent files in Quick access' = 'Stops File Explorer showing your recently opened files.'
  'Hide Frequent folders in Quick access' = 'Stops File Explorer showing your most used folders.'
  'Turn off advertising ID' = 'Stops apps using a personal ID to show you targeted ads.'
  'Turn off tips and suggestions' = 'Stops Windows popping up tips, tricks and suggestions.'
  'Turn off app suggestions in Settings' = 'Hides suggested apps and promotions inside the Settings app.'
  'Turn off Start menu ads' = 'Removes suggested apps and promotions from the Start menu.'
  'Turn off lock screen tips and ads' = 'Stops tips and ads showing on your lock screen.'
  'Turn off tailored experiences' = 'Stops Microsoft using your diagnostic data to personalise tips and ads.'
  'Disable Xbox Game Bar capture' = 'Turns off background game recording, which can free up performance while gaming.'
  'Instant menu response (no menu delay)' = 'Makes menus open with no delay for a snappier feel.'
  'Skip startup app delay' = 'Starts your startup apps straight after sign in instead of waiting.'
  'Close hung apps faster at shutdown' = 'Shortens how long Windows waits for stuck apps before closing them at shutdown.'
  'Auto-end unresponsive apps' = 'Automatically closes frozen apps at shutdown instead of asking you.'
  'Stop apps running in background (may delay notifications)' = 'Stops apps running in the background to save resources. Some notifications may arrive late.'
  'Game Mode' = 'Lets Windows prioritise your game and pause background tasks while you play.'
  'Turn off search highlights' = 'Removes the daily doodles and highlights from the search box.'
  'Disable Windows Error Reporting' = 'Stops Windows sending crash reports to Microsoft.'
  'GPU hardware scheduling (admin, reboot)' = 'Lets your graphics card manage its own scheduling, which can lower latency. Needs admin and a restart.'
  'Favour foreground apps (admin)' = 'Gives the app you are using more processor time than background apps. Needs admin.'
  'Disable Fast Startup (admin)' = 'Makes shutdown a full shutdown, which can fix odd boot problems. Needs admin.'
  'Faster service shutdown (admin)' = 'Shortens how long Windows waits for background services at shutdown. Needs admin.'
  'Turn off taskbar animations' = 'Removes taskbar animations, which helps older PCs feel faster.'
  'Turn off translucent selection box' = 'Replaces the see-through selection rectangle with a plain outline.'
  'Turn off icon label shadows' = 'Removes the shadow behind desktop icon names, which is lighter to draw.'
  'Turn off Game Bar startup panel' = 'Stops the Game Bar welcome panel showing when a game starts.'
  'Turn off AutoPlay' = 'Stops Windows asking what to do every time you plug in a drive or disc.'
  'Disable mouse acceleration (sign out to apply)' = 'Makes the pointer move exactly as far as your hand does, which is better for gaming. Sign out to apply.'
  'Windows Update downloads without peers (admin)' = 'Stops your PC sharing update files with other PCs on the internet. Needs admin.'
  'Minimal telemetry (admin)' = 'Limits the diagnostic data Windows sends to Microsoft. Needs admin.'
  'Turn off Activity History (admin)' = 'Stops Windows keeping a timeline of what you do on this PC. Needs admin.'
  'Taskbar style (live, no Explorer restart)' = 'Changes how the taskbar looks right now: clear, blurred, dark or tinted. No restart needed.'
  'Tint colour (hex RRGGBB, Acrylic / Solid Tint)' = 'Sets the taskbar colour used by Acrylic Blur and Solid Tint. Enter a 6 digit hex code.'
  'Tint opacity (Acrylic / Solid Tint)' = 'Slide to make the tinted taskbar more see-through or more solid.'
  'Apply visuals on Windows startup (hidden background task)' = 'Re-applies your taskbar style every time you sign in, because Windows resets it on restart.'
  'Live system overview' = 'Shows your current processor use, memory use and free disk space. Press Refresh to update.'
  'Power plan' = 'Switches between Windows power plans. High performance and Ultimate trade battery life for speed.'
  'Clean temporary files' = 'Deletes temporary files that apps leave behind to free disk space. Files in use are skipped.'
  'Empty Recycle Bin' = 'Permanently deletes everything in the Recycle Bin.'
  'Flush DNS cache' = 'Clears saved website addresses, which can fix pages that will not load.'
  'Manage startup apps' = 'Opens Windows settings so you can choose which apps start when you sign in.'
  'Hibernation (admin)' = 'Turn hibernation off to free several GB of disk space, or on to bring it back. Needs admin.'
  'Optimise system drive - TRIM (admin)' = 'Tells your SSD which blocks are free so it keeps its speed. Needs admin.'
  'Custom accent colour (hex)' = 'Sets the Windows accent colour from a hex code. Sign out and back in to see it everywhere.'
  'Quick accent swatches' = 'Click a colour to set it as your Windows accent colour straight away.'
  'Share or back up your setup (.json)' = 'Save all your toggles to a file, or load a setup from a friend.'
  'Animated background glow' = 'Turns the moving glow behind Looky on or off. Off is lighter on older PCs.'
  'Theme' = 'Pick the Looky colours. Liquid Glass Lite gives a frosted, glossy look that stays light on your PC.'
  'Custom theme (hex colours)' = 'Build your own Looky colours with four hex codes, then press Save custom.'
  'Apply theme changes (restarts the app)' = 'Restarts Looky so your new theme takes effect.'
  'Drop shadows' = 'Soft shadow behind page titles. Turn it off for a flatter, lighter look.'
  'Page animations' = 'Turns the slide and fade effect between pages on or off.'
  'Interface size' = 'Makes everything in Looky bigger or smaller.'
  'Reset appearance to defaults (restarts the app)' = 'Puts theme, size, wallpaper and effects back to normal and restarts Looky.'
  'Background wallpaper' = 'Pick a backdrop for Looky itself. Click a tile to preview it instantly.'
  'Custom image' = 'Use any picture from your PC as the Looky background.'
  'Wallpaper dimming' = 'Controls how dark the overlay is, so text stays easy to read over bright pictures.'
  'Set as Windows desktop wallpaper' = 'Also sets this picture as your real Windows desktop wallpaper.'
  'Glow colour shifting' = 'Slowly changes the colours of the background glow. Turn it off to save a little processor time.'
}
$Desc['Free up RAM now'] = 'Asks every running app to give back memory it is not using right now. Safe, but apps may feel a touch slower for a moment when you switch back to them.'
$Desc['Empty RAM cache (standby list) (admin)'] = 'Clears the cached files Windows keeps in spare RAM. Windows refills it as you work, so use it when memory looks full. Needs admin.'
$Desc['Keep Windows core in RAM (admin, reboot)'] = 'Stops Windows swapping its own core code to disk. Only worth it with plenty of RAM (16 GB or more). Needs admin and a restart.'
$Desc['Low RAM mode'] = 'Turns off the glow, shadows, animations and wallpaper inside Looky and keeps its memory trimmed. Turn it off to get your old settings back.'
$Desc['Looky memory use'] = 'Shows how much memory this Looky window is using. Trim now hands back whatever it is not actively needing.'
$Desc['One-click boost'] = 'Frees RAM, empties the RAM cache (admin only), cleans temp files and flushes DNS in one go.'
$Desc['Restart Looky'] = 'Closes and reopens Looky. Fixes most small glitches.'
$Desc['Close leftover Looky copies'] = 'Ends any other Looky background processes still running, for example ones left behind by older versions. The startup task starts again at your next sign in.'
$Desc['Restart Explorer'] = 'Restarts the taskbar, Start and desktop. Fixes a frozen or blank taskbar.'
$Desc['Re-apply taskbar style'] = 'Applies your chosen taskbar style again, for when Windows has reset it.'
$Desc['Rebuild icon cache'] = 'Fixes blank, black or wrong icons by clearing the icon cache and restarting Explorer.'
$Desc['Reset network stack (admin, restart)'] = 'Resets Windows networking settings, which can fix connections that will not work. Needs admin and a restart.'
$Desc['Check system files (SFC, admin)'] = 'Opens an admin window that scans Windows for damaged system files and repairs them. Takes several minutes.'
$Desc['Repair Windows image (DISM, admin)'] = 'Opens an admin window that repairs the Windows component store. Takes several minutes and needs internet.'
$Desc['Reset Microsoft Store cache'] = 'Clears the Store cache, which fixes Store apps that will not open, download or update.'
$Desc['Repair Looky settings file'] = 'Sets your current Looky settings file aside and restarts Looky with fresh defaults. Use it if Looky misbehaves or will not start properly.'
$Desc['Turn off power throttling (admin)'] = 'Stops Windows slowing down background apps to save power. Uses more power on laptops. Needs admin.'
$Desc['Fix flicker and colour glitches (admin, restart)'] = 'Turns off a graphics overlay feature that can cause white or black patches, flicker and wrong colours in Explorer on some graphics drivers. Needs admin and a restart. Turn it off to undo.'
$Desc['Fix Explorer colours (sync dark/light mode)'] = 'Makes the Windows and app themes match again, turns transparency back on, and restarts Explorer. Fixes half-dark, half-white windows.'
$Desc['Reset accent colour to Windows default'] = 'Removes a custom accent colour set from Looky and lets Windows pick one again. Sign out and back in to see it everywhere.'
$Desc['Disable fullscreen optimisations'] = 'Makes fullscreen games use classic exclusive fullscreen, which can lower input lag and fix stutter in some games.'
$Desc['Windowed game optimisations'] = 'Lets DirectX 10/11 games in windowed or borderless mode use the faster flip presentation, closer to fullscreen speed.'
$Desc['Stop background game recording'] = 'Stops Windows capturing gameplay in the background, which frees GPU and disk time.'
$Desc['Games get more CPU time (admin)'] = 'Raises the CPU priority of the Games scheduling class. Needs admin.'
$Desc['Games first, background second (admin)'] = 'Reserves less CPU for background tasks so games get more. Needs admin.'
$Desc['Network throttling off (admin)'] = 'Removes the multimedia network throttle, which can lower online-game ping spikes. Needs admin.'
$Desc['One-click FPS boost'] = 'Switches to a high-performance power plan, turns on every FPS tweak (admin ones only if Looky is admin), closes background bulk and trims RAM.'
$Desc['Close unneeded background apps'] = 'Closes Teams, Widgets, Phone Link, Game Bar helpers, Adobe/Edge/Google updaters and similar background apps right now.'
$Desc['Keep them closed'] = 'Re-closes those apps every few seconds so they do not reopen. Works while Looky is open, and in the background if "Apply visuals on Windows startup" is on.'
$Desc['Stop them starting with Windows'] = 'Removes those apps from your startup list. Everything removed is saved, so Restore puts it back.'
$Desc['Switch off junk services (admin)'] = 'Disables telemetry, retail demo, fax, Maps and media-sharing services. Original settings are saved, so Restore puts them back. Needs admin.'
$Desc['Remove preinstalled apps'] = 'Uninstalls Bing News/Weather, Clipchamp, Solitaire, Teams, Phone Link, Get Help, Tips, 3D Viewer and similar. Reinstall any from the Microsoft Store. Store, Photos, Calculator and Xbox are kept.'
$Desc['Fade animation'] = 'Pages fade in and out when you switch tabs.'
$Desc['Slide animation'] = 'Pages slide up or down a little when you switch tabs (the page turn).'
$Desc['Zoom animation'] = 'Pages zoom in softly when you switch tabs.'
$Desc['Slide sideways'] = 'Pages slide in from the side instead of up and down.'
$Desc['Blur transition'] = 'Pages come into focus from a soft blur. Looks great, uses a bit more GPU.'
$Desc['Bouncy settle'] = 'Slides and zooms overshoot slightly and settle, like a spring.'
$Desc['Slower animations'] = 'Makes every page animation about 1.7x longer and more relaxed.'
$Desc['Discord Rich Presence'] = 'Shows Playing Looky and the page you are on in your Discord status. Needs the Discord desktop app running.'
$Desc['Discord Application ID'] = 'Create a free app named Looky at discord.com/developers, copy its Application ID and paste it here. Skip this if the ID is already built in.'
$Desc['Smooth scrolling'] = 'Mouse-wheel scrolling glides to a stop instead of jumping.'
$Desc['Internet speed test'] = 'Measures ping, jitter, packet loss, download and upload using Cloudflare. Takes about 20 seconds. Results can differ a little from other speed tests.'
$Desc['Last result'] = 'The result of your most recent speed test.'
$Desc['Connection info'] = 'Shows your active network adapters, their link speed and DNS servers.'
$Desc['Find the fastest DNS'] = 'Times Cloudflare, Google and Quad9 from your connection so you can pick the quickest.'
$Desc['Switch DNS (admin)'] = 'Sets the DNS server on your active connections. Automatic goes back to your router default. Needs admin.'
$Desc['Flush DNS cache'] = 'Clears Windows DNS cache. Fixes sites that will not load after a DNS change. Needs admin on some PCs.'
$Desc['Reset network stack (admin)'] = 'Resets Winsock and TCP/IP and flushes DNS. Use it when the internet is broken. You must restart afterwards. Needs admin.'
$Desc['Stop Windows sharing updates online (admin)'] = 'Stops Windows Update using your upload bandwidth to send updates to other PCs. Needs admin.'
$Desc['Scan my PC for best settings'] = 'Scans your RAM, CPU, graphics card and whether this is a laptop, then applies the settings that suit it. Undo with Ctrl+Z.'
$Desc['Scan and apply on every launch'] = 'Runs the scan before Looky opens and applies the best settings automatically, with no prompt. Settings you turn off yourself will be turned back on.'
$Desc['Clean up Start menu'] = 'Turns on every Start menu cleanup setting at once: no Recommended, more pins, no recent or recently added apps, no account notifications.'
$Desc['Hide recently added apps (policy, admin)'] = 'Forces the Recently added list in Start to stay hidden, even where the normal setting does not remove it. Needs admin.'
$Desc['Hide Recent section in Start'] = 'Removes the whole Recent section from the newer Windows 11 Start menu (the list that shows Recently added apps).'
$Desc['Staggered rows'] = 'Rows appear one after another instead of all at once.'
$Desc['Show clock'] = 'Shows a live clock in the bottom bar.'
$Desc['24-hour clock'] = 'Switches the clock between 24-hour and AM/PM.'
$Desc['Auto-trim Looky memory'] = 'While Looky is in the background it hands unused memory back to Windows every 45 seconds.'
$Desc['Pause effects when minimised'] = 'Stops the glow and clock while Looky is minimised so it uses almost no CPU or RAM.'
$Desc['Check for updates'] = 'Checks GitHub for a newer Looky release and opens the download page if there is one.'
$Desc['Create restore point (admin)'] = 'Makes a Windows restore point so you can roll back system changes. Needs admin and System Protection turned on.'
$Desc['Preview what Debloat will change'] = 'Shows exactly which apps, startup entries and services would be affected. Changes nothing.'
function Get-Hint($title) {
    if ($Desc.ContainsKey([string]$title)) { return $Desc[[string]$title] }
    $first = ([string]$title -split '  -  ')[0]
    if ($Presets -and $Presets.Contains($first)) { return 'Applies this whole look in one click. Press Restart Explorer afterwards to finish.' }
    return $null
}
$script:HintOn = $false
$script:HideT = New-Object Windows.Threading.DispatcherTimer; $script:HideT.Interval = [TimeSpan]::FromMilliseconds(250)
$script:HideT.Add_Tick({
    $script:HideT.Stop(); $script:HintOn = $false
    if ($null -ne $script:LastStatus) { Set-StatusView $script:LastStatus '#F2F2F2' }
})
function Show-Hint($text) {
    if (-not $text) { return }
    # the description crossfades in (and slides up a touch) in the theme accent; moving between rows swaps it without flashing back to the status text
    $script:HideT.Stop(); $script:HintOn = $true
    Set-StatusView ([string]::Concat([char]0x24D8, '  ', $text)) "#$($ThmCol[0])"
}
function Hide-Hint { $script:HideT.Stop(); $script:HideT.Start() }
function Make-Grad($pts, $sx, $sy, $ex, $ey) {
    $b = New-Object Windows.Media.LinearGradientBrush; $b.StartPoint = [Windows.Point]::new($sx, $sy); $b.EndPoint = [Windows.Point]::new($ex, $ey)
    foreach ($p in $pts) { $b.GradientStops.Add((New-Object Windows.Media.GradientStop -ArgumentList @([Windows.Media.Color]::FromArgb([byte]$p[0], 255, 255, 255), [double]$p[1]))) }
    $b.Freeze(); $b
}
if ($LG) {   # Liquid Glass Lite: gradients only (no blur effects), so it stays light on the GPU
    $LGBrush      = Make-Grad @(@(0x46, 0.0), @(0x1C, 0.45), @(0x10, 1.0)) 0 0 0.7 1
    $LGBrushHover = Make-Grad @(@(0x62, 0.0), @(0x30, 0.45), @(0x22, 1.0)) 0 0 0.7 1
    $LGRim        = Make-Grad @(@(0xC0, 0.0), @(0x28, 0.4), @(0x18, 0.7), @(0x70, 1.0)) 0 0 1 1
}
function New-Row($title, $ctrl, $tag) {
    $b = New-C Border @{ CornerRadius = [Windows.CornerRadius]20; Padding = [Windows.Thickness]18; Margin = '0,0,0,10'; Tag = @{ Title = "$title".ToLower(); Hay = "$title $tag".ToLower(); Hint = (Get-Hint $title) }; BorderThickness = [Windows.Thickness]1; BorderBrush = '#33FFFFFF'; RenderTransform = (New-Object Windows.Media.TranslateTransform) }
    $b.Background = [Windows.Media.SolidColorBrush]::new([Windows.Media.Color][Windows.Media.ColorConverter]::ConvertFromString('#2AFFFFFF'))
    if ($LG) { $b.Background = $LGBrush; $b.BorderBrush = $LGRim; $b.CornerRadius = [Windows.CornerRadius]26 }
    $b.Add_MouseEnter({ param($s, $e) if ($LG) { $s.Background = $LGBrushHover } else { Anim-Color $s.Background '#44FFFFFF' }; Show-Hint $s.Tag.Hint })
    $b.Add_MouseLeave({ param($s, $e) if ($LG) { $s.Background = $LGBrush } else { Anim-Color $s.Background '#2AFFFFFF' }; Hide-Hint })
    $g = New-C Grid @{}
    $g.ColumnDefinitions.Add((New-C ColumnDefinition @{ Width = '*' })); $g.ColumnDefinitions.Add((New-C ColumnDefinition @{ Width = 'Auto' }))
    $t = New-C TextBlock @{ Text = $title; Foreground = 'White'; FontSize = 14; FontWeight = 'SemiBold'; VerticalAlignment = 'Center'; TextWrapping = 'Wrap' }
    [Windows.Controls.Grid]::SetColumn($ctrl, 1); $ctrl.VerticalAlignment = 'Center'
    $g.Children.Add($t) | Out-Null; $g.Children.Add($ctrl) | Out-Null; $b.Child = $g; $b
}
function New-Btn($text, $tag, $click) { $b = New-C Button @{ Content = $text; Padding = '14,7'; Tag = $tag }; $b.Add_Click($click); $b }

$Pages = [ordered]@{ $TB = @(); $TH = @(); $ST = @(); $EX = @(); $PV = @(); $OP = @(); $PF = @(); $GM = @(); $NT = @(); $DB = @(); 'Presets & Profiles' = @(); 'Wallpaper' = @(); $SE = @() }
$Ctl = @{}; $script:Ready = $false; $UndoStack = New-Object Collections.Generic.Stack[string]; $script:Undoing = $false

# --- live taskbar rows
$StyleBox = New-C ComboBox @{ Width = 190 }
'Default Windows','Clear / Transparent','Acrylic Blur','Fluent Dark','Solid Tint' | ForEach-Object { $StyleBox.Items.Add($_) | Out-Null }
$StyleBox.SelectedItem = $Conf.Style
$StyleBox.Add_SelectionChanged({ if ($script:Ready -and $StyleBox.SelectedItem) { $Conf.Style = $StyleBox.SelectedItem; Save-Conf; Apply-Style; Status "Taskbar style: $($Conf.Style) applied$(if($Conf.Style -eq 'Default Windows'){' (press Restart Explorer if it does not revert)'})" } })
$TintBox = New-C TextBox @{ Width = 90; Text = $Conf.Tint; MaxLength = 6 }
$TintBox.Add_TextChanged({ if ($script:Ready -and $TintBox.Text -match '^[0-9A-Fa-f]{6}$') { $Conf.Tint = $TintBox.Text; Style-Later; Status "Tint #$($Conf.Tint)" } })
$OpBox = New-C Slider @{ Width = 200; Minimum = 0; Maximum = 255; Value = [double]$Conf.Opacity }
$OpBox.Add_ValueChanged({ if ($script:Ready) { $Conf.Opacity = [int]$OpBox.Value; Style-Later; Status "Opacity $($Conf.Opacity)/255 (Acrylic Blur / Solid Tint)" } })
$Boot = New-C CheckBox @{ Style = $w.Resources['Tg']; IsChecked = [bool](Get-ScheduledTask -TaskName 'LookyLive' -ErrorAction SilentlyContinue) }
$Boot.Add_Click({
    try {
        if ($Boot.IsChecked) {
            $exe = if ($PSCommandPath) { 'powershell.exe' } else { [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName }
            $arg = if ($PSCommandPath) { "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$PSCommandPath`" -ApplyLive" } else { '-ApplyLive' }
            Register-ScheduledTask -TaskName 'LookyLive' -Force -Action (New-ScheduledTaskAction -Execute $exe -Argument $arg) `
                -Trigger (New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME) `
                -Settings (New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries) | Out-Null
            Status 'Startup task registered: effect re-applies at every login.'
        } else { Unregister-ScheduledTask -TaskName 'LookyLive' -Confirm:$false; Status 'Startup task removed.' }
    } catch { $Boot.IsChecked = -not $Boot.IsChecked; Status "Startup task failed: $($_.Exception.Message)" }
})
function Get-Shadow { if ($Conf.Shadows -eq $false) { return $null }; New-Object Windows.Media.Effects.DropShadowEffect -Property @{ BlurRadius = 5; ShadowDepth = 2; Direction = 270; Opacity = 0.6; Color = [Windows.Media.Colors]::Black } }
function Apply-Shadows { $StatusBar.Effect = $null }
function Set-Scale { $Root.LayoutTransform = New-Object Windows.Media.ScaleTransform -ArgumentList $Conf.Scale, $Conf.Scale }
function Flush-UI { try { $w.Dispatcher.Invoke([Windows.Threading.DispatcherPriority]::Render, [Action]{}) } catch { } }
$Seg = New-C StackPanel @{ Orientation = 'Horizontal' }; $SegBtns = @()
foreach ($n in 'Default Windows','Clear / Transparent','Acrylic Blur','Fluent Dark','Solid Tint') {
    $sbn = New-Btn $n.Split(' ')[0] $n { param($s, $e) $StyleBox.SelectedItem = $s.Tag }
    $sbn.Margin = '0,0,6,0'; $Seg.Children.Add($sbn) | Out-Null; $SegBtns += $sbn
}
function Mark-Seg { foreach ($b in $SegBtns) { $on = ($b.Tag -eq $StyleBox.SelectedItem); $b.Background = $(if ($on) { "#$($ThmCol[0])" } else { '#33FFFFFF' }); $b.Foreground = $(if ($on) { '#111111' } else { 'White' }) } }
$StyleBox.Add_SelectionChanged({ Mark-Seg }); Mark-Seg
$Pages[$TB] += New-Row 'Taskbar style (live, no Explorer restart)' $Seg 'taskbar style transparency blur acrylic fluent' 
$Pages[$TB] += New-Row 'Tint colour (hex RRGGBB, Acrylic / Solid Tint)' $TintBox 'tint colour color hex'
$Pages[$TB] += New-Row 'Tint opacity (Acrylic / Solid Tint)' $OpBox 'opacity tint'
$Pages[$TB] += New-Row 'Apply visuals on Windows startup (hidden background task)' $Boot 'startup login scheduled task visuals'

# --- optimisation tools
$Kw = @{ 'Left-align taskbar icons'='center centre position align windows 10'; 'Small taskbar icons'='size compact'; 'Auto-hide taskbar'='hide autohide'; 'Hide search box'='search bar magnifier'; 'Hide Task View button'='virtual desktops'; 'Hide Widgets button'='news weather feed'; 'End Task in taskbar right-click'='kill close process developer'; 'Dark mode: Windows'='theme night black'; 'Dark mode: apps'='theme night black'; 'Disable window animations'='performance fast minimize'; 'Classic right-click menu'='context menu windows 10 show more options'; 'Hide Recommended in Start'='start menu'; 'Disable Bing in Start search'='web search cortana'; 'Show file extensions'='explorer exe txt'; 'Show hidden files'='explorer folders'; 'Turn off advertising ID'='ads privacy telemetry'; 'Disable Xbox Game Bar capture'='gaming gamedvr record fps'; 'Show seconds in taskbar clock'='time'; 'Never combine taskbar buttons'='labels group'; 'Transparency effects'='blur acrylic mica performance'; 'Game Mode'='gaming fps'; 'Disable Fast Startup (admin)'='hibernate boot shutdown' }
$GuidRe = '([0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12})'
function Get-SysInfo {
    try {
        $os = Get-CimInstance Win32_OperatingSystem; $tot = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1); $free = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
        $cpu = [int](Get-CimInstance Win32_Processor | Measure-Object LoadPercentage -Average).Average
        $d = Get-PSDrive -Name ($env:SystemDrive.TrimEnd(':'))
        "CPU $cpu%   RAM $([math]::Round($tot - $free, 1)) / $tot GB   $($env:SystemDrive) free $([math]::Round($d.Free / 1GB, 1)) GB"
    } catch { 'System info unavailable' }
}
function Set-Plan($n) {
    $ErrorActionPreference = 'Continue'
    $base = @{ 'Balanced' = '381b4222-f694-41f0-9685-ff5bb260df2e'; 'High performance' = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'; 'Ultimate' = 'e9a42b02-d5df-448d-aa00-03f14749eb61' }[$n]
    $g = $null
    if ($n -eq 'Ultimate') { $ln = @(powercfg /list) | Where-Object { $_ -match 'Ultimate' } | Select-Object -First 1; if ($ln -match $GuidRe) { $g = $Matches[1] } }
    if (-not $g) { $g = $base }
    powercfg /setactive $g 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        $o = (powercfg -duplicatescheme $base 2>&1) -join ' '
        if ($o -match $GuidRe) { powercfg /setactive $Matches[1] 2>&1 | Out-Null }
        if ($LASTEXITCODE -ne 0) { throw "this PC does not offer the $n plan" }
    }
}
function Clean-Temp {
    $paths = @($env:TEMP, "$env:LOCALAPPDATA\Temp") | Select-Object -Unique
    if ($IsAdmin) { $paths += "$env:WINDIR\Temp" }
    $freed = 0
    foreach ($p in $paths) { foreach ($i in @(Get-ChildItem $p -Force -ErrorAction SilentlyContinue)) {
        $sz = if ($i.PSIsContainer) { (Get-ChildItem $i.FullName -Recurse -Force -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum } else { $i.Length }
        try { Remove-Item $i.FullName -Recurse -Force -ErrorAction Stop; $freed += $sz } catch { }
    } }
    [math]::Round($freed / 1MB, 1)
}
$SysTb = New-C TextBlock @{ Foreground = '#F0FFFFFF'; FontSize = 13; VerticalAlignment = 'Center'; Margin = '0,0,12,0' }
$sp3 = New-C StackPanel @{ Orientation = 'Horizontal' }; $sp3.Children.Add($SysTb) | Out-Null
$sp3.Children.Add((New-Btn 'Refresh' $null { Status 'Reading system status...'; Invoke-Bg { Get-SysInfo } $null { param($r, $e) $SysTb.Text = $(if ($r) { [string]$r[0] } else { 'System info unavailable' }); Status 'System overview refreshed.' } })) | Out-Null
$Pages[$OP] += New-Row 'Live system overview' $sp3 'cpu ram memory disk space status usage'
$spP = New-C StackPanel @{ Orientation = 'Horizontal' }
foreach ($pn in 'Balanced','High performance','Ultimate') {
    $pb = New-Btn $pn $pn { param($s, $e) try { Set-Plan $s.Tag; Status "Power plan: $($s.Tag) is now active." } catch { Status "Power plan failed: $($_.Exception.Message)" } }
    $pb.Margin = '6,0,0,0'; $spP.Children.Add($pb) | Out-Null
}
$Pages[$OP] += New-Row 'Power plan' $spP 'power plan battery performance ultimate balanced optimise optimize speed'
$Pages[$OP] += New-Row 'Clean temporary files' (New-Btn 'Clean now' $null { Status 'Cleaning temporary files...'; Invoke-Bg { Clean-Temp } $null { param($r, $e) if ($e) { Status "Clean failed: $e" } else { Status "Cleaned temporary files: $($r[0]) MB freed (files in use were skipped)." } } }) 'temp junk cache free space disk cleanup optimise optimize'
$Pages[$OP] += New-Row 'Empty Recycle Bin' (New-Btn 'Empty' $null { try { Clear-RecycleBin -Force -ErrorAction Stop; Status 'Recycle Bin emptied.' } catch { Status 'Recycle Bin is already empty or could not be emptied.' } }) 'trash delete free space disk'
$Pages[$OP] += New-Row 'Flush DNS cache' (New-Btn 'Flush' $null { try { $ErrorActionPreference = 'Continue'; ipconfig /flushdns 2>&1 | Out-Null; Status 'DNS cache flushed.' } catch { Status "Flush failed: $($_.Exception.Message)" } }) 'network internet dns fix connection optimise optimize'
$Pages[$OP] += New-Row 'Manage startup apps' (New-Btn 'Open' $null { Start-Process 'ms-settings:startupapps' }) 'boot startup login programs speed optimise optimize'

$spH = New-C StackPanel @{ Orientation = 'Horizontal' }
foreach ($hn in 'Off','On') {
    $hb = New-Btn $hn $hn { param($s, $e) try { if (-not $IsAdmin) { Show-AdminNeeded; return }; $ErrorActionPreference = 'Continue'; $v = $s.Tag.ToLower(); powercfg /hibernate $v 2>&1 | Out-Null; if ($LASTEXITCODE -ne 0) { throw 'powercfg failed' }; Status "Hibernation $v (turning it off frees disk space and disables Fast Startup)." } catch { Status "Hibernation change failed: $($_.Exception.Message)" } }
    $hb.Margin = '6,0,0,0'; $spH.Children.Add($hb) | Out-Null
}
$Pages[$OP] += New-Row 'Hibernation (admin)' $spH 'hibernate hiberfil disk space free fast startup optimise optimize'
$Pages[$OP] += New-Row 'Optimise system drive - TRIM (admin)' (New-Btn 'Optimise' $null { try { if (-not $IsAdmin) { Show-AdminNeeded; return }; Status 'Optimising drive (TRIM)...'; Flush-UI; Optimize-Volume -DriveLetter $env:SystemDrive.Substring(0,1) -ReTrim -ErrorAction Stop | Out-Null; Status 'Drive optimised (TRIM).' } catch { Status "Drive optimise failed: $($_.Exception.Message)" } }) 'ssd trim defrag disk speed optimise optimize'

# --- RAM tools
function Get-FreeRamGB { try { [math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB, 2) } catch { 0 } }
$Pages[$OP] += New-Row 'Free up RAM now' (New-Btn 'Free RAM' $null {
    Status 'Freeing RAM...'; $script:B4 = Get-FreeRamGB
    Invoke-Bg { [Win]::TrimAll() } $null { param($r, $e) [GC]::Collect(); Sleep-UI 600; $a = Get-FreeRamGB; Status "RAM freed: $($script:B4) GB to $a GB free ($($r[0]) apps trimmed). It refills as apps wake up, so this is a temporary boost." }
}) 'ram memory free clean trim working set optimise optimize speed' 
$Pages[$OP] += New-Row 'Empty RAM cache (standby list) (admin)' (New-Btn 'Empty cache' $null {
    try {
        if (-not $IsAdmin) { Show-AdminNeeded; return }
        Status 'Emptying RAM cache...'; Flush-UI; $b = Get-FreeRamGB
        [void][Win]::Purge(3); $r = [Win]::Purge(4)
        if ($r -ne 0) { throw "Windows refused (code $r)" }
        Sleep-UI 500; $a = Get-FreeRamGB
        Status "RAM cache emptied: $b GB to $a GB free. Windows rebuilds the cache as you work, so apps may reopen a little slower at first."
    } catch { Status "Empty cache failed: $($_.Exception.Message)" }
}) 'ram cache standby list memory empty clear rammap optimise optimize'

Splash-Msg 'Reading your Windows settings...'
# --- registry toggles
foreach ($t in $Tweaks) {
    $cb = New-C CheckBox @{ Style = $w.Resources['Tg']; Tag = $t; IsChecked = (Get-State $t) }
    $h = {
        param($s, $e)
        if (-not $script:Ready) { return }
        $tw = $s.Tag
        try {
            Set-Tweak $tw ([bool]$s.IsChecked); if (-not $script:Undoing) { $UndoStack.Push($tw.Name) }
            Status "$($tw.Name): $(if ($s.IsChecked) { 'on' } else { 'off' })$(if ($tw.Page -notin 'Theme & Colours','Privacy & System','PC Optimization') { ' - press Restart Explorer if you do not see it yet' })"
        } catch { $script:Ready = $false; $s.IsChecked = -not $s.IsChecked; $script:Ready = $true; if ($tw.Path -like 'HKLM:*' -and -not $IsAdmin) { Show-AdminNeeded; return }; Status "Could not change '$($tw.Name)'$(if ($tw.Path -like 'HKLM:*') { ' - run the app as administrator' } else { ' - Windows blocked this change' })" }
    }
    $cb.Add_Checked($h); $cb.Add_Unchecked($h)
    $Ctl[$t.Name] = $cb
    $Pages[$t.Page] += New-Row $t.Name $cb "$($t.Page) $($Kw[$t.Name]) $(if ($t.Page -eq $OP) { 'optimise optimize performance speed boost faster' })"
}

# --- accent colour
$AccBox = New-C TextBox @{ Width = 90; Text = '0078D4'; MaxLength = 6 }
$AccBtn = New-Btn 'Set accent' $null {
    if ($AccBox.Text -notmatch '^[0-9A-Fa-f]{6}$') { Status 'Enter a 6-digit hex colour, e.g. 0078D4'; return }
    try {
        $v = ABGR 255 $AccBox.Text; $ac = "$P\Explorer\Accent"
        if (-not (Test-Path $ac)) { New-Item $ac -Force | Out-Null }
        Set-ItemProperty 'HKCU:\Control Panel\Desktop' 'AutoColorization' 0 -Type DWord -ErrorAction SilentlyContinue
        Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\DWM' 'AccentColor' $v -Type DWord
        Set-ItemProperty $ac 'AccentColorMenu' $v -Type DWord; Set-ItemProperty $ac 'StartColorMenu' $v -Type DWord
        Status "Accent #$($AccBox.Text) set. Sign out/in to see it everywhere."
    } catch { Status "Accent failed: $($_.Exception.Message)" }
}
$sp = New-C StackPanel @{ Orientation = 'Horizontal' }; $sp.Children.Add($AccBox) | Out-Null; $sp.Children.Add($AccBtn) | Out-Null
$Pages[$TH] += New-Row 'Custom accent colour (hex)' $sp 'accent colour color hex custom'
$sw = New-C StackPanel @{ Orientation = 'Horizontal' }
foreach ($hx in '4CC2FF','8E6CFF','FF5C8A','FF8A4C','FFD24C','5CE08A','2DD4BF','FFFFFF','1F1F1F','3A3A44') {
    $sb2 = New-Btn '' $hx { param($s, $e) $AccBox.Text = $s.Tag; $AccBtn.RaiseEvent((New-Object Windows.RoutedEventArgs -ArgumentList ([Windows.Controls.Primitives.ButtonBase]::ClickEvent))) }
    $sb2.Width = 28; $sb2.Height = 28; $sb2.Padding = '0'; $sb2.Margin = '0,0,6,0'; $sb2.Background = "#$hx"; $sw.Children.Add($sb2) | Out-Null
}
$Pages[$TH] += New-Row 'Quick accent swatches' $sw 'accent swatches colour color quick' 

Splash-Msg 'Painting wallpapers...'
# --- wallpaper
function Apply-Wall {
    $img = $w.FindName('WallImg'); $bgr = $w.FindName('BgRect'); $src = $null
    try {
        if ($Conf.Wallpaper -eq 'Custom' -and $Conf.WallPath -and (Test-Path $Conf.WallPath)) {
            $bi = New-Object Windows.Media.Imaging.BitmapImage; $bi.BeginInit(); $bi.UriSource = [Uri]$Conf.WallPath; $bi.DecodePixelWidth = 1280; $bi.CacheOption = 'OnLoad'; $bi.EndInit(); $bi.Freeze(); $src = $bi
        } elseif ($WallDefs.Contains([string]$Conf.Wallpaper)) { $src = New-WallBitmap $Conf.Wallpaper 1280 720 }
    } catch { $src = $null }
    if ($src -and $script:SplashSync) { $script:SplashSync.Wall = $src }
    if ($src) { $img.Source = $src; $img.Visibility = 'Visible'; $bgr.Opacity = [Math]::Max(0.1, [Math]::Min(0.95, [double]$Conf.WallDim)) }
    else { $img.Source = $null; $img.Visibility = 'Collapsed'; $bgr.Opacity = $(if ($LG) { 0.62 } else { 1.0 }) }
}
function Apply-Glass {
    if (-not $LG) { return }
    $side = $w.FindName('SideP'); $side.CornerRadius = [Windows.CornerRadius]28; $side.Background = $LGBrush; $side.BorderBrush = $LGRim
    $StatusBar.Background = $LGBrush; $StatusBar.BorderBrush = $LGRim; $StatusBar.BorderThickness = [Windows.Thickness]1; $StatusBar.CornerRadius = [Windows.CornerRadius]22
}
function Set-Desktop {
    $path = $null
    if ($Conf.Wallpaper -eq 'Custom' -and $Conf.WallPath -and (Test-Path $Conf.WallPath)) { $path = $Conf.WallPath }
    elseif ($WallDefs.Contains([string]$Conf.Wallpaper)) {
        $enc = New-Object Windows.Media.Imaging.PngBitmapEncoder; $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create((New-WallBitmap $Conf.Wallpaper 1920 1080)))
        $path = "$Dir\wallpaper.png"; $fs = [IO.File]::Create($path); try { $enc.Save($fs) } finally { $fs.Close() }
    }
    if (-not $path) { throw 'pick a wallpaper first' }
    Set-ItemProperty 'HKCU:\Control Panel\Desktop' 'WallpaperStyle' '10' -Type String; Set-ItemProperty 'HKCU:\Control Panel\Desktop' 'TileWallpaper' '0' -Type String
    [void][Win]::SystemParametersInfo(20, 0, $path, 3)
}
$WallTiles = @()
function Mark-Wall { foreach ($t in $WallTiles) { $t.BorderBrush = $(if ($t.Tag -eq $Conf.Wallpaper) { "#$($ThmCol[0])" } else { '#33FFFFFF' }) } }
$tileClick = { param($s, $e) $Conf.Wallpaper = $s.Tag; Save-Conf; Apply-Wall; Mark-Wall; Status "Wallpaper: $($s.Tag)" }
$WallWrap = New-C WrapPanel @{ MaxWidth = 560 }
foreach ($wn in (@('None') + @($WallDefs.Keys))) {
    $face = New-C Border @{ Width = 160; Height = 90; CornerRadius = [Windows.CornerRadius]12 }
    if ($wn -eq 'None') { $face.Background = '#22FFFFFF'; $face.Child = (New-C TextBlock @{ Text = 'No wallpaper'; FontSize = 12; Foreground = '#E6FFFFFF'; HorizontalAlignment = 'Center'; VerticalAlignment = 'Center' }) }
    else { $ib = New-Object Windows.Media.ImageBrush (New-WallBitmap $wn 320 180); $ib.Stretch = 'UniformToFill'; $face.Background = $ib }
    $sp = New-C StackPanel @{}; $sp.Children.Add($face) | Out-Null
    $sp.Children.Add((New-C TextBlock @{ Text = $wn; FontSize = 12; FontWeight = 'SemiBold'; Foreground = 'White'; Margin = '4,6,0,0' })) | Out-Null
    $tile = New-C Border @{ Tag = $wn; Padding = [Windows.Thickness]6; Margin = '0,0,8,8'; CornerRadius = [Windows.CornerRadius]16; BorderThickness = [Windows.Thickness]2; BorderBrush = '#33FFFFFF'; Background = '#00FFFFFF'; Cursor = 'Hand'; Child = $sp }
    $tile.Add_MouseLeftButtonUp($tileClick); $WallWrap.Children.Add($tile) | Out-Null; $WallTiles += $tile
}
Mark-Wall
$Pages['Wallpaper'] += New-Row 'Background wallpaper' $WallWrap 'wallpaper background image picture backdrop liquid glass'
$spW = New-C StackPanel @{ Orientation = 'Horizontal' }
$spW.Children.Add((New-Btn 'Choose image...' $null {
    $d = New-Object Microsoft.Win32.OpenFileDialog -Property @{ Filter = 'Images|*.png;*.jpg;*.jpeg;*.bmp' }
    if ($d.ShowDialog()) { $Conf.WallPath = $d.FileName; $Conf.Wallpaper = 'Custom'; Save-Conf; Apply-Wall; Mark-Wall; Status "Wallpaper set: $($d.FileName)" }
})) | Out-Null
$wRm = New-Btn 'Remove' $null { $Conf.Wallpaper = 'None'; Save-Conf; Apply-Wall; Mark-Wall; Status 'Wallpaper removed.' }; $wRm.Margin = '6,0,0,0'; $spW.Children.Add($wRm) | Out-Null
$Pages['Wallpaper'] += New-Row 'Custom image' $spW 'custom image photo picture wallpaper own file'
$WDim = New-C Slider @{ Width = 200; Minimum = 0.1; Maximum = 0.95; Value = [double]$Conf.WallDim }
$WDim.Add_ValueChanged({ if ($script:Ready) { $Conf.WallDim = [Math]::Round($WDim.Value, 2); Save-Later; if ($w.FindName('WallImg').Source) { $w.FindName('BgRect').Opacity = [Math]::Max(0.1, [Math]::Min(0.95, [double]$Conf.WallDim)) }; Status "Wallpaper dimming $([int]($Conf.WallDim * 100))%" } })
$Pages['Wallpaper'] += New-Row 'Wallpaper dimming' $WDim 'dim dark overlay brightness contrast wallpaper'
Apply-Wall
$Pages['Wallpaper'] += New-Row 'Set as Windows desktop wallpaper' (New-Btn 'Apply to desktop' $null { try { Set-Desktop; Status 'Desktop wallpaper changed.' } catch { Status "Could not set wallpaper: $($_.Exception.Message)" } }) 'desktop windows wallpaper set background'

function Get-OrbStops($oi) { try { $o = $w.FindName('Orbs'); if ($o -and $o.Children.Count -gt $oi) { return $o.Children[$oi].Fill.GradientStops } } catch { }; return $null }
function Stop-GlowShift {
    $base = @($ThmCol[0], $ThmCol[1])
    for ($oi = 0; $oi -lt 2; $oi++) { $st = Get-OrbStops $oi; if (-not $st) { continue }
        for ($si = 0; $si -lt 2; $si++) { $st[$si].BeginAnimation([Windows.Media.GradientStop]::ColorProperty, $null); $st[$si].Color = (HexC $base[$oi] $(if ($si -eq 0) { 0xE6 } else { 0 })) } }
}
function Start-GlowShift {
    if ($Conf.GlowShift -eq $false -or $Conf.Glow -eq $false) { return }
    try {
        $pal = $GlowPal
        for ($oi = 0; $oi -lt 2; $oi++) {
            $st = Get-OrbStops $oi; if (-not $st) { continue }
            for ($si = 0; $si -lt 2; $si++) {
                $alpha = $(if ($si -eq 0) { 0xE6 } else { 0 })
                $an = New-Object Windows.Media.Animation.ColorAnimationUsingKeyFrames; $an.Duration = [TimeSpan]::FromSeconds(18 + 5 * $oi); $an.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever
                for ($k = 0; $k -lt 4; $k++) {
                    $kf = New-Object Windows.Media.Animation.SplineColorKeyFrame; $kf.Value = (HexC $pal[$oi][$k] $alpha); $kf.KeyTime = [Windows.Media.Animation.KeyTime]::FromPercent($k / 3.0)
                    $kf.KeySpline = New-Object Windows.Media.Animation.KeySpline -ArgumentList @(0.4, 0.0, 0.6, 1.0); [void]$an.KeyFrames.Add($kf)
                }
                $st[$si].BeginAnimation([Windows.Media.GradientStop]::ColorProperty, $an)
            }
        }
    } catch { }
}
# --- presets & profiles
$icons = 'Desktop icon: This PC','Desktop icon: Recycle Bin','Desktop icon: Network',"Desktop icon: User's Files"
$Presets = [ordered]@{
 'Glass Minimalist' = @{ D = 'Clear taskbar, centred icons, hidden search/widgets, dark mode, no desktop icons'; V = @{ Style = 'Clear / Transparent'; 'Accent colour on Start and taskbar' = $false; 'Left-align taskbar icons' = $false; 'Hide search box' = $true; 'Hide Widgets button' = $true; 'Dark mode: Windows' = $true; 'Dark mode: apps' = $true } }
 'Windows 10 Classic' = @{ D = 'Left-aligned solid taskbar, full right-click menu, file extensions, This PC on desktop'; V = @{ Style = 'Default Windows'; 'Left-align taskbar icons' = $true; 'Classic right-click menu' = $true; 'Show file extensions' = $true; 'Desktop icon: This PC' = $true } }
 'Snappy Performance' = @{ D = 'No window animations, zero hover delay, compact Explorer, no Aero Shake'; V = @{ 'Disable window animations' = $true; 'Remove taskbar thumbnail hover delay' = $true; 'Compact Explorer view' = $true; 'Disable Aero Shake' = $true } }
}
$icons | ForEach-Object { $Presets['Glass Minimalist'].V[$_] = $false }
$Presets['Frosted Glass'] = @{ D = 'Acrylic taskbar, transparency, dark mode, coloured title bars'; V = @{ Style = 'Acrylic Blur'; 'Dark mode: Windows' = $true; 'Dark mode: apps' = $true; 'Transparency effects' = $true; 'Coloured title bars and borders' = $true; 'Left-align taskbar icons' = $false } }
$Presets['Minimal & Clean'] = @{ D = 'Hide search, Task View, Widgets, badges and Start clutter'; V = @{ 'Hide search box' = $true; 'Hide Task View button' = $true; 'Hide Widgets button' = $true; 'Hide taskbar app badges' = $true; 'Hide Recommended in Start' = $true; 'Hide recently added apps' = $true; 'Hide recent items in Start' = $true } }
$Presets['Privacy Shield'] = @{ D = 'Ads, tips, tailored experiences and Bing search all off'; V = @{ 'Turn off advertising ID' = $true; 'Turn off tips and suggestions' = $true; 'Turn off app suggestions in Settings' = $true; 'Turn off Start menu ads' = $true; 'Turn off lock screen tips and ads' = $true; 'Turn off tailored experiences' = $true; 'Disable Bing in Start search' = $true } }
$Presets['Power User'] = @{ D = 'Extensions, hidden files, full paths, End Task, classic menu, seconds clock'; V = @{ 'Show file extensions' = $true; 'Show hidden files' = $true; 'Show full path in title bar' = $true; 'End Task in taskbar right-click' = $true; 'Classic right-click menu' = $true; 'Remove taskbar thumbnail hover delay' = $true; 'Folder windows in separate process' = $true; 'Use checkboxes to select items' = $true; 'Show seconds in taskbar clock' = $true; 'Never combine taskbar buttons' = $true; 'Disable Sticky Keys shortcut popup' = $true } }
$Presets['Gaming Mode'] = @{ D = 'No animations or transparency, Game Bar capture off, zero hover delay'; V = @{ 'Disable window animations' = $true; 'Transparency effects' = $false; 'Disable Xbox Game Bar capture' = $true; 'Remove taskbar thumbnail hover delay' = $true; 'Disable Aero Shake' = $true; 'Disable Sticky Keys shortcut popup' = $true } }
$Presets['Max Performance'] = @{ D = 'Instant menus, faster shutdown, no animations/transparency, Game Mode, no background apps'; V = @{ 'Instant menu response (no menu delay)' = $true; 'Skip startup app delay' = $true; 'Close hung apps faster at shutdown' = $true; 'Auto-end unresponsive apps' = $true; 'Stop apps running in background (may delay notifications)' = $true; 'Game Mode' = $true; 'Disable window animations' = $true; 'Transparency effects' = $false; 'Turn off search highlights' = $true; 'Remove taskbar thumbnail hover delay' = $true; 'Turn off taskbar animations' = $true; 'Turn off translucent selection box' = $true; 'Turn off icon label shadows' = $true } }
$Presets['FPS Boost'] = @{ D = 'Game Mode, fullscreen + windowed game tweaks, no background recording, no mouse acceleration, no animations'; V = @{ 'Game Mode' = $true; 'Disable fullscreen optimisations' = $true; 'Windowed game optimisations' = $true; 'Stop background game recording' = $true; 'Disable Xbox Game Bar capture' = $true; 'Disable mouse acceleration (sign out to apply)' = $true; 'Disable window animations' = $true; 'Turn off taskbar animations' = $true } }
function Apply-Preset($name) {
    foreach ($k in @($Presets[$name].V.Keys)) { if ($k -eq 'Style') { $StyleBox.SelectedItem = $Presets[$name].V.Style } elseif ($Ctl.ContainsKey($k)) { $Ctl[$k].IsChecked = $Presets[$name].V[$k] } }
    Status "Preset '$name' applied - press Restart Explorer to finish."
}
foreach ($n in $Presets.Keys) { $Pages['Presets & Profiles'] += New-Row "$n  -  $($Presets[$n].D)" (New-Btn 'Apply' $n { param($s, $e) Apply-Preset $s.Tag }) "$n preset" }

$ExpBtn = New-Btn 'Export...' $null {
    $d = New-Object Microsoft.Win32.SaveFileDialog -Property @{ Filter = 'JSON|*.json'; FileName = 'my-setup.json' }
    if ($d.ShowDialog()) {
        $o = @{ Style = $Conf.Style; Tint = $Conf.Tint; Opacity = $Conf.Opacity; Toggles = @{} }
        foreach ($k in $Ctl.Keys) { $o.Toggles[$k] = [bool]$Ctl[$k].IsChecked }
        $o | ConvertTo-Json | Set-Content $d.FileName; Status "Exported to $($d.FileName)"
    }
}
$ImpBtn = New-Btn 'Import...' $null {
    $d = New-Object Microsoft.Win32.OpenFileDialog -Property @{ Filter = 'JSON|*.json' }
    if ($d.ShowDialog()) {
        try { $o = Get-Content $d.FileName -Raw | ConvertFrom-Json } catch { Status 'That is not a valid setup file.'; return }
        if ($o.Tint) { $TintBox.Text = $o.Tint }; if ($null -ne $o.Opacity) { $OpBox.Value = [double]$o.Opacity }; if ($o.Style) { $StyleBox.SelectedItem = $o.Style }
        foreach ($p in $o.Toggles.psobject.Properties) { if ($Ctl.ContainsKey($p.Name)) { $Ctl[$p.Name].IsChecked = [bool]$p.Value } }
        Status "Imported $($d.FileName)"
    }
}
$sp2 = New-C StackPanel @{ Orientation = 'Horizontal' }; $sp2.Children.Add($ExpBtn) | Out-Null; $sp2.Children.Add($ImpBtn) | Out-Null
$sp2.Children.Add((New-Btn 'Open data folder' $null { Start-Process $Dir })) | Out-Null
$sp2.Children[2].Margin = '6,0,0,0'
$Pages['Presets & Profiles'] += New-Row 'Share or back up your setup (.json)' $sp2 'export import profile json backup share data folder'
$OrbsCb = New-C CheckBox @{ Style = $w.Resources['Tg']; IsChecked = ($Conf.Glow -ne $false) }
$OrbsCb.Add_Click({ $Conf.Glow = [bool]$OrbsCb.IsChecked; Save-Conf; $w.FindName('Orbs').Visibility = $(if ($Conf.Glow) { 'Visible' } else { 'Collapsed' }); if ($Conf.Glow) { Start-GlowShift } else { Stop-GlowShift }; Status "Background glow: $(if ($Conf.Glow) { 'on' } else { 'off (lighter on older PCs)' })" })
if ($Conf.Glow -eq $false) { $w.FindName('Orbs').Visibility = 'Collapsed' }
$Pages['Presets & Profiles'] += New-Row 'Animated background glow' $OrbsCb 'glow orbs background animation performance' 
$GsCb = New-C CheckBox @{ Style = $w.Resources['Tg']; IsChecked = ($Conf.GlowShift -ne $false) }
$GsCb.Add_Click({ $Conf.GlowShift = [bool]$GsCb.IsChecked; Save-Conf; if ($Conf.GlowShift) { Start-GlowShift } else { Stop-GlowShift }; Status "Glow colour shifting: $(if ($Conf.GlowShift) { 'on' } else { 'off' })" })
$Pages['Presets & Profiles'] += New-Row 'Glow colour shifting' $GsCb 'glow colour color change animated hue shift background'

# --- settings & themes
function Relaunch-App {
    Save-Conf
    try {
        if ($PSCommandPath) { Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" }
        else { Start-Process ([Diagnostics.Process]::GetCurrentProcess().MainModule.FileName) }
        $w.Close()
    } catch { Status 'Could not restart automatically - please reopen the app.' }
}
$ThemeWrap = New-C WrapPanel @{ MaxWidth = 440 }; $ThemeBtns = @()
function Mark-Theme { foreach ($b in $ThemeBtns) { $on = ($b.Tag -eq $Conf.Theme); $b.Background = $(if ($on) { "#$($ThmCol[0])" } else { '#33FFFFFF' }); $b.Foreground = $(if ($on) { '#111111' } else { 'White' }) } }
foreach ($tn in (@($Themes.Keys) + 'Custom')) {
    $thBtn = New-Btn $tn $tn { param($s, $e) if ($s.Tag -eq 'Liquid Glass Lite' -and $Conf.Wallpaper -eq 'None') { $Conf.Wallpaper = 'Aurora' }; $Conf.Theme = $s.Tag; Save-Conf; Mark-Theme; Status "Theme '$($s.Tag)' selected - press 'Restart & apply' to use it." }
    $thBtn.Margin = '6,0,0,6'; $thBtn.Padding = '12,6'; $ThemeWrap.Children.Add($thBtn) | Out-Null; $ThemeBtns += $thBtn
}
Mark-Theme
function New-Field($label, $val) {
    $sp = New-C StackPanel @{ Margin = '6,0,0,6' }
    $sp.Children.Add((New-C TextBlock @{ Text = $label; FontSize = 11; Foreground = '#D0FFFFFF'; Margin = '2,0,0,2' })) | Out-Null
    $tb = New-C TextBox @{ Width = 92; Text = $val; MaxLength = 6; Padding = '8,6' }; $sp.Children.Add($tb) | Out-Null
    [pscustomobject]@{ Panel = $sp; Box = $tb }
}
$fA = New-Field 'Accent' $Conf.CAccent; $fB = New-Field 'Accent 2' $Conf.CAcc2; $fC = New-Field 'Background 1' $Conf.CBg1; $fD = New-Field 'Background 2' $Conf.CBg2
$cw = New-C WrapPanel @{ MaxWidth = 440 }; foreach ($f in $fA, $fB, $fC, $fD) { $cw.Children.Add($f.Panel) | Out-Null }
$cs = New-Btn 'Save custom' $null {
    $vals = @($fA.Box.Text, $fB.Box.Text, $fC.Box.Text, $fD.Box.Text)
    if (@($vals | Where-Object { $_ -notmatch '^[0-9A-Fa-f]{6}$' }).Count -gt 0) { Status 'All four colours need 6-digit hex values, e.g. 4CC2FF.'; return }
    $Conf.CAccent = $vals[0]; $Conf.CAcc2 = $vals[1]; $Conf.CBg1 = $vals[2]; $Conf.CBg2 = $vals[3]; $Conf.Theme = 'Custom'; Save-Conf; Mark-Theme
    Status "Custom theme saved - press 'Restart & apply' to use it."
}
$cs.Margin = '6,18,0,6'; $cs.VerticalAlignment = 'Top'; $cw.Children.Add($cs) | Out-Null
$Pages[$SE] += New-Row 'Theme' $ThemeWrap 'theme colour color accent appearance style midnight ocean rose emerald sunset graphite'
$Pages[$SE] += New-Row 'Custom theme (hex colours)' $cw 'custom theme colour color accent background hex own'
$Pages[$SE] += New-Row 'Apply theme changes (restarts the app)' (New-Btn 'Restart & apply' $null { Relaunch-App }) 'restart relaunch apply theme'
$ShCb = New-C CheckBox @{ Style = $w.Resources['Tg']; IsChecked = ($Conf.Shadows -ne $false) }
$ShCb.Add_Click({ $Conf.Shadows = [bool]$ShCb.IsChecked; Save-Conf; Apply-Shadows; Status "Shadows: $(if ($Conf.Shadows) { 'on' } else { 'off (faster on older PCs)' })" })
$Pages[$SE] += New-Row 'Drop shadows' $ShCb 'shadows depth effects look performance'
$AnCb = New-C CheckBox @{ Style = $w.Resources['Tg']; IsChecked = ($Conf.Anim -ne $false) }
$AnCb.Add_Click({ $Conf.Anim = [bool]$AnCb.IsChecked; Save-Conf; if ($Conf.Anim -and -not $Search.Text) { Show-Page $Nav.SelectedIndex }; Status "Page animations: $(if ($Conf.Anim) { 'on' } else { 'off (faster on older PCs)' })" })
$Pages[$SE] += New-Row 'Page animations' $AnCb 'animation motion slide fade performance'
function Add-Opt($page, $title, $key, $def, $kw, $after) {
    $cbx = New-C CheckBox @{ Style = $w.Resources['Tg']; Tag = @($title, $key, $after); IsChecked = $(if ($def) { $Conf[$key] -ne $false } else { $Conf[$key] -eq $true }) }
    $cbx.Add_Click({ param($s2, $e2) $Conf[$s2.Tag[1]] = [bool]$s2.IsChecked; Save-Later; Status "$($s2.Tag[0]): $(if ($s2.IsChecked) { 'on' } else { 'off' })"; if ($s2.Tag[2]) { & $s2.Tag[2] $s2 } })
    $Pages[$page] += New-Row $title $cbx $kw
}
$demo = { param($c) if ($c.IsChecked -and $Conf.Anim -eq $false) { $Conf.Anim = $true; $AnCb.IsChecked = $true; Save-Later }; if (-not $Search.Text) { Show-Page $Nav.SelectedIndex } }
Add-Opt $SE 'Fade animation' 'PgFade' $true 'fade animation page transition opacity' $demo
Add-Opt $SE 'Slide animation' 'PgSlide' $true 'slide page turn animation transition motion' $demo
Add-Opt $SE 'Zoom animation' 'PgZoom' $false 'zoom scale animation page transition' $demo
Add-Opt $SE 'Slide sideways' 'PgSide' $false 'slide sideways horizontal left right page animation transition' $demo
Add-Opt $SE 'Blur transition' 'PgBlur' $false 'blur focus page animation transition' $demo
Add-Opt $SE 'Bouncy settle' 'PgBounce' $false 'bounce overshoot spring elastic animation' $demo
Add-Opt $SE 'Staggered rows' 'PgStagger' $true 'stagger cascade rows animation delay' $demo
Add-Opt $SE 'Slower animations' 'PgSlow' $false 'slow smooth relaxed animation speed duration' $demo
Add-Opt $SE 'Smooth scrolling' 'SmoothScroll' $true 'smooth scrolling inertia wheel mouse glide' $null
# --- Scan this PC and pick the best settings
function Run-Scan($ask) {
    try {
        Status 'Scanning your PC...'; if ($w.IsVisible) { Flush-UI }
        $ram = [int][Math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
        $thr = [int](Get-CimInstance Win32_Processor | Measure-Object NumberOfLogicalProcessors -Sum).Sum
        $gpu = @(Get-CimInstance Win32_VideoController | ForEach-Object { $_.Name })
        $dedicated = [bool]($gpu | Where-Object { $_ -match 'NVIDIA|GeForce|Radeon RX|Radeon Pro|Arc' })
        $laptop = [bool](Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue)
        $plan = New-Object Collections.ArrayList; [void]$plan.Add('Game Mode')
        if ($dedicated) {
            foreach ($n in 'Stop background game recording', 'Disable fullscreen optimisations', 'Windowed game optimisations', 'Disable mouse acceleration (sign out to apply)') { [void]$plan.Add($n) }
            if ($IsAdmin) { foreach ($n in 'Games get more CPU time (admin)', 'Games first, background second (admin)', 'Network throttling off (admin)') { [void]$plan.Add($n) } }
        }
        if ($ram -le 8 -or $thr -le 4) { foreach ($n in 'Disable window animations', 'Turn off taskbar animations') { [void]$plan.Add($n) } }
        $todo = @($plan | Where-Object { $Ctl.ContainsKey($_) -and -not $Ctl[$_].IsChecked })
        $setPlan = (-not $laptop)
        $hw = "RAM $ram GB, $thr CPU threads, $(if ($gpu) { $gpu -join ' / ' } else { 'unknown graphics' }), $(if ($laptop) { 'laptop' } else { 'desktop' })"
        if (-not $todo -and -not $setPlan) { Status "Scan done ($hw). Your settings already suit this PC."; return }
        $txt = "Looky scanned your PC:`n$hw`n`nBest settings for this PC:`n" + (($todo | ForEach-Object { " - $_" }) -join "`n") + $(if ($setPlan) { "`n - High performance power plan (desktop)" }) + "`n`nApply these automatically? You can undo with Ctrl+Z or Restore Windows Defaults."
        if ($ask -and ([Windows.MessageBox]::Show($txt, 'Looky - best settings for your PC', 'YesNo', 'Question') -ne 'Yes')) { Status 'Scan done. Nothing was changed.'; return }
        $old = $script:Ready; $cnt = 0
        foreach ($n in $todo) {
            $tw = $Tweaks | Where-Object { $_.Name -eq $n } | Select-Object -First 1; if (-not $tw) { continue }
            try { Set-Tweak $tw $true; $UndoStack.Push($n); $script:Ready = $false; $Ctl[$n].IsChecked = $true; $cnt++ } catch { }
            $script:Ready = $old
        }
        if ($setPlan) { try { Set-Plan 'High performance' } catch { } }
        Status "Applied $cnt setting(s) picked for this PC ($hw). Ctrl+Z undoes them."
    } catch { $script:Ready = $true; Status "Scan problem: $($_.Exception.Message)" }
}
$Pages[$SE] += New-Row 'Scan my PC for best settings' (New-Btn 'Scan' $null { Run-Scan $true }) 'scan best settings auto optimise pc recommended hardware'
Add-Opt $SE 'Scan and apply on every launch' 'ScanAuto' $false 'scan automatic launch startup best settings apply' $null
# --- Discord Rich Presence: a background worker connects, reconnects and refreshes by itself, so it never stalls the window
$DcState = [hashtable]::Synchronized(@{ Enabled = $false; Id = ''; Art = $false; Page = 'Looky'; Ver = $LookyVer; Start = [int64][DateTimeOffset]::UtcNow.ToUnixTimeSeconds(); State = 'off'; Err = ''; Stop = $false; Pid = $PID })
$DcWorker = {
    param($st)
    function Send($pipe, [int]$op, [string]$json) {
        $b = [Text.Encoding]::UTF8.GetBytes($json); $h = New-Object byte[] 8
        [BitConverter]::GetBytes($op).CopyTo($h, 0); [BitConverter]::GetBytes([int]$b.Length).CopyTo($h, 4)
        $pipe.Write($h, 0, 8); $pipe.Write($b, 0, $b.Length); $pipe.Flush()
    }
    function Recv($pipe) {
        $h = New-Object byte[] 8; $t = $pipe.ReadAsync($h, 0, 8)
        if (-not $t.Wait(4000)) { throw 'Discord did not reply' }
        if ($t.Result -lt 8) { throw 'Discord closed the connection' }
        $len = [BitConverter]::ToInt32($h, 4)
        if ($len -gt 0 -and $len -lt 65536) { $b = New-Object byte[] $len; $t = $pipe.ReadAsync($b, 0, $len); if (-not $t.Wait(4000)) { throw 'Discord did not reply' } }
    }
    $pipe = $null; $lastKey = ''; $lastSend = [DateTime]::MinValue
    while (-not $st.Stop) {
        try {
            if ($st.Enabled -and $st.Id) {
                if (-not $pipe -or -not $pipe.IsConnected) {
                    if ($pipe) { try { $pipe.Dispose() } catch { }; $pipe = $null }
                    $st.State = 'connecting'
                    $names = @([IO.Directory]::GetFiles('\\.\pipe\') | ForEach-Object { $_.Substring($_.LastIndexOf('\') + 1) } | Where-Object { $_ -like 'discord-ipc-*' })
                    if (-not $names) { $st.State = 'nodiscord'; Start-Sleep -Seconds 5; continue }
                    foreach ($n in $names) { try { $p = New-Object IO.Pipes.NamedPipeClientStream('.', $n, [IO.Pipes.PipeDirection]::InOut, [IO.Pipes.PipeOptions]::Asynchronous); $p.Connect(1500); $pipe = $p; break } catch { try { $p.Dispose() } catch { } } }
                    if (-not $pipe) { $st.State = 'nopipe'; Start-Sleep -Seconds 5; continue }
                    Send $pipe 0 ('{"v":1,"client_id":"' + $st.Id + '"}'); Recv $pipe; $lastKey = ''; $lastSend = [DateTime]::MinValue
                }
                $key = [string]$st.Page; $age = ([DateTime]::UtcNow - $lastSend).TotalSeconds
                if (($key -ne $lastKey -and $age -gt 4) -or $age -gt 30) {
                    $act = @{ details = 'Customising Windows 11'; state = $key; timestamps = @{ start = $st.Start } }
                    if ($st.Art) { $act.assets = @{ large_image = 'looky'; large_text = 'Looky v' + $st.Ver } }
                    Send $pipe 1 (@{ cmd = 'SET_ACTIVITY'; nonce = [guid]::NewGuid().ToString(); args = @{ pid = $st.Pid; activity = $act } } | ConvertTo-Json -Depth 6 -Compress); Recv $pipe
                    $lastKey = $key; $lastSend = [DateTime]::UtcNow; $st.State = 'live'
                }
            } elseif ($pipe) {
                try { Send $pipe 1 (@{ cmd = 'SET_ACTIVITY'; nonce = [guid]::NewGuid().ToString(); args = @{ pid = $st.Pid } } | ConvertTo-Json -Depth 4 -Compress); Recv $pipe } catch { }
                try { $pipe.Dispose() } catch { }; $pipe = $null; $st.State = 'off'
            } else { $st.State = 'off' }
        } catch {
            $st.State = 'error'; $st.Err = $_.Exception.Message
            if ($pipe) { try { $pipe.Dispose() } catch { }; $pipe = $null }
            Start-Sleep -Seconds 3
        }
        Start-Sleep -Milliseconds 800
    }
}
function Dc-Sync {
    $DcState.Enabled = ($Conf.DiscordRP -eq $true)
    $DcState.Id = $(if ($Conf.DiscordId) { [string]$Conf.DiscordId } else { [string]$DiscordId })
    $DcState.Art = [bool]$DiscordArt
    $pn = @($Pages.Keys); $DcState.Page = $(if ($Nav.SelectedIndex -ge 0 -and $Nav.SelectedIndex -lt $pn.Count) { [string]$pn[$Nav.SelectedIndex] } else { 'Looky' })
}
if (-not $DiscordId) {
    $DcBox = New-C TextBox @{ Width = 190; Text = [string]$Conf.DiscordId; MaxLength = 24; Padding = '8,6' }
    $DcBox.Add_TextChanged({ $Conf.DiscordId = ($DcBox.Text -replace '[^0-9]', ''); Save-Later; Dc-Sync })
    $Pages[$SE] += New-Row 'Discord Application ID' $DcBox 'discord application id client rich presence'
}
Add-Opt $SE 'Discord Rich Presence' 'DiscordRP' $true 'discord rich presence rp status playing activity' {
    param($c)
    Dc-Sync
    if ($c.IsChecked) {
        if (-not $DcState.Id) { $c.IsChecked = $false; $Conf.DiscordRP = $false; Dc-Sync; Status 'Paste a Discord Application ID in the box above first.'; return }
        $script:DcAnnounce = $true; Status 'Connecting to Discord...'
    } else { Status 'Discord Rich Presence off.' }
}
Add-Opt $SE 'Show clock' 'Clock' $true 'clock time date bottom bar' { Update-Clock }
Add-Opt $SE '24-hour clock' 'Clock24' $true 'clock 24 hour am pm time format' { Update-Clock }
$Pages[$SE] += New-Row 'Check for updates' (New-Btn 'Check' $null {
    Status 'Checking GitHub for a newer version...'
    Invoke-Bg { try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; (Invoke-RestMethod "https://api.github.com/repos/$($args[0])/releases/latest" -Headers @{ 'User-Agent' = 'Looky' } -TimeoutSec 10).tag_name } catch { '' } } $LookyRepo { param($r, $e)
        $tag = [string]$r[0]
        if (-not $tag) { Status 'Could not check for updates (no connection, or no release published yet).'; return }
        try { $newer = [version]($tag.TrimStart('v')) -gt [version]$LookyVer } catch { $newer = $false }
        if ($newer) { Status "Update available: $tag (you have v$LookyVer). Opening the download page..."; Start-Process "https://github.com/$LookyRepo/releases/latest" } else { Status "You are up to date (v$LookyVer)." }
    }
}) 'update version check github release latest'
function Make-RestorePoint {
    if (-not $IsAdmin) { Show-AdminNeeded; return }
    Status 'Creating restore point...'
    Invoke-Bg { try { Checkpoint-Computer -Description 'Looky' -RestorePointType MODIFY_SETTINGS -ErrorAction Stop; 'ok' } catch { 'ERR: ' + $_.Exception.Message } } $null { param($r, $e)
        $m = [string]$r[0]; if ($m -eq 'ok') { Status 'Restore point created.' } else { Status "Could not create a restore point: $($m -replace '^ERR: ', '') (System Protection may be off, or one was made in the last 24 hours.)" } }
}
$ScSl = New-C Slider @{ Width = 200; Minimum = 0.8; Maximum = 1.4; Value = [double]$Conf.Scale }
$ScSl.Add_ValueChanged({ if ($script:Ready) { $Conf.Scale = [math]::Round($ScSl.Value, 2); Scale-Later; Save-Later; Status "Interface size $([int]($Conf.Scale * 100))%" } })
$Pages[$SE] += New-Row 'Interface size' $ScSl 'scale zoom size text bigger smaller dpi'
$Pages[$SE] += New-Row 'Reset appearance to defaults (restarts the app)' (New-Btn 'Reset' $null { $Conf.Theme = 'Midnight'; $Conf.Shadows = $true; $Conf.Anim = $true; $Conf.Scale = 1.0; $Conf.Glow = $true; $Conf.Wallpaper = 'None'; $Conf.PgFade = $true; $Conf.PgSlide = $true; $Conf.PgZoom = $false; $Conf.PgStagger = $true; $Conf.PgSide = $false; $Conf.PgBlur = $false; $Conf.PgBounce = $false; $Conf.PgSlow = $false; Relaunch-App }) 'reset default restore appearance'

# --- performance & fixes page
function Get-SelfMB { [int]([Diagnostics.Process]::GetCurrentProcess().WorkingSet64 / 1MB) }
$script:LrT = New-Object Windows.Threading.DispatcherTimer; $script:LrT.Interval = [TimeSpan]::FromSeconds(60)
$script:LrT.Add_Tick({ [GC]::Collect(); [Win]::TrimSelf() })
if ($Conf.LowRam -eq $true) { $script:LrT.Start() }
function Set-LowRam($on) {
    $keys = 'Glow', 'GlowShift', 'Shadows', 'Anim', 'Wallpaper'
    if ($on) {
        if ($Conf.LowRam -ne $true) { foreach ($k in $keys) { $Conf["LR_$k"] = $Conf[$k] } }
        $Conf.Glow = $false; $Conf.GlowShift = $false; $Conf.Shadows = $false; $Conf.Anim = $false; $Conf.Wallpaper = 'None'; $Conf.LowRam = $true
        $script:LrT.Start()
    } else {
        foreach ($k in $keys) { if ($null -ne $Conf["LR_$k"]) { $Conf[$k] = $Conf["LR_$k"] } }
        $Conf.LowRam = $false; $script:LrT.Stop()
    }
    Save-Conf
    $w.FindName('Orbs').Visibility = $(if ($Conf.Glow -ne $false) { 'Visible' } else { 'Collapsed' })
    if ($Conf.Glow -ne $false -and $Conf.GlowShift -ne $false) { Start-GlowShift } else { Stop-GlowShift }
    Apply-Wall; Mark-Wall; Apply-Shadows
    $OrbsCb.IsChecked = ($Conf.Glow -ne $false); $GsCb.IsChecked = ($Conf.GlowShift -ne $false); $ShCb.IsChecked = ($Conf.Shadows -ne $false); $AnCb.IsChecked = ($Conf.Anim -ne $false)
    [GC]::Collect(); [Win]::TrimSelf()
}
$LrCb = New-C CheckBox @{ Style = $w.Resources['Tg']; IsChecked = ($Conf.LowRam -eq $true) }
$LrCb.Add_Click({ Set-LowRam ([bool]$LrCb.IsChecked); Status "Low RAM mode: $(if ($Conf.LowRam) { 'on - glow, shadows, animations and wallpaper are off' } else { 'off - your previous look is back' })" })
$Pages[$PF] += New-Row 'Low RAM mode' $LrCb 'low ram mode light memory performance lite weak old pc glow animation'

$MemTb = New-C TextBlock @{ Foreground = '#F0FFFFFF'; FontSize = 13; VerticalAlignment = 'Center'; Margin = '0,0,12,0'; Text = "$(Get-SelfMB) MB in use" }
$spMem = New-C StackPanel @{ Orientation = 'Horizontal' }; $spMem.Children.Add($MemTb) | Out-Null
$spMem.Children.Add((New-Btn 'Trim now' $null { $b = Get-SelfMB; [GC]::Collect(); [Win]::TrimSelf(); Sleep-UI 300; $a = Get-SelfMB; $MemTb.Text = "$a MB in use"; Status "Looky memory: $b MB to $a MB" })) | Out-Null
$Pages[$PF] += New-Row 'Looky memory use' $spMem 'looky memory ram usage trim size'
Add-Opt $PF 'Auto-trim Looky memory' 'AutoTrim' $true 'auto trim memory ram idle background' $null
Add-Opt $PF 'Pause effects when minimised' 'PauseMin' $true 'pause minimised glow clock ram cpu idle' $null
$Pages[$PF] += New-Row 'Create restore point (admin)' (New-Btn 'Create' $null { Make-RestorePoint }) 'restore point backup safety undo system protection rollback'


$Pages[$PF] += New-Row 'One-click boost' (New-Btn 'Boost' $null {
    Status 'Boosting...'; $script:B4 = Get-FreeRamGB
    Invoke-Bg { [void][Win]::TrimAll(); if ($args[0]) { [void][Win]::Purge(3); [void][Win]::Purge(4) }; $mb = Clean-Temp; ipconfig /flushdns 2>&1 | Out-Null; $mb } $IsAdmin { param($r, $e)
        [GC]::Collect(); [Win]::TrimSelf(); Sleep-UI 500; $a = Get-FreeRamGB
        Status "Boost done: free RAM $($script:B4) GB to $a GB, $($r[0]) MB of temp files cleaned, DNS flushed.$(if (-not $IsAdmin) { ' (RAM cache needs admin.)' })" }
}) 'boost speed fast performance optimise optimize clean ram one click' 

$Pages[$PF] += New-Row 'Restart Looky' (New-Btn 'Restart' $null { Relaunch-App }) 'restart relaunch reopen looky fix glitch'
$Pages[$PF] += New-Row 'Close leftover Looky copies' (New-Btn 'Close them' $null {
    try {
        Status 'Looking for other Looky processes...'; Flush-UI
        $procs = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe' OR Name='pwsh.exe'" | Where-Object { $_.ProcessId -ne $PID -and $_.CommandLine -match 'Looky' })
        foreach ($pr in $procs) { Stop-Process -Id $pr.ProcessId -Force -ErrorAction SilentlyContinue }
        Status "Closed $($procs.Count) other Looky process(es). Each one was holding memory."
    } catch { Status "Could not check: $($_.Exception.Message)" }
}) 'leftover background process task manager ram kill end close duplicate'
$Pages[$PF] += New-Row 'Restart Explorer' (New-Btn 'Restart' $null { Restart-Explorer }) 'explorer taskbar frozen blank restart fix'
$Pages[$PF] += New-Row 'Re-apply taskbar style' (New-Btn 'Re-apply' $null { try { Apply-Style; Status 'Taskbar style applied again.' } catch { Status "Could not apply: $($_.Exception.Message)" } }) 'taskbar style reset fix transparent'
$Pages[$PF] += New-Row 'Fix Explorer colours (sync dark/light mode)' (New-Btn 'Fix colours' $null {
    try {
        Status 'Fixing Explorer colours...'; Flush-UI
        $pz = "$P\Themes\Personalize"; if (-not (Test-Path $pz)) { New-Item $pz -Force | Out-Null }
        $apps = (Get-ItemProperty $pz -Name 'AppsUseLightTheme' -ErrorAction SilentlyContinue).AppsUseLightTheme; if ($null -eq $apps) { $apps = 1 }
        Set-ItemProperty $pz 'AppsUseLightTheme' $apps -Type DWord; Set-ItemProperty $pz 'SystemUsesLightTheme' $apps -Type DWord; Set-ItemProperty $pz 'EnableTransparency' 1 -Type DWord
        $script:Ready = $false
        foreach ($nm in 'Dark mode: Windows', 'Dark mode: apps') { if ($Ctl.ContainsKey($nm)) { $Ctl[$nm].IsChecked = ($apps -eq 0) } }
        if ($Ctl.ContainsKey('Transparency effects')) { $Ctl['Transparency effects'].IsChecked = $true }
        $script:Ready = $true
        [Win]::Broadcast('ImmersiveColorSet')
        Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue; Sleep-UI 3000
        if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }
        if ($Conf.Style -ne 'Default Windows') { Sleep-UI 2000; Apply-Style }
        Status "Explorer colours synced to $(if ($apps -eq 0) { 'dark' } else { 'light' }) mode and Explorer restarted."
    } catch { $script:Ready = $true; Status "Colour fix failed: $($_.Exception.Message)" }
}) 'explorer colours colors white black dark light mode theme mismatch half broken fix'
$Pages[$PF] += New-Row 'Reset accent colour to Windows default' (New-Btn 'Reset accent' $null {
    try {
        $ac = "$P\Explorer\Accent"
        foreach ($an in 'AccentColorMenu', 'StartColorMenu') { Remove-ItemProperty $ac $an -ErrorAction SilentlyContinue }
        Remove-ItemProperty 'HKCU:\Software\Microsoft\Windows\DWM' 'AccentColor' -ErrorAction SilentlyContinue
        Set-ItemProperty 'HKCU:\Control Panel\Desktop' 'AutoColorization' 1 -Type DWord -ErrorAction SilentlyContinue
        [Win]::Broadcast('ImmersiveColorSet')
        Status 'Accent colour reset to the Windows default. Sign out and back in to see it everywhere.'
    } catch { Status "Accent reset failed: $($_.Exception.Message)" }
}) 'accent colour color reset default windows wrong colours fix'
$Pages[$PF] += New-Row 'Rebuild icon cache' (New-Btn 'Rebuild' $null {
    try {
        Status 'Rebuilding icon cache...'; Flush-UI
        Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue; Sleep-UI 2000
        Remove-Item "$env:LOCALAPPDATA\IconCache.db" -Force -ErrorAction SilentlyContinue
        Get-ChildItem "$env:LOCALAPPDATA\Microsoft\Windows\Explorer" -Filter 'iconcache*' -Force -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
        Sleep-UI 2000; if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }
        if ($Conf.Style -ne 'Default Windows') { Sleep-UI 2000; Apply-Style }
        Status 'Icon cache rebuilt. Icons may take a moment to reappear.'
    } catch { Status "Icon cache rebuild failed: $($_.Exception.Message)" }
}) 'icons blank black wrong cache fix thumbnails'
$Pages[$PF] += New-Row 'Reset network stack (admin, restart)' (New-Btn 'Reset' $null {
    try {
        if (-not $IsAdmin) { Show-AdminNeeded; return }
        $ErrorActionPreference = 'Continue'; Status 'Resetting network...'; Flush-UI
        netsh winsock reset 2>&1 | Out-Null; netsh int ip reset 2>&1 | Out-Null; ipconfig /flushdns 2>&1 | Out-Null
        Status 'Network stack reset. Restart your PC to finish.'
    } catch { Status "Network reset failed: $($_.Exception.Message)" }
}) 'network internet wifi connection winsock reset fix dns'
$Pages[$PF] += New-Row 'Check system files (SFC, admin)' (New-Btn 'Run SFC' $null { try { Start-Process cmd.exe -ArgumentList '/k sfc /scannow' -Verb RunAs; Status 'System file check started in a new window.' } catch { Status 'System file check was cancelled.' } }) 'sfc system file checker repair corrupt windows fix'
$Pages[$PF] += New-Row 'Repair Windows image (DISM, admin)' (New-Btn 'Run DISM' $null { try { Start-Process cmd.exe -ArgumentList '/k DISM /Online /Cleanup-Image /RestoreHealth' -Verb RunAs; Status 'Windows image repair started in a new window.' } catch { Status 'Windows image repair was cancelled.' } }) 'dism image repair component store windows fix corrupt'
$Pages[$PF] += New-Row 'Reset Microsoft Store cache' (New-Btn 'Reset' $null { try { Start-Process wsreset.exe; Status 'Store cache reset started - the Store opens when it is done.' } catch { Status "Could not reset Store: $($_.Exception.Message)" } }) 'microsoft store wsreset cache apps fix'
$Pages[$PF] += New-Row 'Repair Looky settings file' (New-Btn 'Repair' $null {
    try {
        if (Test-Path $CfgFile) { Move-Item $CfgFile "$Dir\config.broken-$(Get-Date -Format yyyyMMdd-HHmmss).json" -Force }
        $script:NoSave = $true
        if ($PSCommandPath) { Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" } else { Start-Process ([Diagnostics.Process]::GetCurrentProcess().MainModule.FileName) }
        $w.Close()
    } catch { $script:NoSave = $false; Status "Repair failed: $($_.Exception.Message)" }
}) 'repair reset looky settings config broken fix defaults'

# --- FPS & Gaming
$Pages[$GM] += New-Row 'One-click FPS boost' (New-Btn 'Boost FPS' $null {
    Status 'Applying FPS tweaks...'
    try { Set-Plan 'Ultimate' } catch { try { Set-Plan 'High performance' } catch { } }
    $names = @('Game Mode','Disable fullscreen optimisations','Windowed game optimisations','Stop background game recording','Disable Xbox Game Bar capture','Disable mouse acceleration (sign out to apply)')
    if ($IsAdmin) { $names += 'Games get more CPU time (admin)', 'Games first, background second (admin)', 'Network throttling off (admin)', 'Favour foreground apps (admin)', 'Turn off power throttling (admin)' }
    foreach ($n in $names) { if ($Ctl.ContainsKey($n)) { $Ctl[$n].IsChecked = $true } }
    [void](Stop-Bulk)
    Invoke-Bg { [void][Win]::TrimAll() } $null { param($r, $e) Status "FPS boost applied: power plan, game tweaks, background bulk closed, RAM trimmed.$(if (-not $IsAdmin) { ' (Run as administrator for the CPU/network tweaks.)' })" }
}) 'fps boost game gaming performance one click frames latency'

# --- Debloat
$BloatFile = "$Dir\bloat-backup.json"
$RunPat = 'Teams|YourPhone|PhoneExperience|GameBar|Skype|Adobe|jusched|EdgeAutoLaunch|CCXProcess|Cortana|Copilot'
$BulkSvc = 'DiagTrack','dmwappushservice','MapsBroker','RetailDemo','Fax','WMPNetworkSvc'
$AppxList = 'Microsoft.BingNews','Microsoft.BingWeather','Microsoft.GetHelp','Microsoft.Getstarted','Microsoft.MicrosoftSolitaireCollection','Microsoft.MicrosoftOfficeHub','Microsoft.People','Microsoft.WindowsFeedbackHub','Microsoft.YourPhone','Clipchamp.Clipchamp','MicrosoftTeams','MSTeams','Microsoft.PowerAutomateDesktop','Microsoft.MixedReality.Portal','Microsoft.Microsoft3DViewer','Microsoft.SkypeApp','Microsoft.549981C3F5F10','Microsoft.Todos'
function Load-Bloat { $r = @{ Run = @(); Svc = @() }; if (Test-Path $BloatFile) { try { $j = Get-Content $BloatFile -Raw | ConvertFrom-Json; $r.Run = @($j.Run | Where-Object { $_ }); $r.Svc = @($j.Svc | Where-Object { $_ }) } catch { } }; $r }
function Save-Bloat($b) { @{ Run = @($b.Run); Svc = @($b.Svc) } | ConvertTo-Json -Depth 5 | Set-Content $BloatFile }
function Disable-BulkStartup {
    $b = Load-Bloat; $n = 0
    foreach ($rp in 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run') {
        if ($rp -like 'HKLM*' -and -not $IsAdmin) { continue }
        $k = Get-Item $rp -ErrorAction SilentlyContinue; if (-not $k) { continue }
        foreach ($vn in $k.GetValueNames()) { if ($vn -and ($vn -match $RunPat -or [string]$k.GetValue($vn) -match $RunPat)) {
            $b.Run += @{ Path = $rp; Name = $vn; Value = [string]$k.GetValue($vn) }; Remove-ItemProperty $rp $vn -ErrorAction SilentlyContinue; $n++ } }
    }
    Save-Bloat $b; $n
}
function Restore-BulkStartup { $b = Load-Bloat; $n = 0; foreach ($e in $b.Run) { try { Set-ItemProperty $e.Path $e.Name $e.Value -Type String; $n++ } catch { } }; $b.Run = @(); Save-Bloat $b; $n }
function Disable-BulkSvc {
    $b = Load-Bloat; $n = 0
    foreach ($sv in $BulkSvc) { $o = Get-Service $sv -ErrorAction SilentlyContinue
        if ($o -and [string]$o.StartType -ne 'Disabled') { $b.Svc += @{ Name = $sv; Start = [string]$o.StartType }; Stop-Service $sv -Force -ErrorAction SilentlyContinue; Set-Service $sv -StartupType Disabled; $n++ } }
    Save-Bloat $b; $n
}
function Restore-BulkSvc { $b = Load-Bloat; $n = 0; foreach ($e in $b.Svc) { if ($e.Start -in 'Automatic','Manual') { try { Set-Service $e.Name -StartupType $e.Start; $n++ } catch { } } }; $b.Svc = @(); Save-Bloat $b; $n }
$Pages[$DB] += New-Row 'Close unneeded background apps' (New-Btn 'Close now' $null { Status "Closed $(Stop-Bulk) background process(es)." }) 'close kill bulk background apps teams widgets phone link bloat'
Add-Opt $DB 'Keep them closed' 'BulkKill' $false 'keep closed reopen bulk background bloat watcher' {
    if ($Conf.BulkKill) { [void](Stop-Bulk); $script:BulkT.Start(); Status "Keeping bloat closed.$(if (-not $Boot.IsChecked) { ' Turn on Apply visuals on Windows startup (Taskbar Studio) to keep doing it when Looky is closed.' })" } else { $script:BulkT.Stop() }
}
$spD1 = New-C StackPanel @{ Orientation = 'Horizontal' }
$spD1.Children.Add((New-Btn 'Stop them' $null { try { Status "Removed $(Disable-BulkStartup) startup entries (saved, so you can restore them)." } catch { Status "Failed: $($_.Exception.Message)" } })) | Out-Null
$bR1 = New-Btn 'Restore' $null { try { Status "Restored $(Restore-BulkStartup) startup entries." } catch { Status "Failed: $($_.Exception.Message)" } }; $bR1.Margin = '6,0,0,0'; $spD1.Children.Add($bR1) | Out-Null
$Pages[$DB] += New-Row 'Stop them starting with Windows' $spD1 'startup autostart boot bloat disable teams adobe edge'
$spD2 = New-C StackPanel @{ Orientation = 'Horizontal' }
$spD2.Children.Add((New-Btn 'Switch off' $null { try { if (-not $IsAdmin) { Show-AdminNeeded; return }; Status "Disabled $(Disable-BulkSvc) junk service(s) (saved, so you can restore them)." } catch { Status "Failed: $($_.Exception.Message)" } })) | Out-Null
$bR2 = New-Btn 'Restore' $null { try { if (-not $IsAdmin) { Show-AdminNeeded; return }; Status "Restored $(Restore-BulkSvc) service(s)." } catch { Status "Failed: $($_.Exception.Message)" } }; $bR2.Margin = '6,0,0,0'; $spD2.Children.Add($bR2) | Out-Null
$Pages[$DB] += New-Row 'Switch off junk services (admin)' $spD2 'services telemetry diagtrack fax maps retail demo disable debloat admin'
$Pages[$DB] += New-Row 'Remove preinstalled apps' (New-Btn 'Remove...' $null {
    $ans = [Windows.MessageBox]::Show("This uninstalls apps like Bing News/Weather, Clipchamp, Solitaire, Teams, Phone Link, Get Help, Tips and 3D Viewer.`n`nYou can reinstall any of them from the Microsoft Store. Continue?", 'Looky', 'YesNo', 'Warning')
    if ($ans -ne 'Yes') { Status 'Cancelled - nothing was removed.'; return }
    Status 'Removing preinstalled apps (this can take a minute, Looky stays usable)...'
    Invoke-Bg { $c = 0; foreach ($n in $args[0]) { foreach ($p in @(Get-AppxPackage -Name $n -ErrorAction SilentlyContinue)) { try { Remove-AppxPackage -Package $p.PackageFullName -ErrorAction Stop; $c++ } catch { } } }; $c } $AppxList { param($r, $e) if ($e) { Status "Remove failed: $e" } else { Status "Removed $($r[0]) app(s). Reinstall any from the Microsoft Store if you miss one." } }
}) 'debloat remove uninstall preinstalled apps bloatware clipchamp solitaire news weather'

$Pages[$DB] += New-Row 'Preview what Debloat will change' (New-Btn 'Preview' $null {
    Status 'Checking what would change...'
    $procs = @(Get-Process -Name $BulkProcs -ErrorAction SilentlyContinue | ForEach-Object { $_.ProcessName } | Sort-Object -Unique)
    $runs = @(); foreach ($rp in 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run') { $k = Get-Item $rp -ErrorAction SilentlyContinue; if ($k) { foreach ($vn in $k.GetValueNames()) { if ($vn -and ($vn -match $RunPat -or [string]$k.GetValue($vn) -match $RunPat)) { $runs += $vn } } } }
    $svcs = @($BulkSvc | Where-Object { $o = Get-Service $_ -ErrorAction SilentlyContinue; $o -and [string]$o.StartType -ne 'Disabled' })
    $script:PreTxt = "Running now (would be closed): $(if ($procs) { $procs -join ', ' } else { 'nothing' })`n`nStartup entries (would be removed): $(if ($runs) { $runs -join ', ' } else { 'none' })`n`nServices (would be disabled): $(if ($svcs) { $svcs -join ', ' } else { 'none' })"
    Invoke-Bg { foreach ($n in $args[0]) { (Get-AppxPackage -Name $n -ErrorAction SilentlyContinue).Name } } $AppxList { param($r, $e)
        $apps = @($r | Where-Object { $_ })
        [void][Windows.MessageBox]::Show("$($script:PreTxt)`n`nInstalled apps (would be removed): $(if ($apps) { $apps -join ', ' } else { 'none' })`n`nNothing has been changed.", 'Looky - preview', 'OK', 'Information'); Status 'Preview shown. Nothing was changed.' }
}) 'preview dry run debloat what changes'
# --- Internet
$NetTb = New-C TextBlock @{ Foreground = '#F0FFFFFF'; FontSize = 13; VerticalAlignment = 'Center'; TextWrapping = 'Wrap'; MaxWidth = 420; Text = $(if ($Conf.LastNet) { [string]$Conf.LastNet } else { 'No test run yet.' }) }
$InfoTb = New-C TextBlock @{ Foreground = '#F0FFFFFF'; FontSize = 13; VerticalAlignment = 'Center'; TextWrapping = 'Wrap'; MaxWidth = 420; Text = 'Press Refresh above.' }
$DnsTb = New-C TextBlock @{ Foreground = '#F0FFFFFF'; FontSize = 13; VerticalAlignment = 'Center'; TextWrapping = 'Wrap'; MaxWidth = 420; Text = 'Press Test DNS.' }
$Pages[$NT] += New-Row 'Internet speed test' (New-Btn 'Run test' $null {
    if ($script:NetBusy) { Status 'A speed test is already running.'; return }
    $script:NetBusy = $true; $NetTb.Text = 'Testing... (about 20 seconds)'; Status 'Running speed test: ping, download, upload...'
    Invoke-Bg {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $o = [pscustomobject]@{ Ping = $null; Jitter = $null; Loss = $null; Down = $null; Up = $null }
        try {
            $pg = New-Object Net.NetworkInformation.Ping; $t = @()
            for ($i = 0; $i -lt 8; $i++) { try { $x = $pg.Send('1.1.1.1', 1500); if ($x.Status -eq 'Success') { $t += [int]$x.RoundtripTime } } catch { }; Start-Sleep -Milliseconds 80 }
            if ($t.Count) { $o.Ping = [int][Math]::Round(($t | Measure-Object -Average).Average); $o.Jitter = [int](($t | Measure-Object -Maximum).Maximum - ($t | Measure-Object -Minimum).Minimum); $o.Loss = [int](100 * (8 - $t.Count) / 8) }
        } catch { }
        try {
            $sw = [Diagnostics.Stopwatch]::StartNew(); $rq = [Net.HttpWebRequest]::Create('https://speed.cloudflare.com/__down?bytes=40000000'); $rq.Timeout = 15000; $rq.UserAgent = 'Looky'
            $rp = $rq.GetResponse(); $sm = $rp.GetResponseStream(); $bf = New-Object byte[] 131072; $tot = 0
            while (($n = $sm.Read($bf, 0, $bf.Length)) -gt 0) { $tot += $n; if ($sw.Elapsed.TotalSeconds -gt 10) { break } }
            $sw.Stop(); $rp.Close(); if ($sw.Elapsed.TotalSeconds -gt 0.3) { $o.Down = [Math]::Round(($tot * 8 / 1e6) / $sw.Elapsed.TotalSeconds, 1) }
        } catch { }
        try {
            $dt = New-Object byte[] 10000000; $sw = [Diagnostics.Stopwatch]::StartNew(); $rq = [Net.HttpWebRequest]::Create('https://speed.cloudflare.com/__up'); $rq.Method = 'POST'; $rq.ContentLength = $dt.Length; $rq.Timeout = 25000; $rq.UserAgent = 'Looky'
            $rs = $rq.GetRequestStream(); $rs.Write($dt, 0, $dt.Length); $rs.Close(); $rp = $rq.GetResponse(); $rp.Close(); $sw.Stop()
            $o.Up = [Math]::Round(($dt.Length * 8 / 1e6) / $sw.Elapsed.TotalSeconds, 1)
        } catch { }
        $o
    } $null { param($r, $e)
        $script:NetBusy = $false
        if ($e -or -not $r) { $NetTb.Text = 'The test failed. Check your connection and try again.'; Status 'Speed test failed.'; return }
        $x = $r[0]; $f = { param($v, $u) if ($null -eq $v) { 'n/a' } else { "$v $u" } }
        $txt = "Ping $(& $f $x.Ping 'ms')  |  Jitter $(& $f $x.Jitter 'ms')  |  Loss $(& $f $x.Loss '%')`nDownload $(& $f $x.Down 'Mbps')  |  Upload $(& $f $x.Up 'Mbps')   ($(Get-Date -Format 'HH:mm'))"
        $NetTb.Text = $txt; $Conf.LastNet = $txt; Save-Later; Status 'Speed test finished.'
    }
}) 'speed test internet download upload ping bandwidth jitter'
$Pages[$NT] += New-Row 'Last result' $NetTb 'result speed ping download upload'
$Pages[$NT] += New-Row 'Connection info' (New-Btn 'Refresh' $null {
    Status 'Reading connection info...'
    Invoke-Bg { try { $a = @(Get-NetAdapter | Where-Object { $_.Status -eq 'Up' -and $_.Virtual -eq $false }); if (-not $a) { 'No active network adapter found.' } else { ($a | ForEach-Object { $d = (Get-DnsClientServerAddress -InterfaceIndex $_.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue).ServerAddresses -join ', '; "$($_.Name): $($_.LinkSpeed), DNS $(if ($d) { $d } else { 'automatic' })" }) -join "`n" } } catch { 'Could not read adapter info.' } } $null { param($r, $e) $InfoTb.Text = [string]$r[0]; Status 'Connection info updated.' }
}) 'connection info adapter ip dns link speed wifi ethernet'
$Pages[$NT] += New-Row 'Active connection' $InfoTb 'connection adapter dns'
$Pages[$NT] += New-Row 'Find the fastest DNS' (New-Btn 'Test DNS' $null {
    $DnsTb.Text = 'Testing... (about 10 seconds)'; Status 'Testing DNS servers...'
    Invoke-Bg {
        $res = @()
        foreach ($d in @(@('Cloudflare', '1.1.1.1'), @('Google', '8.8.8.8'), @('Quad9', '9.9.9.9'))) {
            $ms = @(); for ($i = 0; $i -lt 6; $i++) { try { $t = Measure-Command { [void](Resolve-DnsName 'example.com' -Server $d[1] -DnsOnly -ErrorAction Stop) }; if ($i -gt 0) { $ms += $t.TotalMilliseconds } } catch { } }
            if ($ms.Count) { $res += [pscustomobject]@{ Name = $d[0]; Ms = [int][Math]::Round(($ms | Measure-Object -Average).Average) } }
        }
        if ($res.Count) { ($res | Sort-Object Ms | ForEach-Object { "$($_.Name) $($_.Ms) ms" }) -join '  |  ' } else { 'Could not reach any DNS server.' }
    } $null { param($r, $e) $DnsTb.Text = "Fastest first: $([string]$r[0])"; Status 'DNS test finished.' }
}) 'dns fastest test cloudflare google quad9 latency'
$Pages[$NT] += New-Row 'Fastest first' $DnsTb 'dns result'
function Set-DnsAll($name, $servers) {
    if (-not $IsAdmin) { Show-AdminNeeded; return }
    $script:DnsName = $name; Status "Switching DNS to $name..."
    Invoke-Bg { $s = $args[0]; $n = 0; foreach ($a in @(Get-NetAdapter | Where-Object { $_.Status -eq 'Up' -and $_.Virtual -eq $false })) { try { if ($s.Count) { Set-DnsClientServerAddress -InterfaceIndex $a.ifIndex -ServerAddresses $s -ErrorAction Stop } else { Set-DnsClientServerAddress -InterfaceIndex $a.ifIndex -ResetServerAddresses -ErrorAction Stop }; $n++ } catch { } }; try { Clear-DnsClientCache } catch { }; $n } $servers { param($r, $e)
        if ([int]$r[0] -gt 0) { Status "DNS set to $($script:DnsName) on $([int]$r[0]) connection(s)." } else { Status 'Could not change DNS. No active connection was found.' } }
}
$spDns = New-C StackPanel @{ Orientation = 'Horizontal' }
$spDns.Children.Add((New-Btn 'Cloudflare' $null { Set-DnsAll 'Cloudflare' @('1.1.1.1', '1.0.0.1') })) | Out-Null
foreach ($dd in @(@('Google', @('8.8.8.8', '8.8.4.4')), @('Quad9', @('9.9.9.9', '149.112.112.112')), @('Automatic', @()))) {
    $bd = New-Btn $dd[0] $dd { }; $bd.Margin = '6,0,0,0'; $bd.Add_Click({ param($s2, $e2) Set-DnsAll $s2.Tag[0] $s2.Tag[1] }); $spDns.Children.Add($bd) | Out-Null
}
$Pages[$NT] += New-Row 'Switch DNS (admin)' $spDns 'dns switch change cloudflare google quad9 automatic'
$Pages[$NT] += New-Row 'Flush DNS cache' (New-Btn 'Flush' $null {
    Invoke-Bg { $o = ipconfig /flushdns 2>&1 | Out-String; if ($o -match 'Successfully') { 'ok' } else { 'fail' } } $null { param($r, $e) if ([string]$r[0] -eq 'ok') { Status 'DNS cache flushed.' } else { Status 'Could not flush DNS. Try running Looky as administrator.' } }
}) 'dns flush cache fix'
$Pages[$NT] += New-Row 'Reset network stack (admin)' (New-Btn 'Reset...' $null {
    if (-not $IsAdmin) { Show-AdminNeeded; return }
    if ([Windows.MessageBox]::Show("This resets Winsock and the TCP/IP stack and flushes DNS. Your internet drops briefly and you need to restart your PC to finish.`n`nContinue?", 'Looky', 'YesNo', 'Warning') -ne 'Yes') { Status 'Cancelled. Nothing was changed.'; return }
    Status 'Resetting the network stack...'
    Invoke-Bg { netsh winsock reset | Out-Null; netsh int ip reset | Out-Null; ipconfig /flushdns | Out-Null; 'ok' } $null { param($r, $e) Status 'Network stack reset. Restart your PC to finish.' }
}) 'reset network winsock tcp ip fix internet repair broken'
$Pages[$ST] += New-Row 'Clean up Start menu' (New-Btn 'Clean up' $null {
    $names = @('Hide Recent section in Start', 'Hide Recommended in Start', 'More pins in Start*', 'Hide recently added apps', 'Hide recent items in Start', 'Hide account notifications in Start'); if ($IsAdmin) { $names += 'Hide recently added apps (policy, admin)' }
    $n = 0; foreach ($k in @($Ctl.Keys)) { foreach ($p in $names) { if ($k -like $p -and -not $Ctl[$k].IsChecked) { $Ctl[$k].IsChecked = $true; $n++ } } }
    Status "Start menu cleaned up ($n setting(s) changed). Reopen Start, or press Restart Explorer if it looks the same. Right-click pinned apps you do not use to unpin them.$(if (-not $IsAdmin) { ' (Run as administrator for the stronger recently-added fix.)' })"
}) 'start menu clean up recent recommended pins tidy'
Splash-Msg 'Searching for recommended settings for your PC...'


# --- navigation, search, buttons
$Sub = @{ $NT = 'Speed test, DNS and network tools'; 'Taskbar Studio' = 'Live effects and layout'; 'Theme & Colours' = 'Modes, accents and window behaviour'; 'Start & Menus' = 'Start menu and right-click menus'; 'Explorer & Desktop' = 'Files, folders and desktop icons'; 'Presets & Profiles' = 'One-click looks and your saved setups'; 'Privacy & System' = 'Less tracking, fewer ads, handy defaults'; 'Settings' = 'Themes, shadows, size and behaviour'; 'Performance & Fixes' = 'Low RAM mode, quick boosts and repair tools'; 'Wallpaper' = 'Backgrounds for Looky and your desktop'; $GM = 'Frame-rate and latency tweaks'; $DB = 'Close and remove unneeded bulk'; 'PC Optimization' = $(if ($IsAdmin) { 'Speed, cleanup and power' } else { 'Speed, cleanup and power  -  items marked (admin) need Run as administrator' }) }
function Anim-Color($brush, $hex) {
    $ca = New-Object Windows.Media.Animation.ColorAnimation -Property @{ To = [Windows.Media.Color][Windows.Media.ColorConverter]::ConvertFromString($hex); Duration = [TimeSpan]::FromMilliseconds(220) }
    $brush.BeginAnimation([Windows.Media.SolidColorBrush]::ColorProperty, $ca)
}
$script:NavDir = 1; $script:LastNav = -1
$script:EzQ = New-Object Windows.Media.Animation.QuinticEase -Property @{ EasingMode = 'EaseOut' }
$script:EzC = New-Object Windows.Media.Animation.CubicEase -Property @{ EasingMode = 'EaseOut' }
$script:EzIn = New-Object Windows.Media.Animation.CubicEase -Property @{ EasingMode = 'EaseIn' }
$script:EzB = New-Object Windows.Media.Animation.BackEase -Property @{ EasingMode = 'EaseOut'; Amplitude = 0.35 }
$StackBlur = New-Object Windows.Media.Effects.BlurEffect -Property @{ Radius = 0 }
$script:BlurT = New-Object Windows.Threading.DispatcherTimer; $script:BlurT.Interval = [TimeSpan]::FromMilliseconds(1400)
$script:BlurT.Add_Tick({ $script:BlurT.Stop(); $Stack.Effect = $null })
function Page-Anim { ($Conf.Anim -ne $false) -and ($Conf.PgFade -ne $false -or $Conf.PgSlide -ne $false -or $Conf.PgSide -eq $true -or $Conf.PgZoom -eq $true -or $Conf.PgBlur -eq $true) }
function Spd { if ($Conf.PgSlow -eq $true) { 1.7 } else { 1.0 } }
function Pick-Ease($e) { if ($Conf.PgBounce -eq $true) { $script:EzB } else { $e } }
function Mk-Anim($from, $to, $ms, $begin, $ease) { $k = Spd; New-Object Windows.Media.Animation.DoubleAnimation -Property @{ From = [double]$from; To = [double]$to; Duration = [TimeSpan]::FromMilliseconds($ms * $k); BeginTime = [TimeSpan]::FromMilliseconds($begin * $k); EasingFunction = $ease } }
function Reset-Stack {
    $Stack.BeginAnimation([Windows.UIElement]::OpacityProperty, $null); $Stack.Opacity = 1
    foreach ($p in 'XProperty','YProperty') { $StackT.BeginAnimation([Windows.Media.TranslateTransform]::$p, $null) }; $StackT.X = 0; $StackT.Y = 0
    foreach ($p in 'ScaleXProperty','ScaleYProperty') { $StackS.BeginAnimation([Windows.Media.ScaleTransform]::$p, $null) }; $StackS.ScaleX = 1; $StackS.ScaleY = 1
    $StackBlur.BeginAnimation([Windows.Media.Effects.BlurEffect]::RadiusProperty, $null); $StackBlur.Radius = 0; $script:BlurT.Stop(); $Stack.Effect = $null
}
function Animate-In($el, $i) {
    $dir = $script:NavDir; $tt = $el.RenderTransform; $d = $(if ($Conf.PgStagger -ne $false) { 20 * $i } else { 0 })
    $el.BeginAnimation([Windows.UIElement]::OpacityProperty, $null)
    foreach ($p in 'XProperty','YProperty') { $tt.BeginAnimation([Windows.Media.TranslateTransform]::$p, $null) }; $tt.X = 0; $tt.Y = 0; $el.Opacity = 1
    if ($Conf.PgFade -ne $false) { $el.Opacity = 0; $el.BeginAnimation([Windows.UIElement]::OpacityProperty, (Mk-Anim 0 1 460 $d $script:EzC)) }
    if ($Conf.PgSlide -ne $false) { $tt.Y = 24.0 * $dir; $tt.BeginAnimation([Windows.Media.TranslateTransform]::YProperty, (Mk-Anim (24.0 * $dir) 0 680 $d (Pick-Ease $script:EzQ))) }
    if ($Conf.PgSide -eq $true) { $tt.X = 40.0 * $dir; $tt.BeginAnimation([Windows.Media.TranslateTransform]::XProperty, (Mk-Anim (40.0 * $dir) 0 680 $d (Pick-Ease $script:EzQ))) }
}
function Animate-Stack {
    if (-not (Page-Anim)) { return }
    $n = 0; foreach ($c in $Stack.Children) { if ($c.RenderTransform -is [Windows.Media.TranslateTransform]) { Animate-In $c ([Math]::Min($n, 11)) }; $n++ }
    if ($Conf.PgZoom -eq $true) { $StackS.ScaleX = 0.95; $StackS.ScaleY = 0.95; foreach ($p in 'ScaleXProperty','ScaleYProperty') { $StackS.BeginAnimation([Windows.Media.ScaleTransform]::$p, (Mk-Anim 0.95 1.0 720 0 (Pick-Ease $script:EzQ))) } }
    if ($Conf.PgBlur -eq $true) { $StackBlur.Radius = 10; $Stack.Effect = $StackBlur; $StackBlur.BeginAnimation([Windows.Media.Effects.BlurEffect]::RadiusProperty, (Mk-Anim 10 0 560 0 $script:EzC)); $script:BlurT.Stop(); $script:BlurT.Start() }
}
# one timer drives the page swap, so spamming tabs can never stack up half-finished swaps: clicks during a swap just change which page gets built
$script:NavBusy = $false
$script:NavT = New-Object Windows.Threading.DispatcherTimer; $script:NavT.Interval = [TimeSpan]::FromMilliseconds(160)
$script:NavT.Add_Tick({
    $script:NavT.Stop(); Reset-Stack
    try { if (-not $Search.Text.Trim()) { Build-Page $script:PendingPage } } catch { Status "Page error: $($_.Exception.Message)" }
    $script:NavBusy = $false
})
function Show-Page($i) {
    $script:NavDir = $(if ($script:LastNav -lt 0 -or $i -ge $script:LastNav) { 1 } else { -1 }); $script:LastNav = $i
    if (-not $script:Ready -or $Stack.Children.Count -eq 0 -or -not (Page-Anim)) { $script:NavT.Stop(); $script:NavBusy = $false; Reset-Stack; Build-Page $i; return }
    $script:PendingPage = $i
    if ($script:NavBusy) { return }
    $script:NavBusy = $true; $dir = $script:NavDir
    $script:NavT.Interval = [TimeSpan]::FromMilliseconds(160 * (Spd))
    if ($Conf.PgFade -ne $false) { $Stack.BeginAnimation([Windows.UIElement]::OpacityProperty, (Mk-Anim 1 0 160 0 $script:EzIn)) }
    if ($Conf.PgSlide -ne $false) { $StackT.BeginAnimation([Windows.Media.TranslateTransform]::YProperty, (Mk-Anim 0 (-14.0 * $dir) 160 0 $script:EzIn)) }
    if ($Conf.PgSide -eq $true) { $StackT.BeginAnimation([Windows.Media.TranslateTransform]::XProperty, (Mk-Anim 0 (-26.0 * $dir) 160 0 $script:EzIn)) }
    if ($Conf.PgZoom -eq $true) { foreach ($p in 'ScaleXProperty','ScaleYProperty') { $StackS.BeginAnimation([Windows.Media.ScaleTransform]::$p, (Mk-Anim 1 0.97 160 0 $script:EzIn)) } }
    if ($Conf.PgBlur -eq $true) { $Stack.Effect = $StackBlur; $StackBlur.BeginAnimation([Windows.Media.Effects.BlurEffect]::RadiusProperty, (Mk-Anim 0 8 160 0 $script:EzIn)) }
    $script:NavT.Start()
}
function Build-Page($i) {
    $k = @($Pages.Keys)[$i]; $Stack.Children.Clear(); if ($k -eq $OP -and -not $SysTb.Text) { $SysTb.Text = 'Press Refresh to read CPU / RAM / disk' }
    try { $ScrollV.ScrollToTop() } catch { }
    $hd = New-C StackPanel @{ Margin = '0,4,0,16'; RenderTransform = (New-Object Windows.Media.TranslateTransform) }
    $hd.Children.Add((New-C TextBlock @{ Text = $k; FontSize = 30; FontWeight = 'SemiBold'; Effect = (Get-Shadow); Foreground = 'White' })) | Out-Null
    $hd.Children.Add((New-C TextBlock @{ Text = $Sub[$k]; FontSize = 13; Foreground = '#E6FFFFFF'; Margin = '0,2,0,0' })) | Out-Null
    $Stack.Children.Add($hd) | Out-Null
    foreach ($r in $Pages[$k]) { $Stack.Children.Add($r) | Out-Null }
    try { $Stack.UpdateLayout() } catch { }   # do the layout work BEFORE the animation starts so it runs smooth
    Animate-Stack
}
$Ico = @{}; $Ico[$TB] = 0x1F39B; $Ico[$TH] = 0x1F3A8; $Ico[$ST] = 0x1F9ED; $Ico[$EX] = 0x1F4C1; $Ico['Presets & Profiles'] = 0x2728; $Ico[$PV] = 0x1F512; $Ico[$OP] = 0x26A1; $Ico[$SE] = 0x2699; $Ico['Wallpaper'] = 0x1F5BC; $Ico[$PF] = 0x1F680; $Ico[$GM] = 0x1F3AE; $Ico[$DB] = 0x1F9F9; $Ico[$NT] = 0x1F310
foreach ($k in $Pages.Keys) {
    $nit = New-C ListBoxItem @{ Content = "$([char]::ConvertFromUtf32($Ico[$k]))   $k"; Tag = $Sub[$k] }
    $nit.Add_MouseEnter({ param($s, $e) Show-Hint $s.Tag }); $nit.Add_MouseLeave({ Hide-Hint })
    $Nav.Items.Add($nit) | Out-Null
}
$Nav.Add_SelectionChanged({ if ($Nav.SelectedIndex -ge 0) { if ($Search.Text) { $Search.Clear() } else { Show-Page $Nav.SelectedIndex } } })
$Nav.Add_PreviewMouseUp({ if ($Search.Text) { $Search.Clear() } })
function New-Label($text, $size, $brush, $margin) { New-C TextBlock @{ Text = $text; FontSize = $size; Foreground = $brush; Margin = $margin; RenderTransform = (New-Object Windows.Media.TranslateTransform) } }
function Run-Search { try { Run-SearchCore } catch { Status "Search error: $($_.Exception.Message)" } }
function Run-SearchCore {
    $Stack.BeginAnimation([Windows.UIElement]::OpacityProperty, $null); $Stack.Opacity = 1
    $q = $Search.Text.Trim().ToLower()
    if (-not $q) { Show-Page ([Math]::Max(0, $Nav.SelectedIndex)); return }
    $terms = @($q -split '\s+' | Where-Object { $_ })
    $found = @(); $i = 0
    foreach ($pg in $Pages.Keys) { foreach ($r in $Pages[$pg]) {
        $m = $r.Tag; if (-not $m) { continue }; $sc = 0; $hit = 0
        foreach ($t in $terms) { if ($m.Title.Contains($t)) { $sc += 3; $hit++ } elseif (($m.Hay + ' ' + $pg.ToLower()).Contains($t)) { $sc += 1; $hit++ } }
        if ($hit -gt 0) { $found += [pscustomobject]@{ Row = $r; Page = $pg; Score = $sc; Full = ($hit -eq $terms.Count); Idx = $i } }
        $i++
    } }
    $res = @($found | Where-Object { $_.Full }); $partial = $false
    if ($res.Count -eq 0 -and $found.Count -gt 0) { $res = $found; $partial = $true }
    $Stack.Children.Clear()
    $hd = New-C StackPanel @{ Margin = '0,4,0,12'; RenderTransform = (New-Object Windows.Media.TranslateTransform) }
    $hd.Children.Add((New-C TextBlock @{ Text = 'Search'; FontSize = 30; FontWeight = 'SemiBold'; Effect = (Get-Shadow); Foreground = 'White' })) | Out-Null
    $sub = if ($res.Count -eq 0) { "No settings match '$($Search.Text.Trim())'" } elseif ($partial) { "No exact match - closest results for '$($Search.Text.Trim())'" } else { "$($res.Count) result$(if ($res.Count -ne 1) { 's' }) for '$($Search.Text.Trim())'" }
    $hd.Children.Add((New-C TextBlock @{ Text = $sub; FontSize = 13; Foreground = '#E6FFFFFF'; Margin = '0,2,0,0' })) | Out-Null
    $Stack.Children.Add($hd) | Out-Null
    if ($res.Count -eq 0) {
        $Stack.Children.Add((New-Label "Try fewer words, or things like 'taskbar', 'dark', 'privacy', 'power', 'startup' or 'temp'." 13 '#C8FFFFFF' '0,8,0,0')) | Out-Null
    } else {
        foreach ($pg in $Pages.Keys) {
            $grp = @($res | Where-Object { $_.Page -eq $pg } | Sort-Object @{ Expression = 'Score'; Descending = $true }, @{ Expression = 'Idx'; Descending = $false })
            if ($grp.Count -eq 0) { continue }
            $Stack.Children.Add((New-Label "$pg  ($($grp.Count))" 12 "#$($ThmCol[0])" '2,6,0,8')) | Out-Null
            foreach ($g in $grp) { $Stack.Children.Add($g.Row) | Out-Null }
        }
    }
    $script:NavDir = 1; Animate-Stack; Status "Search: $($res.Count) match(es)"
}
$Search.Add_TextChanged({
    $Ph.Visibility = $(if ($Search.Text) { 'Collapsed' } else { 'Visible' }); $ClrBtn.Visibility = $(if ($Search.Text) { 'Visible' } else { 'Collapsed' })
    Run-Search
})
$ClrBtn.Add_MouseLeftButtonUp({ $Search.Clear(); $Search.Focus() | Out-Null })
function Restart-Explorer {
    if ($script:RxBusy) { return }; $script:RxBusy = $true
    try {
        Status 'Restarting Explorer...'; Flush-UI
        Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue; Sleep-UI 3000
        if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }
        if ($Conf.Style -ne 'Default Windows') { Apply-Style; Sleep-UI 2000; Apply-Style }
        Status 'Explorer restarted.'
    } finally { $script:RxBusy = $false }
}
$w.FindName('BtnRestart').Add_Click({ Restart-Explorer })
$w.FindName('BtnRestore').Add_Click({
    $bk = Latest-Backup; if (-not $bk) { Status 'No backup found.'; return }
    $script:Ready = $false
    $seen = @{}; $all = foreach ($f in (Get-ChildItem $Dir -Filter 'backup-*.json' | Sort-Object Name)) { (Get-Content $f.FullName -Raw | ConvertFrom-Json) }
    foreach ($e in $all) { if ($seen[$e.Name]) { continue }; $seen[$e.Name] = $true
        $t = $ByName[$e.Name]; if (-not $t) { continue }
        try {
            if ($e.Present) { Set-Tweak $t ([bool]$e.State) } elseif ($t.Kind -eq 'Reg') { Remove-ItemProperty $t.Path $t.Key -ErrorAction SilentlyContinue }
            $Ctl[$t.Name].IsChecked = Get-State $t
        } catch { }
    }
    $Conf.Style = 'Default Windows'; Save-Conf; $StyleBox.SelectedItem = 'Default Windows'; Apply-Style
    $script:Ready = $true; Restart-Explorer; Status "Restored from $($bk.Name) and restarted Explorer."
})

Set-Scale; Apply-Shadows; Apply-Glass; Start-GlowShift
$TopHints = @{ BtnRestart = 'Restarts Windows Explorer so taskbar, Start and desktop changes show up right away.'; BtnRestore = 'Puts every setting back how it was before you first used Looky, using your saved backup.'; BtnUndo = 'Reverses your last toggle change. Shortcut: Ctrl+Z.'; Search = 'Type to find any setting on any page. Shortcut: Ctrl+F.' }
foreach ($hk in $TopHints.Keys) { $he = $w.FindName($hk); if ($he) { $he.Add_MouseEnter({ param($s, $e) Show-Hint $TopHints[$s.Name] }); $he.Add_MouseLeave({ Hide-Hint }) } }
$Nav.SelectedIndex = [Math]::Min([int]$Conf.Page, $Pages.Count - 1); Show-Page $Nav.SelectedIndex
$script:Ready = $true
Status 'Ready. Changes apply instantly; use Restart Explorer if something needs a refresh.'
$w.Add_SourceInitialized({
    try {
        $h = (New-Object Windows.Interop.WindowInteropHelper $w).Handle
        [Windows.Interop.HwndSource]::FromHwnd($h).CompositionTarget.BackgroundColor = [Windows.Media.Colors]::Transparent
        [Win]::Backdrop($h, 3)
    } catch { }
})
$w.Add_Loaded({
    Close-Splash
    try { $w.Topmost = $true; [void]$w.Activate(); $w.Topmost = $false } catch { }
    try {
        $script:SafeT = New-Object Windows.Threading.DispatcherTimer; $script:SafeT.Interval = [TimeSpan]::FromMilliseconds(1500)
        $script:SafeT.Add_Tick({ $script:SafeT.Stop(); Close-Splash; try { [void]$w.Activate() } catch { } }); $script:SafeT.Start()
    } catch { }
    try {
        $script:ReapN = 0
        $script:ReapT = New-Object Windows.Threading.DispatcherTimer; $script:ReapT.Interval = [TimeSpan]::FromMilliseconds(1200)
        $script:ReapT.Add_Tick({
            $script:ReapN++
            if ($script:SplashSync.Done -or $script:ReapN -ge 8) {
                $script:ReapT.Stop()
                if ($script:SplashSync.Done) { Clean-Splash; try { $script:SplashPS.Dispose(); $splashRs.Dispose() } catch { } }
                try { $script:SplashSync.Wall = $null } catch { }
                [GC]::Collect(); [Win]::TrimSelf()
            }
        })
        $script:ReapT.Start()
    } catch { }
    try {
        $Root.Opacity = 0
        if ($Conf.Anim -ne $false) {
            $rs0 = New-Object Windows.Media.ScaleTransform -ArgumentList 0.965, 0.965; $Root.RenderTransformOrigin = [Windows.Point]::new(0.5, 0.5); $Root.RenderTransform = $rs0
            foreach ($p in 'ScaleXProperty','ScaleYProperty') { $rs0.BeginAnimation([Windows.Media.ScaleTransform]::$p, (Mk-Anim 0.965 1.0 650 0 $script:EzQ)) }
        }
        $Root.BeginAnimation([Windows.UIElement]::OpacityProperty, (New-Object Windows.Media.Animation.DoubleAnimation -Property @{ From = 0.0; To = 1.0; Duration = [TimeSpan]::FromMilliseconds(450) }))
        $ease = New-Object Windows.Media.Animation.SineEase -Property @{ EasingMode = 'EaseInOut' }
        foreach ($n in 'O1','O2') {
            $tt = $w.FindName($n); $dir = $(if ($n -eq 'O1') { 1 } else { -1 })
            foreach ($p in 'XProperty','YProperty') {
                $sec = $(if ($p -eq 'XProperty') { 11 } else { 8 })
                $d = New-Object Windows.Media.Animation.DoubleAnimation -Property @{ From = 0.0; To = 90.0 * $dir; Duration = [TimeSpan]::FromSeconds($sec); AutoReverse = $true; RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever; EasingFunction = $ease }
                $tt.BeginAnimation([Windows.Media.TranslateTransform]::$p, $d)
            }
        }
    } catch { $Root.Opacity = 1 }
    Show-Page ([Math]::Max(0, $Nav.SelectedIndex))
})
function Undo-Last {
    if ($UndoStack.Count -eq 0) { Status 'Nothing to undo.'; return }
    $n = $UndoStack.Pop(); $script:Undoing = $true; $c = $Ctl[$n]; $c.IsChecked = -not $c.IsChecked; $script:Undoing = $false
    Status "Undid: $n"
}
$w.FindName('BtnUndo').Add_Click({ Undo-Last })
$w.Add_PreviewKeyDown({
    param($s, $e)
    $ctrl = [Windows.Input.Keyboard]::Modifiers -band [Windows.Input.ModifierKeys]::Control
    if ($ctrl -and $e.Key -eq 'Z' -and -not ([Windows.Input.Keyboard]::FocusedElement -is [Windows.Controls.TextBox])) { Undo-Last; $e.Handled = $true }
    elseif ($ctrl -and $e.Key -eq 'F') { $Search.Focus() | Out-Null; $Search.SelectAll(); $e.Handled = $true }
    elseif ($e.Key -eq 'Escape' -and $Search.Text) { $Search.Clear() }
})
$w.Add_Closing({ $Conf.Page = $Nav.SelectedIndex; Save-Conf })
$script:ClockT = New-Object Windows.Threading.DispatcherTimer; $script:ClockT.Interval = [TimeSpan]::FromSeconds(1); $script:ClockT.Add_Tick({ Update-Clock }); Update-Clock; $script:ClockT.Start()
$script:AutoT = New-Object Windows.Threading.DispatcherTimer; $script:AutoT.Interval = [TimeSpan]::FromSeconds(45)
$script:AutoT.Add_Tick({ if ($Conf.AutoTrim -ne $false -and -not $w.IsActive) { [GC]::Collect(); [Win]::TrimSelf() } }); $script:AutoT.Start()
$script:BulkT = New-Object Windows.Threading.DispatcherTimer; $script:BulkT.Interval = [TimeSpan]::FromSeconds(15)
$script:BulkT.Add_Tick({ [void](Stop-Bulk) }); if ($Conf.BulkKill -eq $true) { $script:BulkT.Start() }
$script:DcAnnounce = $false; Dc-Sync
$script:DcRs = [runspacefactory]::CreateRunspace(); $script:DcRs.ApartmentState = 'MTA'; $script:DcRs.Open()
$script:DcPs = [powershell]::Create(); $script:DcPs.Runspace = $script:DcRs; [void]$script:DcPs.AddScript($DcWorker.ToString()).AddArgument($DcState); [void]$script:DcPs.BeginInvoke()
$script:DcT = New-Object Windows.Threading.DispatcherTimer; $script:DcT.Interval = [TimeSpan]::FromSeconds(2)
$script:DcT.Add_Tick({
    Dc-Sync
    if ($script:DcAnnounce -and $DcState.State -notin 'off', 'connecting') {
        $script:DcAnnounce = $false
        Status $(switch ($DcState.State) {
            'live' { 'Discord Rich Presence is live. Check your Discord profile.' }
            'nodiscord' { 'The Discord desktop app is not running. Looky will connect by itself when you open it.' }
            'nopipe' { 'Could not open Discord. Looky will keep retrying.' }
            default { "Discord Rich Presence hit a problem: $($DcState.Err). Looky will keep retrying.$(if ($IsAdmin) { ' (Looky is running as administrator but Discord usually is not.)' })" }
        })
    }
})
$script:DcT.Start()
$w.Add_Closed({ $DcState.Stop = $true })
$w.Add_StateChanged({
    if ($w.WindowState -eq 'Minimized') {
        if ($Conf.PauseMin -ne $false) { $script:ClockT.Stop(); $w.FindName('Orbs').Visibility = 'Collapsed'; Stop-GlowShift }
        [GC]::Collect(); [Win]::TrimSelf()
    } elseif ($Conf.PauseMin -ne $false) {
        Update-Clock; $script:ClockT.Start(); if ($Conf.Glow -ne $false) { $w.FindName('Orbs').Visibility = 'Visible'; Start-GlowShift }
    }
})
$w.Add_ContentRendered({
    if ($script:FirstDone) { return }; $script:FirstDone = $true
    $w.Dispatcher.BeginInvoke([Windows.Threading.DispatcherPriority]::ApplicationIdle, [Action]{
        try { $bn = [int](Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').CurrentBuild; if ($bn -lt 22000) { Status "Heads up: Looky is built for Windows 11 (this is build $bn). Some tweaks may not apply." } } catch { }
        if ($IsAdmin -and -not $Conf.RPAsked) {
            $Conf.RPAsked = $true; Save-Later
            if ([Windows.MessageBox]::Show("Create a Windows restore point before you start changing things?`n`nYou can always do this later from Performance & Fixes.", 'Looky', 'YesNo', 'Question') -eq 'Yes') { Make-RestorePoint }
        }
    }) | Out-Null
})
Wait-Splash
if (-not $Conf.ScanAsked -or $Conf.ScanAuto -eq $true) { $askFirst = ($Conf.ScanAuto -ne $true); $Conf.ScanAsked = $true; try { Save-Conf } catch { }; Run-Scan $askFirst }
try { $w.ShowDialog() | Out-Null } catch { $script:SplashSync.Close = $true; throw }
Clean-Splash
# the splash runs on its own STA thread; make sure nothing can keep the process alive after the window closes
[Environment]::Exit(0)
