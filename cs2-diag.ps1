<#
.SYNOPSIS
  CS2 frametime diagnostic. Read-only. Prints power plan, HAGS, Game Mode,
  display refresh rates, GPU/driver and power management settings.

.DESCRIPTION
  Reads settings and prints a short report tagged [OK], [CHECK] or [INFO].
  It changes nothing: no registry writes, no power plan changes, no services,
  no network calls, and it does not read or touch any game files.
  No administrator rights required.

  Privacy: the report does not print user name, computer name, IP or MAC
  addresses, or hardware serial numbers, so it can be pasted into Discord
  or Reddit.

.PARAMETER OutFile
  Optional. Also save the plain-text report to this file. Without it, the
  report is only printed to the console.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\cs2-diag.ps1

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\cs2-diag.ps1 -OutFile .\diag-report.txt
#>
[CmdletBinding()]
param(
  [string]$OutFile
)

$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'

$onWindows = $true
if ($PSVersionTable.PSVersion.Major -ge 6) { $onWindows = [bool]$IsWindows }
elseif ($env:OS -ne 'Windows_NT') { $onWindows = $false }

$script:Report = New-Object System.Collections.Generic.List[string]
$script:Count = @{ OK = 0; CHECK = 0; INFO = 0 }

function Write-Line {
  param([string]$Text = '', [string]$Color = 'Gray')
  $script:Report.Add($Text)
  Write-Host $Text -ForegroundColor $Color
}

function Add-Result {
  param(
    [ValidateSet('OK', 'CHECK', 'INFO')][string]$Tag,
    [string]$Check,
    [string]$Value,
    [string]$Note = ''
  )
  $script:Count[$Tag]++
  $color = 'Gray'
  if ($Tag -eq 'OK') { $color = 'Green' }
  elseif ($Tag -eq 'CHECK') { $color = 'Yellow' }
  else { $color = 'Cyan' }
  $head = '[{0}]' -f $Tag
  $script:Report.Add(('{0,-8} {1}: {2}' -f $head, $Check, $Value))
  Write-Host ('{0,-8} ' -f $head) -ForegroundColor $color -NoNewline
  Write-Host ('{0}: ' -f $Check) -NoNewline
  Write-Host $Value -ForegroundColor White
  if ($Note) {
    $script:Report.Add(('         ' + $Note))
    Write-Host ('         ' + $Note) -ForegroundColor DarkGray
  }
}

function Get-RegValue {
  param([string]$Path, [string]$Name)
  try {
    $item = Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction Stop
    return $item.$Name
  } catch { return $null }
}

# Reads "powercfg /query" output for one setting. Returns AC/DC indexes.
# Parses hex values (0x...) so it works on localized Windows.
function Get-PowerIndex {
  param([string]$SubGroup, [string]$Setting)
  try {
    $out = @(& powercfg.exe /query SCHEME_CURRENT $SubGroup $Setting 2>$null)
    $hex = @()
    foreach ($line in $out) {
      if ($line -match '0x([0-9a-fA-F]+)\s*$') { $hex += [Convert]::ToInt64($Matches[1], 16) }
    }
    if ($hex.Count -ge 2) { return @{ AC = $hex[$hex.Count - 2]; DC = $hex[$hex.Count - 1] } }
    if ($hex.Count -eq 1) { return @{ AC = $hex[0]; DC = $hex[0] } }
  } catch { }
  return $null
}

Write-Line ''
Write-Line 'CS2 frametime diagnostic (read-only)' 'White'
Write-Line 'No changes are made to your system. No personal identifiers are printed.' 'DarkGray'
Write-Line ('Generated: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm')) 'DarkGray'
Write-Line ('-' * 72) 'DarkGray'

if (-not $onWindows) {
  Write-Line 'This script only runs on Windows.' 'Red'
  return
}

