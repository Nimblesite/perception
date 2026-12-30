#!/usr/bin/env bash
# [DAW-MACOS-INSTALL] Prints Perception Studio.app's launcher, which run.sh puts in Contents/MacOS. The launcher finds
# everything beside itself, so the bundle runs wherever it is copied. The first launch copies the example project into
# Application Support; later launches keep the user's edits to it. `--song <project>` opens another project. The host's
# OSPREY_NATIVE_* window settings are run.sh's, fixed into the launcher.
set -euo pipefail
cat <<LAUNCHER
#!/usr/bin/env bash
set -euo pipefail
export OSPREY_NATIVE_TITLE="$OSPREY_NATIVE_TITLE" OSPREY_NATIVE_WINDOW="$OSPREY_NATIVE_WINDOW" OSPREY_NATIVE_APPEARANCE="$OSPREY_NATIVE_APPEARANCE"
macos=\$(cd "\$(dirname "\$0")" && pwd)
resources=\$(cd "\$macos/../Resources" && pwd)
export PERCEPTION_ADAPTERS="\$resources/models"
support="\$HOME/Library/Application Support/Perception Studio"
song="\$support/codex-version.json"
mkdir -p "\$support"
[ -e "\$song" ] || cp "\$resources/codex-version.json" "\$song"
exec "\$macos/ferroui-osprey-native" "\$@" --song "\$song" --renderer "\$macos/daw" --vst-worker "\$macos/osprey-vst-worker" \\
    --note-player "\$resources/notes/note-player.sh" \\
    --singer "\$resources/models/singing/sing.sh" --ear "\$resources/models/speech/listen.sh" \\
    --machine "\$resources/signal_flow.machine.json" --window "$OSPREY_NATIVE_WINDOW"
LAUNCHER
