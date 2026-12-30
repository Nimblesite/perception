#!/bin/sh
# [SINGING-ADAPTER] Sing one line: the events in <events file> become <out.wav>, and the clip's place is printed.
#   sing.sh <model> <events file> <out.wav>
# A refusal is one plain line on standard error, whatever the runtimes say before it.
here=$(cd "$(dirname "$0")" && pwd)
home=${PERCEPTION_MODELS:-$HOME/.cache/perception/models}
python=${SINGING_PYTHON:-$home/singing/env/bin/python}
[ -x "$python" ] || { echo "The singing models are not installed; run src/toolchain/models/singing/install.sh." >&2; exit 1; }
errors=$(mktemp) || exit 1
trap 'rm -f "$errors"' EXIT
export PERCEPTION_MODELS="$home" PYTHONDONTWRITEBYTECODE=1
"$python" "$here/sing.py" --model "$1" --out "$3" < "$2" 2> "$errors" && exit 0
why=$(tail -n 1 "$errors")
echo "${why:-The singing model stopped.}" >&2
exit 1