# ---------------------------------------------------------------- 1. Power plan
try {
  $pc = (& powercfg.exe /getactivescheme 2>$null) -join ' '
  $guid = ''
  $name = ''
  if ($pc -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') { $guid = $Matches[1].ToLower() }
  if ($pc -match '\((.+)\)\s*$') { $name = $Matches[1] }
  $known = @{
    '381b4222-f694-41f0-9685-ff5bb260df2e' = 'Balanced'
    '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c' = 'High performance'
    'e9a42b02-d5df-448d-aa00-03f14749eb61' = 'Ultimate performance'
    'a1841308-3541-4fab-bc81-f71556f20b4a' = 'Power saver'
  }
  if ($known.ContainsKey($guid)) { $name = $known[$guid] }
  if (-not $name) { $name = 'unknown' }
  if ($guid -eq 'a1841308-3541-4fab-bc81-f71556f20b4a') {
    Add-Result 'CHECK' 'Power plan' $name 'Power saver limits CPU performance. Use Balanced and measure.'
  } elseif ($known.ContainsKey($guid)) {
    Add-Result 'OK' 'Power plan' $name 'Balanced is fine for most systems. Compare other plans only by measuring.'
  } elseif ($guid) {
    Add-Result 'INFO' 'Power plan' ('{0} [{1}]' -f $name, $guid) 'Custom or vendor plan. Fine if your measurements say so.'
  } else {
    Add-Result 'INFO' 'Power plan' 'could not read' ''
  }
} catch { Add-Result 'INFO' 'Power plan' 'could not read' '' }

# ---------------------------------------------------------------- 2. HAGS
$hags = Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode'
if ($hags -eq 2) {
  Add-Result 'INFO' 'HAGS' 'On (HwSchMode=2)' 'Effect depends on GPU, driver and game. Test both states and compare 1% lows.'
} elseif ($hags -eq 1) {
  Add-Result 'INFO' 'HAGS' 'Off (HwSchMode=1)' 'Effect depends on GPU, driver and game. Test both states and compare 1% lows.'
} else {
  Add-Result 'INFO' 'HAGS' 'Not set (Windows default)' 'Effect depends on GPU, driver and game. Test both states and compare 1% lows.'
}

# ---------------------------------------------------------------- 3. Game Mode
$gm = Get-RegValue 'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled'
$gm2 = Get-RegValue 'HKCU:\Software\Microsoft\GameBar' 'AllowAutoGameMode'
if ($gm -eq 0 -or ($null -eq $gm -and $gm2 -eq 0)) {
  Add-Result 'CHECK' 'Game Mode' 'Off' 'Game Mode holds back some background activity while you play. Consider turning it on.'
} elseif ($null -eq $gm) {
  Add-Result 'OK' 'Game Mode' 'On (Windows default)' ''
} else {
  Add-Result 'OK' 'Game Mode' 'On' ''
}

# ---------------------------------------------------------------- 4. Displays and refresh rate
$shown = $false
$hzList = @()
try {
  if (-not ('Cs2FtDisplay' -as [type])) {
    Add-Type -TypeDefinition @"
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public class Cs2FtDisplay {
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
  public struct DISPLAY_DEVICE {
    public int cb;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string DeviceName;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceString;
    public int StateFlags;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceID;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceKey;
  }

  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
  public struct DEVMODE {
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmDeviceName;
    public short dmSpecVersion;
    public short dmDriverVersion;
    public short dmSize;
    public short dmDriverExtra;
    public int dmFields;
    public int dmPositionX;
    public int dmPositionY;
    public int dmDisplayOrientation;
    public int dmDisplayFixedOutput;
    public short dmColor;
    public short dmDuplex;
    public short dmYResolution;
    public short dmTTOption;
    public short dmCollate;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmFormName;
    public short dmLogPixels;
    public int dmBitsPerPel;
    public int dmPelsWidth;
    public int dmPelsHeight;
    public int dmDisplayFlags;
    public int dmDisplayFrequency;
    public int dmICMMethod;
    public int dmICMIntent;
    public int dmMediaType;
    public int dmDitherType;
    public int dmReserved1;
    public int dmReserved2;
    public int dmPanningWidth;
    public int dmPanningHeight;
  }

  [DllImport("user32.dll", CharSet = CharSet.Unicode)]
  static extern bool EnumDisplayDevices(string lpDevice, uint iDevNum, ref DISPLAY_DEVICE lpDisplayDevice, uint dwFlags);

  [DllImport("user32.dll", CharSet = CharSet.Unicode)]
  static extern bool EnumDisplaySettings(string deviceName, int modeNum, ref DEVMODE devMode);

  const int ENUM_CURRENT_SETTINGS = -1;

  // Each row: monitor name, width, height, current Hz, highest Hz at this resolution, primary (1/0)
  public static List<string[]> GetDisplays() {
    var result = new List<string[]>();
    for (uint i = 0; i < 32; i++) {
      DISPLAY_DEVICE dd = new DISPLAY_DEVICE();
      dd.cb = Marshal.SizeOf(typeof(DISPLAY_DEVICE));
      if (!EnumDisplayDevices(null, i, ref dd, 0)) break;
      bool attached = (dd.StateFlags & 0x1) != 0;
      bool mirror = (dd.StateFlags & 0x8) != 0;
      if (!attached || mirror) continue;
      bool primary = (dd.StateFlags & 0x4) != 0;

      DEVMODE cur = new DEVMODE();
      cur.dmSize = (short)Marshal.SizeOf(typeof(DEVMODE));
      if (!EnumDisplaySettings(dd.DeviceName, ENUM_CURRENT_SETTINGS, ref cur)) continue;

      int maxHz = cur.dmDisplayFrequency;
      DEVMODE m = new DEVMODE();
      m.dmSize = (short)Marshal.SizeOf(typeof(DEVMODE));
      for (int k = 0; EnumDisplaySettings(dd.DeviceName, k, ref m); k++) {
        if (m.dmPelsWidth == cur.dmPelsWidth && m.dmPelsHeight == cur.dmPelsHeight && m.dmDisplayFrequency > maxHz) {
          maxHz = m.dmDisplayFrequency;
        }
      }

      string monName = "";
      DISPLAY_DEVICE md = new DISPLAY_DEVICE();
      md.cb = Marshal.SizeOf(typeof(DISPLAY_DEVICE));
      if (EnumDisplayDevices(dd.DeviceName, 0, ref md, 0) && !string.IsNullOrEmpty(md.DeviceString)) monName = md.DeviceString;
      if (string.IsNullOrEmpty(monName)) monName = "Display";

      result.Add(new string[] {
        monName,
        cur.dmPelsWidth.ToString(),
        cur.dmPelsHeight.ToString(),
        cur.dmDisplayFrequency.ToString(),
        maxHz.ToString(),
        primary ? "1" : "0"
      });
    }
    return result;
  }
}
"@ -ErrorAction Stop
  }

  $displays = @([Cs2FtDisplay]::GetDisplays())
  $n = 0
  foreach ($d in $displays) {
    $n++
    $shown = $true
    $cur = [int]$d[3]
    $max = [int]$d[4]
    $hzList += $cur
    $label = 'Display {0}' -f $n
    $mon = [string]$d[0]
    # Drop generic names; keep model names. Never print device IDs.
    if ($mon -and $mon -ne 'Display' -and $mon -notmatch '^Generic PnP') { $label += ' (' + $mon + ')' }
    $primary = ''
    if ($d[5] -eq '1') { $primary = ', primary' }
    $val = '{0}x{1} @ {2} Hz (highest at this resolution: {3} Hz{4})' -f $d[1], $d[2], $cur, $max, $primary
    if ($cur -le 1) {
      Add-Result 'INFO' $label $val 'Refresh rate reported as default/unknown.'
    } elseif ($cur -le 60 -and $max -gt 60) {
      Add-Result 'CHECK' $label $val 'Running at 60 Hz while a higher rate is available. Check Settings > System > Display > Advanced display, cable and input.'
    } elseif ($cur -lt $max) {
      Add-Result 'CHECK' $label $val 'Current refresh rate is below the highest rate Windows lists for this resolution.'
    } else {
      Add-Result 'OK' $label $val ''
    }
  }
  if ($hzList.Count -gt 1) {
    $distinct = @($hzList | Sort-Object -Unique)
    $txt = (($hzList | ForEach-Object { "$_ Hz" }) -join ' / ')
    if ($distinct.Count -gt 1) {
      Add-Result 'INFO' 'Multi-monitor refresh' $txt 'Different refresh rates. If stutter appears when something moves on the second screen, test matching rates.'
    } else {
      Add-Result 'OK' 'Multi-monitor refresh' $txt ''
    }
  }
} catch { $shown = $false }

if (-not $shown) {
  # Fallback: WMI. Older WMI data can report 59/60 Hz on high refresh displays, so treat as indicative.
  try {
    $vcs = @(Get-CimInstance -ClassName Win32_VideoController -ErrorAction Stop | Where-Object { $_.CurrentRefreshRate })
    if ($vcs.Count -eq 0) { Add-Result 'INFO' 'Displays' 'could not enumerate displays' '' }
    foreach ($v in $vcs) {
      $cur = [int]$v.CurrentRefreshRate
      $max = 0
      if ($v.MaxRefreshRate) { $max = [int]$v.MaxRefreshRate }
      $val = '{0}x{1} @ {2} Hz (WMI fallback)' -f $v.CurrentHorizontalResolution, $v.CurrentVerticalResolution, $cur
      if ($cur -le 60) {
        Add-Result 'INFO' 'Display' $val 'WMI fallback can under-report high refresh rates. Confirm in Settings > System > Display > Advanced display.'
      } elseif ($max -gt $cur) {
        Add-Result 'CHECK' 'Display' $val ('Highest reported: {0} Hz.' -f $max)
      } else {
        Add-Result 'INFO' 'Display' $val 'WMI fallback value.'
      }
    }
  } catch { Add-Result 'INFO' 'Displays' 'could not enumerate displays' '' }
}

# ---------------------------------------------------------------- 5. GPU and driver
try {
  $gpus = @(Get-CimInstance -ClassName Win32_VideoController -ErrorAction Stop)
  if ($gpus.Count -eq 0) { Add-Result 'INFO' 'GPU' 'no display adapter information' '' }
  foreach ($g in $gpus) {
    if (-not $g.Name) { continue }
    $dd = $null
    try { if ($g.DriverDate) { $dd = [datetime]$g.DriverDate } } catch { }
    $ds = 'unknown date'
    if ($dd) { $ds = $dd.ToString('yyyy-MM-dd') }
    $vendor = 'Other'
    if ($g.Name -match 'NVIDIA|GeForce|Quadro') { $vendor = 'NVIDIA' }
    elseif ($g.Name -match 'AMD|Radeon|ATI') { $vendor = 'AMD' }
    elseif ($g.Name -match 'Intel') { $vendor = 'Intel' }
    $val = '{0} ({1}) | driver {2} | {3}' -f $g.Name, $vendor, $g.DriverVersion, $ds
    if ($g.Name -match 'Microsoft Basic') {
      Add-Result 'CHECK' 'GPU' $val 'Basic display driver in use. Install the GPU vendor driver.'
    } elseif ($dd -and $dd -lt (Get-Date).AddMonths(-12)) {
      Add-Result 'CHECK' 'GPU' $val 'Driver is older than about 12 months. Consider a current WHQL driver.'
    } else {
      Add-Result 'OK' 'GPU' $val ''
    }
  }
} catch { Add-Result 'INFO' 'GPU' 'could not read display adapter information' '' }

# Resizable BAR: best effort, read-only, no admin.
$rebarFound = $false
try {
  $smi = $null
  $cmd = Get-Command 'nvidia-smi.exe' -ErrorAction SilentlyContinue
  if ($cmd) { $smi = $cmd.Source }
  elseif (Test-Path -LiteralPath (Join-Path $env:SystemRoot 'System32\nvidia-smi.exe')) { $smi = Join-Path $env:SystemRoot 'System32\nvidia-smi.exe' }
  if ($smi) {
    # Only the "Resizable BAR" line is used; nothing else from nvidia-smi is printed.
    $lines = @(& $smi -q 2>$null)
    foreach ($line in $lines) {
      if ($line -match '^\s*Resizable BAR\s*:\s*(.+?)\s*$') {
        $state = $Matches[1]
        $rebarFound = $true
        if ($state -match '^(Yes|Enabled)') { Add-Result 'OK' 'Resizable BAR' ('Enabled (nvidia-smi: {0})' -f $state) '' }
        elseif ($state -match '^(No|Disabled)') { Add-Result 'INFO' 'Resizable BAR' ('Disabled (nvidia-smi: {0})' -f $state) 'Needs GPU, motherboard and BIOS support. Small effect in CS2; optional.' }
        else { Add-Result 'INFO' 'Resizable BAR' $state '' }
        break
      }
    }
  }
} catch { }

if (-not $rebarFound) {
  try {
    $classKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}'
    $subs = @(Get-ChildItem -LiteralPath $classKey -ErrorAction Stop | Where-Object { $_.PSChildName -match '^\d{4}$' })
    foreach ($s in $subs) {
      $props = Get-ItemProperty -LiteralPath $s.PSPath -ErrorAction SilentlyContinue
      if (-not $props) { continue }
      foreach ($p in $props.PSObject.Properties) {
        if ($p.Name -match '(?i)rebar|resizable.?bar') {
          $rebarFound = $true
          Add-Result 'INFO' 'Resizable BAR' ('{0} = {1}' -f $p.Name, $p.Value) 'Driver value, shown as stored. Confirm in GPU-Z or the GPU control panel if needed.'
        }
      }
    }
  } catch { }
}
if (-not $rebarFound) {
  Add-Result 'INFO' 'Resizable BAR' 'not readable without extra tools' 'Check GPU-Z ("Resizable BAR" field) or BIOS if you want to confirm.'
}

