#!/bin/sh
# VI khi Fcitx5 đang gõ tiếng Việt, EN khi gõ tiếng Anh.
# Fcitx5 nhớ trạng thái riêng cho từng cửa sổ nên đọc lại liên tục.
exec 2>/dev/null
prev=x
while :; do
  case "$(fcitx5-remote)" in
    2) cur='%{F#d6d6d6}VI%{F-}' ;;
    1) cur='%{F#80858c}EN%{F-}' ;;
    *) cur='' ;;
  esac
  if [ "$cur" != "$prev" ]; then
    echo "$cur"
    prev=$cur
  fi
  sleep 0.4
done
