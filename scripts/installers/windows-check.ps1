# [DAW-WINDOWS-INSTALL] Installs the setup program as a user does, then proves the installed app: it opens a drawn window with
# no console and no song [DAW-PROJECT-START], renders a whole song with nothing but Windows on the PATH, and uninstalls without touching the songs.
# Usage: windows-check.ps1 <setup.exe> <picture.png>
param([Parameter(Mandatory)] [string] $Setup, [Parameter(Mandatory)] [string] $Picture)
$ErrorActionPreference = 'Stop'
function Assert($Holds, $Otherwise) { if (-not $Holds) { throw $Otherwise } }

$app = Join-Path $env:LOCALAPPDATA 'Programs\Perception Studio'
$songs = Join-Path $env:LOCALAPPDATA 'Perception Studio Songs'
$declared = Select-String -Path "$PSScriptRoot/../../src/studio/src/song_files.ospml" -Pattern 'export extension = "([a-z0-9]+)"'
Assert $declared 'song_files.ospml names no project extension'
$project = "codex-version.$($declared.Matches[0].Groups[1].Value)"
$entry = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Perception Studio'
$link = Join-Path ([Environment]::GetFolderPath('Programs')) 'Perception Studio.lnk'
# A user's PC has no MSYS2, Git or compiler.
$env:PATH = "$env:SystemRoot\System32;$env:SystemRoot;$env:SystemRoot\System32\WindowsPowerShell\v1.0"

$ran = Start-Process $Setup '/S' -Wait -PassThru
Assert ($ran.ExitCode -eq 0) "The installer exited $($ran.ExitCode)"
Assert (Test-Path $link) 'The installer made no Start menu entry'
Assert ((Get-ItemProperty $entry).DisplayVersion) 'Windows does not list the app as installed'

Start-Process $link
$studio = $null
foreach ($try in 1..300) {
    Start-Sleep -Milliseconds 200
    $studio = Get-Process 'Perception Studio' -ErrorAction SilentlyContinue | Where-Object MainWindowTitle | Select-Object -First 1
    if ($studio) { break }
}
if (-not $studio) {
    # Say why: run the host where its words can be read.
    $env:OSPREY_NATIVE_TITLE = 'Perception Studio'
    $why = Join-Path $env:TEMP 'studio.err'
    $words = "--timeline --machine `"$app/signal_flow.machine.json`""
    $again = Start-Process "$app\Perception Studio.exe" $words -RedirectStandardError $why -PassThru
    [void] $again.WaitForExit(15000)
    throw "Perception Studio opened no window (exit $($again.ExitCode)): $(Get-Content $why -Raw)"
}
Assert ($studio.MainWindowTitle -eq 'Perception Studio') "The window is titled '$($studio.MainWindowTitle)'"

Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type 'using System; using System.Runtime.InteropServices; public static class Win {
  [StructLayout(LayoutKind.Sequential)] public struct Rect { public int L, T, R, B; }
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr w, out Rect r);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr w); }'
[void] [Win]::SetForegroundWindow($studio.MainWindowHandle)
$colours = @{}
$shot = $null
foreach ($try in 1..50) {
    Assert (-not $studio.HasExited) 'Perception Studio closed by itself'
    $at = New-Object Win+Rect
    [void] [Win]::GetWindowRect($studio.MainWindowHandle, [ref] $at)
    if (($at.R - $at.L) -gt 0 -and ($at.B - $at.T) -gt 0) {
        $shot = New-Object System.Drawing.Bitmap ($at.R - $at.L), ($at.B - $at.T)
        [System.Drawing.Graphics]::FromImage($shot).CopyFromScreen($at.L, $at.T, 0, 0, $shot.Size)
        $colours = @{}
        for ($x = 0; $x -lt $shot.Width; $x += 9) { for ($y = 0; $y -lt $shot.Height; $y += 9) { $colours[$shot.GetPixel($x, $y).ToArgb()] = 1 } }
        if ($colours.Count -gt 40) { break }
    }
    Start-Sleep -Milliseconds 200
}
Assert (-not $studio.HasExited) 'Perception Studio closed by itself'
Assert ($shot -and $colours.Count -gt 40) "The window is blank: $($colours.Count) colours"
$shot.Save($Picture)
# It stays open.
Start-Sleep 5
Assert (-not $studio.HasExited) 'Perception Studio closed by itself'
Stop-Process -Id $studio.Id
Wait-Process -Id $studio.Id -ErrorAction SilentlyContinue

$song = "$songs/$project".Replace('\', '/')
Assert (-not (Get-ChildItem $app, $songs -Recurse -Filter "*$([IO.Path]::GetExtension($project))" -ErrorAction SilentlyContinue)) 'The app came with or made a song nobody asked for'
[void] (New-Item -ItemType Directory -Force $songs)
Copy-Item "$PSScriptRoot/../../src/studio/tracks/$project" $song
$out = "$songs/render check".Replace('\', '/')
[void] (New-Item -ItemType Directory -Force $out)
$render = Start-Process "$app\daw.exe" "`"$song`" `"$out`"" -Wait -PassThru -RedirectStandardError "$out/err.txt" -RedirectStandardOutput "$out/out.txt"
Assert ($render.ExitCode -eq 0) "The song did not render: $(Get-Content "$out/err.txt", "$out/out.txt" -Raw)"
$wav = Get-Item "$out/song.wav"
# Ten seconds of 48 kHz stereo floats is 3.84 MB: a longer file was joined from parts.
Assert ($wav.Length -gt 4MB) "The rendered song is only $($wav.Length) bytes"
Remove-Item $out -Recurse

# An update goes over an app whose daw.exe still runs.
$held = Start-Process "$app\daw.exe" "watch `"$song`"" -PassThru
Start-Sleep -Milliseconds 250
$again = Start-Process $Setup '/S' -Wait -PassThru
Assert ($again.ExitCode -eq 0) "Installing over the installed app exited $($again.ExitCode)"
Assert $held.HasExited 'Installing over the installed app left its daw.exe running'

[void] (Start-Process "$app\Uninstall.exe" "/S _?=$app" -Wait -PassThru)
Assert (-not (Test-Path $link)) 'Uninstalling left the Start menu entry'
Assert (-not (Test-Path $entry)) 'Windows still lists the app as installed'
$left = Get-ChildItem $app -Recurse -File -ErrorAction SilentlyContinue | Where-Object Name -ne 'Uninstall.exe'
Assert (-not $left) "Uninstalling left files behind: $($left.Name -join ', ')"
Assert (Test-Path $song) "Uninstalling removed the user's song"
"windows-check: $Setup ok, $($colours.Count) colours, $($wav.Length) byte song"