# ---------------------------------------------------------------- 6. Power management
$hb = Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled'
if ($hb -eq 1) {
  Add-Result 'CHECK' 'Fast Startup' 'On' 'Shutdown becomes partial hibernation. Turn it off if you troubleshoot odd behaviour after shutdown. Restart always does a full boot.'
} elseif ($hb -eq 0) {
  Add-Result 'OK' 'Fast Startup' 'Off' ''
} else {
  Add-Result 'INFO' 'Fast Startup' 'Not set (hibernation may be disabled)' ''
}

# PCIe Link State Power Management (ASPM)
$aspm = Get-PowerIndex '501a4d13-42af-4429-9fd1-a8218c268e20' 'ee12f906-d277-404b-b6da-e5fa1a576df5'
if ($aspm) {
  $map = @{ 0 = 'Off'; 1 = 'Moderate power savings'; 2 = 'Maximum power savings' }
  $acName = 'index ' + $aspm.AC
  if ($map.ContainsKey([int]$aspm.AC)) { $acName = $map[[int]$aspm.AC] }
  $val = 'AC: {0}' -f $acName
  if ($aspm.DC -ne $aspm.AC) { $val += (', DC: index {0}' -f $aspm.DC) }
  if ([int]$aspm.AC -eq 2) {
    Add-Result 'CHECK' 'PCIe Link State Power Management' $val 'Maximum savings can add latency when the link wakes. Test Off on a desktop if you see stutter.'
  } else {
    Add-Result 'INFO' 'PCIe Link State Power Management' $val ''
  }
} else {
  Add-Result 'INFO' 'PCIe Link State Power Management' 'could not read' ''
}

