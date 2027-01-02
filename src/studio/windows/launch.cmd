@echo off
rem [DAW-WINDOWS-INSTALL] Opens the installed Perception Studio, as launcher.sh does on macOS: everything it runs is beside
rem this file. It opens no song of its own [DAW-PROJECT-START]; --song opens one.
setlocal
set "here=%~dp0"
rem Studio reads paths with forward slashes.
set "app=%here:\=/%"
set "OSPREY_NATIVE_TITLE=Perception Studio"
set "OSPREY_NATIVE_WINDOW=1152x756"
set "OSPREY_NATIVE_APPEARANCE=dark"
rem [SYNTH-GPU-RULES] Enable GPU synthesis/analysis by default while preserving explicit OSPREY_GPU overrides.
if not defined OSPREY_GPU set "OSPREY_GPU=auto"
start "" "%here%Perception Studio.exe" %* --timeline --renderer "%app%daw.exe" --machine "%app%signal_flow.machine.json" --window 1152x756
