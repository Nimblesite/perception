#!/usr/bin/env bash
# [DAW-MACOS-INSTALL] Prints Perception Studio.app's launcher, which run.sh puts in Contents/MacOS. The launcher finds
# everything beside itself, so the bundle runs wherever it is copied. The first launch copies the example project into
# Application Support; later launches keep the user's edits to it. `--song <project>` opens another project. The host's
# OSPREY_NATIVE_* window settings are run.sh's, fixed into the launcher.
set -euo pipefail
project="codex-version.$(bash "$(dirname "$0")/../../scripts/project-extension.sh")"
cat <<LAUNCHER
#!/usr/bin/env bash
set -euo pipefail
export OSPREY_NATIVE_TITLE="$OSPREY_NATIVE_TITLE" OSPREY_NATIVE_WINDOW="$OSPREY_NATIVE_WINDOW" OSPREY_NATIVE_APPEARANCE="$OSPREY_NATIVE_APPEARANCE"
# [SYNTH-GPU-RULES] Enable GPU synthesis/analysis by default while preserving explicit OSPREY_GPU overrides.
export OSPREY_GPU="\${OSPREY_GPU:-auto}"
macos=\$(cd "\$(dirname "\$0")" && pwd)
resources=\$(cd "\$macos/../Resources" && pwd)
export PERCEPTION_ADAPTERS="\$resources/models"
support="\$HOME/Library/Application Support/Perception Studio"
song="\$support/$project"
mkdir -p "\$support"
[ -e "\$song" ] || cp "\$resources/$project" "\$song"
# [DAW-PROJECT] Finder starts in /. Example patches reference samples from the checkout root.
if [[ \${1:-} == --song && \${2:-} == /*/src/studio/tracks/* ]]; then
    cd "\${2%/src/studio/tracks/*}"
fi
exec "\$macos/ferroui-osprey-native" "\$@" --song "\$song" --renderer "\$macos/daw" --vst-worker "\$macos/osprey-vst-worker" \\
    --note-player "\$resources/notes/note-player.sh" \\
    --singer "\$resources/models/singing/sing.sh" --ear "\$resources/models/speech/listen.sh" \\
    --machine "\$resources/signal_flow.machine.json" --window "$OSPREY_NATIVE_WINDOW"
LAUNCHER
