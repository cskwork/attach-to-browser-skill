#!/usr/bin/env bash
# launch-debug-chrome.sh — bring up (or reuse) a Chrome/Edge remote-debugging
# endpoint on a usable port, then print its webSocketDebuggerUrl. macOS + Linux.
#
# Why: Chrome allows ONE instance per --user-data-dir. Relaunching over a live
# debug profile silently ignores a new --remote-debugging-port, and a port held
# by a foreign process makes the launch fail quietly. This resolves the port
# deterministically: REUSE if our profile is already serving CDP, else bind a
# verified-free port (scanning upward for the auto case). A user-pinned port is
# never moved silently — if it is taken by a non-CDP process, we error out.
#
# Usage:
#   launch-debug-chrome.sh                 # auto port from 9333, default profile
#   launch-debug-chrome.sh -p 9500         # pin port 9500 (error if foreign-held)
#   launch-debug-chrome.sh -s work         # also attach a playwright-cli session "work"
#   launch-debug-chrome.sh -b msedge       # Microsoft Edge instead of Chrome
#   launch-debug-chrome.sh -d ~/my-profile # custom user-data-dir
#
# Env equivalents: DEBUG_PORT (counts as pinned), DEBUG_PROFILE, DEBUG_BROWSER, PW_SESSION
set -euo pipefail

PORT="${DEBUG_PORT:-9333}"
PROFILE="${DEBUG_PROFILE:-$HOME/.chrome-debug-profile}"
BROWSER="${DEBUG_BROWSER:-chrome}"
SESSION="${PW_SESSION:-}"
PINNED=0
if [ -n "${DEBUG_PORT:-}" ]; then PINNED=1; fi

while getopts "p:d:b:s:h" opt; do
  case "$opt" in
    p) PORT="$OPTARG"; PINNED=1 ;;
    d) PROFILE="$OPTARG" ;;
    b) BROWSER="$OPTARG" ;;
    s) SESSION="$OPTARG" ;;
    h) sed -n '2,19p' "$0"; exit 0 ;;
    *) echo "usage: $0 [-p port] [-d profile] [-b chrome|msedge] [-s session]" >&2; exit 2 ;;
  esac
done

case "$BROWSER" in
  chrome) APP="Google Chrome"; LINUX_BINS="google-chrome google-chrome-stable chromium chromium-browser" ;;
  msedge) APP="Microsoft Edge"; LINUX_BINS="microsoft-edge microsoft-edge-stable" ;;
  *)      APP="$BROWSER"; LINUX_BINS="$BROWSER" ;;
esac

port_in_use() { lsof -nP -iTCP:"$1" -sTCP:LISTEN -t >/dev/null 2>&1; }

cdp_ws() {
  curl -s -m2 "http://127.0.0.1:$1/json/version" 2>/dev/null \
    | sed -n 's/.*"webSocketDebuggerUrl": *"\([^"]*\)".*/\1/p'
}

# Port this profile is currently debugging on, per line 1 of its DevToolsActivePort
# file. Chrome runs ONE instance per profile, so if it is already up elsewhere we
# must reuse that port rather than fail. The file can be stale, so callers verify
# the port with cdp_ws before trusting it.
profile_active_port() {
  local f="$PROFILE/DevToolsActivePort"
  if [ -f "$f" ]; then sed -n '1p' "$f"; fi
}

launch_browser() {
  local port="$1"
  case "$(uname -s)" in
    Darwin)
      # open -na is launchd-owned, so the browser survives this shell.
      open -na "$APP" --args \
        --remote-debugging-port="$port" "--remote-allow-origins=*" \
        --user-data-dir="$PROFILE" --no-first-run
      ;;
    Linux)
      local bin=""
      for b in $LINUX_BINS; do
        if command -v "$b" >/dev/null 2>&1; then bin="$b"; break; fi
      done
      if [ -z "$bin" ]; then
        echo "error: no browser binary found (tried: $LINUX_BINS)" >&2
        echo "       install one or pass its name with -b <binary>." >&2
        exit 1
      fi
      # setsid detaches from this shell so the browser is not reaped on return.
      if command -v setsid >/dev/null 2>&1; then
        setsid "$bin" --remote-debugging-port="$port" "--remote-allow-origins=*" \
          --user-data-dir="$PROFILE" --no-first-run >/dev/null 2>&1 < /dev/null &
      else
        nohup "$bin" --remote-debugging-port="$port" "--remote-allow-origins=*" \
          --user-data-dir="$PROFILE" --no-first-run >/dev/null 2>&1 < /dev/null &
      fi
      ;;
    *)
      echo "error: unsupported OS '$(uname -s)'. On Windows use launch-debug-chrome.ps1." >&2
      exit 1
      ;;
  esac
}

# 1) Reuse: is our debug endpoint already serving CDP on the chosen port?
WS="$(cdp_ws "$PORT" || true)"
if [ -n "$WS" ]; then
  echo "reuse: CDP already up on port $PORT" >&2
else
  # 2) Chosen port held by a foreign (non-CDP) process?
  if port_in_use "$PORT"; then
    if [ "$PINNED" -eq 1 ]; then
      echo "error: port $PORT is held by another process and is not a CDP endpoint." >&2
      echo "       pick a different port (-p) or free it: lsof -nP -iTCP:$PORT -sTCP:LISTEN" >&2
      exit 1
    fi
    # auto mode: scan upward for our CDP (reuse) or a free port (launch)
    base="$PORT"
    found=""
    for _ in $(seq 1 20); do
      PORT=$((PORT + 1))
      WS="$(cdp_ws "$PORT" || true)"
      if [ -n "$WS" ]; then found="reuse"; break; fi
      if ! port_in_use "$PORT"; then found="free"; break; fi
    done
    if [ "$found" = "reuse" ]; then
      echo "reuse: CDP already up on port $PORT" >&2
    elif [ "$found" = "free" ]; then
      echo "note: port $base busy; falling back to free port $PORT" >&2
    else
      echo "error: no free port found in $((base + 1))..$PORT" >&2
      exit 1
    fi
  fi

  # 3) Launch on the resolved free port, then wait for the endpoint (~10s).
  if [ -z "$WS" ]; then
    launch_browser "$PORT"
    for _ in $(seq 1 20); do
      WS="$(cdp_ws "$PORT" || true)"
      if [ -n "$WS" ]; then break; fi
      sleep 0.5
    done
    # The launch can be a no-op if this profile is ALREADY running on another
    # port (Chrome forwards to the live instance and ignores --remote-debugging-port).
    # In that case, recover by reusing the profile's actual debugging port.
    if [ -z "$WS" ]; then
      ap="$(profile_active_port || true)"
      if [ -n "$ap" ]; then
        aws="$(cdp_ws "$ap" || true)"
        if [ -n "$aws" ]; then
          PORT="$ap"; WS="$aws"
          echo "note: profile already running on port $ap; reusing it" >&2
        fi
      fi
    fi
    if [ -z "$WS" ]; then
      echo "error: CDP did not come up on port $PORT within ~10s." >&2
      echo "       (Is the profile '$PROFILE' already running? Close it, or attach to its active port.)" >&2
      exit 1
    fi
  fi
fi

printf 'PORT=%s\nWS=%s\n' "$PORT" "$WS"
if [ -n "$SESSION" ]; then
  playwright-cli attach --cdp="$WS" -s="$SESSION"
  echo "attached playwright-cli session '$SESSION' on port $PORT" >&2
else
  echo "next: playwright-cli attach --cdp=\"$WS\" -s=<name>" >&2
fi
