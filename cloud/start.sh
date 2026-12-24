#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export CCAPP_HOME="${CCAPP_HOME:-$HOME/.cccodroid}"
export CCAPP_RUNTIME="${CCAPP_RUNTIME:-$CCAPP_HOME/runtime}"
export CCAPP_WORKSPACE="${CCAPP_WORKSPACE:-$HOME/cccodroid-workspace}"
export CCAPP_TOKEN_FILE="${CCAPP_TOKEN_FILE:-$CCAPP_HOME/.gateway-token}"
export CCAPP_PORT="${CCAPP_PORT:-8790}"
export CCAPP_WEB_PORT="${CCAPP_WEB_PORT:-8080}"
export CCAPP_NATIVE_CLAUDE=1
export CCAPP_NO_BRIDGE=1
export CCAPP_CLAUDE="${CCAPP_CLAUDE:-$(command -v claude || true)}"

if [[ -z "$CCAPP_CLAUDE" ]]; then
  echo "Claude Code CLI no está instalado. Instalando el paquete oficial..."
  npm install --global @anthropic-ai/claude-code
  export CCAPP_CLAUDE="$(command -v claude)"
fi

mkdir -p "$CCAPP_HOME" "$CCAPP_RUNTIME/bin" "$CCAPP_RUNTIME/glibc/lib" "$CCAPP_WORKSPACE"
chmod 700 "$CCAPP_HOME"

stop_old() {
  local file="$1"
  if [[ -f "$file" ]]; then
    local pid
    pid="$(cat "$file" 2>/dev/null || true)"
    if [[ "$pid" =~ ^[0-9]+$ ]] && kill -0 "$pid" 2>/dev/null; then kill "$pid" 2>/dev/null || true; fi
    rm -f "$file"
  fi
}
stop_old "$CCAPP_HOME/gateway.pid"
stop_old "$CCAPP_HOME/proxy.pid"

cd "$ROOT"
nohup env \
  CCAPP_HOME="$CCAPP_HOME" CCAPP_RUNTIME="$CCAPP_RUNTIME" \
  CCAPP_WORKSPACE="$CCAPP_WORKSPACE" CCAPP_TOKEN_FILE="$CCAPP_TOKEN_FILE" \
  CCAPP_PORT="$CCAPP_PORT" CCAPP_NATIVE_CLAUDE=1 CCAPP_NO_BRIDGE=1 \
  CCAPP_CLAUDE="$CCAPP_CLAUDE" \
  node gateway/server.mjs "$CCAPP_PORT" \
  > "$CCAPP_HOME/gateway-cloud.log" 2>&1 &
echo $! > "$CCAPP_HOME/gateway.pid"

for _ in $(seq 1 40); do
  [[ -s "$CCAPP_TOKEN_FILE" ]] && break
  sleep 0.5
done
if [[ ! -s "$CCAPP_TOKEN_FILE" ]]; then
  echo "No se pudo iniciar el gateway. Revisa $CCAPP_HOME/gateway-cloud.log"
  exit 1
fi

nohup env \
  CCAPP_HOME="$CCAPP_HOME" CCAPP_TOKEN_FILE="$CCAPP_TOKEN_FILE" \
  CCAPP_PORT="$CCAPP_PORT" CCAPP_WEB_PORT="$CCAPP_WEB_PORT" \
  node cloud/web-proxy.mjs \
  > "$CCAPP_HOME/proxy-cloud.log" 2>&1 &
echo $! > "$CCAPP_HOME/proxy.pid"

echo "CCCodroid cloud iniciado. Abre el puerto privado $CCAPP_WEB_PORT en la pestaña Ports."
echo "Gateway log: $CCAPP_HOME/gateway-cloud.log"
echo "Proxy log:   $CCAPP_HOME/proxy-cloud.log"
