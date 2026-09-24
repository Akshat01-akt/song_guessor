#!/usr/bin/env bash
# Keeps `adb reverse tcp:8000 tcp:8000` in place for every USB-connected
# Android device, so the app's 127.0.0.1:8000 keeps reaching the local
# backend (see ApiConstants.baseUrl). The forward is dropped whenever the
# phone reconnects or adb restarts, and the app then shows "You're offline".
#
# Run once per work session and leave it going:
#   tool/adb_reverse_watch.sh
set -u
PORT="${1:-8000}"

while true; do
  for serial in $(adb devices | awk 'NR > 1 && $2 == "device" { print $1 }'); do
    if ! adb -s "$serial" reverse --list 2>/dev/null | grep -q "tcp:$PORT tcp:$PORT"; then
      if adb -s "$serial" reverse "tcp:$PORT" "tcp:$PORT" >/dev/null 2>&1; then
        echo "$(date '+%H:%M:%S') restored tcp:$PORT forward on $serial"
      fi
    fi
  done
  sleep 3
done
