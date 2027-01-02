# [RELEASE-INSTALLERS] [STUDIO-VST] Installs Perception Modular's setup program, loads the installed plug-in as a DAW does, with nothing but
# Windows on the PATH, and uninstalls it without touching another maker's plug-in.
# Usage: vst3-windows-check.ps1 <setup.exe>
param([Parameter(Mandatory)] [string] $Setup)
$ErrorActionPreference = 'Stop'
function Assert($Holds, $Otherwise) { if (-not $Holds) { throw $Otherwise } }

$folder = Join-Path $env:CommonProgramFiles 'VST3'
$bundle = Join-Path $folder 'Perception Modular.vst3'
$library = Join-Path $bundle 'Contents\x86_64-win\Perception Modular.vst3'
$entry = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Perception Modular'
$other = Join-Path $folder 'Another maker.vst3'
[void] (New-Item -ItemType Directory -Force $folder)
Set-Content $other 'not ours'
$env:PATH = "$env:SystemRoot\System32;$env:SystemRoot;$env:SystemRoot\System32\WindowsPowerShell\v1.0"

$ran = Start-Process $Setup '/S' -Wait -PassThru
Assert ($ran.ExitCode -eq 0) "The installer exited $($ran.ExitCode)"
Assert (Test-Path $library) "The installer put no plug-in in $library"
Assert ((Get-ItemProperty $entry).DisplayVersion) 'Windows does not list the plug-in as installed'

# Loaded in a process of its own, so a crash fails this check and the file is free again afterwards.
$load = @'
Add-Type 'using System; using System.Runtime.InteropServices; public static class Dll {
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] public static extern IntPtr LoadLibrary(string name);
  [DllImport("kernel32.dll", CharSet = CharSet.Ansi, SetLastError = true)] public static extern IntPtr GetProcAddress(IntPtr library, string name);
  [UnmanagedFunctionPointer(CallingConvention.StdCall)] public delegate IntPtr Factory();
  [UnmanagedFunctionPointer(CallingConvention.StdCall)] [return: MarshalAs(UnmanagedType.I1)] public delegate bool Entry();
  public static T Call<T>(IntPtr at) { return Marshal.GetDelegateForFunctionPointer<T>(at); } }'
$at = [Dll]::LoadLibrary($args[0])
if ($at -eq [IntPtr]::Zero) { [Console]::Error.WriteLine("Windows cannot load it: error $([Runtime.InteropServices.Marshal]::GetLastWin32Error())"); exit 3 }
$init = [Dll]::GetProcAddress($at, 'InitDll')
if ($init -ne [IntPtr]::Zero -and -not [Dll]::Call[Dll+Entry]($init).Invoke()) { [Console]::Error.WriteLine('InitDll refused'); exit 4 }
$factory = [Dll]::GetProcAddress($at, 'GetPluginFactory')
if ($factory -eq [IntPtr]::Zero) { [Console]::Error.WriteLine('It exports no GetPluginFactory'); exit 5 }
if ([Dll]::Call[Dll+Factory]($factory).Invoke() -eq [IntPtr]::Zero) { [Console]::Error.WriteLine('Its factory is null'); exit 6 }
'@
$script = Join-Path $env:TEMP 'load-vst3.ps1'
$why = Join-Path $env:TEMP 'load-vst3.err'
Set-Content $script $load
$host64 = Start-Process (Get-Process -Id $PID).Path "-NoProfile -File `"$script`" `"$library`"" -PassThru -RedirectStandardError $why
Assert $host64.WaitForExit(60000) 'Loading the plug-in hangs'
Assert ($host64.ExitCode -eq 0) "The installed plug-in does not load (exit $($host64.ExitCode)): $(Get-Content $why -Raw)"

$again = Start-Process $Setup '/S' -Wait -PassThru
Assert ($again.ExitCode -eq 0) "Installing over the installed plug-in exited $($again.ExitCode)"

$home64 = Join-Path $env:ProgramFiles 'Perception Modular'
$gone = Start-Process "$home64\Uninstall.exe" "/S _?=$home64" -Wait -PassThru
Assert ($gone.ExitCode -eq 0) "The uninstaller exited $($gone.ExitCode)"
Assert (-not (Test-Path $bundle)) 'Uninstalling left the plug-in behind'
Assert (-not (Test-Path $entry)) 'Windows still lists the plug-in as installed'
Assert (Test-Path $other) "Uninstalling removed another maker's plug-in"
Remove-Item $other
"vst3-windows-check: $Setup ok"
