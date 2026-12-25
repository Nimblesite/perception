#!/usr/bin/env bash
# [PROMPT-AGENT-SCRIPTED] The scripted ACP agent on a WebSocket on this machine only:
#   bash src/studio/agent/serve.sh [port] [script.json]
# Studio connects with: --agent ws://127.0.0.1:<port>/acp --agent-token <the file it prints>
# Needs websocat. A browser always sends an Origin header, and any connection that has one is refused, as is one without the token.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../.." && pwd)
port=${1:-8765}
script=${2:-$here/script.json}
mkdir -p "$root/target/agent"
"${OSPREY_BIN:-$(bash "$root/scripts/osprey-compiler.sh")}" build "$here" --quiet -o "$root/target/agent/scripted-agent"
umask 077
token="$root/target/agent/token"
head -c 24 /dev/urandom | base64 | tr -d '\n' > "$token"
STUDIO_AGENT_TOKEN="Basic $(base64 < "$token" | tr -d '\n')"
export STUDIO_AGENT_TOKEN STUDIO_AGENT="$root/target/agent/scripted-agent" STUDIO_SCRIPT="$script"
echo "agent: ws://127.0.0.1:$port/acp  token: $token"
# The inner shell expands these, once a connection has set them.
# shellcheck disable=SC2016
exec "${WEBSOCAT:-websocat}" --set-environment --text --exit-on-eof -B 8388608 --restrict-uri /acp --header-to-env=Origin --header-to-env=Authorization \
  "ws-l:127.0.0.1:$port" 'sh-c:[ -z "${H_Origin:-}${H_ORIGIN:-}" ] && [ "${H_Authorization:-${H_AUTHORIZATION:-}}" = "$STUDIO_AGENT_TOKEN" ] && exec "$STUDIO_AGENT" "$STUDIO_SCRIPT"'
