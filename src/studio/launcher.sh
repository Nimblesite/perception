#!/usr/bin/env bash
# [DAW-MACOS-INSTALL] Prints Perception Studio.app's launcher, which run.sh puts in Contents/MacOS. The launcher finds
# everything beside itself, so the bundle runs wherever it is copied. The first launch copies the example project into
# Application Support; later launches keep the user's edits to it. `--song <project>` opens another project. The host's
# OSPREY_FERROUI_* settings are run.sh's, fixed into the launcher.
set -euo pipefail
cat <<LAUNCHER
#!/usr/bin/env bash
set -euo pipefail
export OSPREY_FERROUI_APP_NAME="$OSPREY_FERROUI_APP_NAME" OSPREY_FERROUI_TITLE="$OSPREY_FERROUI_TITLE" OSPREY_FERROUI_WINDOW="$OSPREY_FERROUI_WINDOW" OSPREY_FERROUI_LIGHTS="$OSPREY_FERROUI_LIGHTS"
macos=\$(cd "\$(dirname "\$0")" && pwd)
resources=\$(cd "\$macos/../Resources" && pwd)
support="\$HOME/Library/Application Support/Perception Studio"
song="\$support/codex-version.json"
mkdir -p "\$support"
[ -e "\$song" ] || cp "\$resources/codex-version.json" "\$song"
exec "\$macos/ferroui-osprey-native" "\$@" --song "\$song" --renderer "\$macos/daw" --vst-worker "\$macos/osprey-vst-worker" \\
    --machine "\$resources/signal_flow.machine.json"
LAUNCHER