# USB selective suspend
$usb = Get-PowerIndex '2a737441-1930-4402-8d77-b2bebba308a3' '48e6b7a6-50f5-4782-a5d4-53bb8f07e226'
if ($usb) {
  if ([int]$usb.AC -eq 0) { Add-Result 'OK' 'USB selective suspend' 'Disabled (AC)' '' }
  else { Add-Result 'INFO' 'USB selective suspend' 'Enabled (AC)' 'Usually fine. If a USB mouse or headset drops out, test with it disabled.' }
} else {
  Add-Result 'INFO' 'USB selective suspend' 'could not read' ''
}

# Sleep timeout
$sleep = Get-PowerIndex '238c9fa8-0aad-41ed-83f4-97be242c8f20' '29f6c1db-86da-48c5-9fdb-f2b67b1f44da'
if ($sleep) {
  $sec = [int64]$sleep.AC
  if ($sec -eq 0) { Add-Result 'OK' 'Sleep after (AC)' 'Never' '' }
  else {
    $mins = [math]::Round($sec / 60, 0)
    if ($mins -le 30) { Add-Result 'INFO' 'Sleep after (AC)' ('{0} min' -f $mins) 'Short sleep timeout only matters if the PC sleeps between matches.' }
    else { Add-Result 'INFO' 'Sleep after (AC)' ('{0} min' -f $mins) '' }
  }
} else {
  Add-Result 'INFO' 'Sleep after (AC)' 'could not read' ''
}

# ---------------------------------------------------------------- summary
Write-Line ('-' * 72) 'DarkGray'
$summary = 'Summary: {0} OK | {1} CHECK | {2} INFO' -f $script:Count.OK, $script:Count.CHECK, $script:Count.INFO
Write-Line $summary 'White'
Write-Line 'CHECK = worth looking at. INFO = context, not a problem by itself. Change one thing at a time and measure.' 'DarkGray'
Write-Line ''

if ($OutFile) {
  try {
    $target = $OutFile
    if (-not [System.IO.Path]::IsPathRooted($target)) { $target = Join-Path (Get-Location).ProviderPath $target }
    [System.IO.File]::WriteAllLines($target, [string[]]$script:Report.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
    Write-Host ('Report saved: ' + $target) -ForegroundColor DarkGray
  } catch {
    Write-Host ('Could not save report: ' + $_.Exception.Message) -ForegroundColor Red
  }
}
