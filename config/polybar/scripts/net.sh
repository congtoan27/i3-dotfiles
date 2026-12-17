#!/bin/sh
# Mạng: icon wifi, icon dây mạng, hoặc "offline". Bấm để xem chi tiết (nmtui).
state=$(LC_ALL=C nmcli -t -f TYPE,STATE device 2>/dev/null)
if printf '%s\n' "$state" | grep -q '^wifi:connected$'; then
  echo "%{F#80858c}%{T2}%{T-}%{F-}"
elif printf '%s\n' "$state" | grep -q '^ethernet:connected$'; then
  echo "%{F#80858c}%{T2}%{T-}%{F-}"
else
  echo "%{F#d47a6a}%{T2}%{T-} offline%{F-}"
fi
