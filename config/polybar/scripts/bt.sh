#!/bin/sh
# Icon Bluetooth: gạch chéo khi tắt, sáng hơn khi đang kết nối thiết bị.
if ! bluetoothctl show 2>/dev/null | grep -q 'Powered: yes'; then
  echo "%{F#5a5e64}%{T2}%{T-}%{F-}"
elif bluetoothctl devices Connected 2>/dev/null | grep -q '^Device'; then
  echo "%{F#d6d6d6}%{T2}%{T-}%{F-}"
else
  echo "%{F#80858c}%{T2}%{T-}%{F-}"
fi
