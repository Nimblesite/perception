#!/bin/sh
# [PROMPT-VOICE-LISTENER] Studio's speech to text: `--ear <this file>`. Any program that speaks listen.py's lines can take its place.
#   SPEECH_HOME    folder holding model/ (a sherpa-onnx streaming transducer) and python/ (its packages); setup.sh fills it
#   SPEECH_DEVICE  microphone to use, by name or number; the system's own by default
here=$(cd "$(dirname "$0")" && pwd)
home=${SPEECH_HOME:-$HOME/.perception-studio/speech}
[ -x "$home/python/bin/python3" ] || { echo '{"event": "fault", "why": "Speech to text is not set up. Run src/toolchain/models/speech/setup.sh once."}'; exit 0; }
exec "$home/python/bin/python3" "$here/listen.py" "$home/model" ${SPEECH_DEVICE:+--device "$SPEECH_DEVICE"}
