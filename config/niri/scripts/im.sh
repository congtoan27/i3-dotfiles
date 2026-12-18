#!/bin/sh
case "$(fcitx5-remote 2>/dev/null)" in
  2) echo VI ;;
  1) echo EN ;;
  *) echo "" ;;
esac
