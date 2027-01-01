@echo off
rem [DAW-WINDOWS-INSTALL] Opens the installed Perception Studio, as launcher.sh does on macOS: everything it runs is beside
rem this file, and the first launch copies the example song to the user's own folder, where later launches keep the edits.
setlocal
set "here=%~dp0"
rem windows.sh writes the project extension here.
set "project=codex-version.@extension@"
set "mine=%LOCALAPPDATA%\Perception Studio Songs"
if not exist "%mine%" mkdir "%mine%"
if not exist "%mine%\%project%" copy "%here%%project%" "%mine%\" >nul
rem Studio reads paths with forward slashes.
set "mine=%mine:\=/%"
set "app=%here:\=/%"
set "OSPREY_NATIVE_TITLE=Perception Studio"
set "OSPREY_NATIVE_WINDOW=1152x756"
set "OSPREY_NATIVE_APPEARANCE=dark"
rem [SYNTH-GPU-RULES] Enable GPU synthesis/analysis by default while preserving explicit OSPREY_GPU overrides.
if not defined OSPREY_GPU set "OSPREY_GPU=auto"
start "" "%here%Perception Studio.exe" %* --song "%mine%/%project%" --renderer "%app%daw.exe" --machine "%app%signal_flow.machine.json" --window 1152x756
