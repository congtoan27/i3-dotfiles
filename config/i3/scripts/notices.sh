#!/bin/bash
# Thông báo nền giống KDE (chạy từ helpers.sh):
#   - sắp đầy ổ đĩa: / hoặc /home còn dưới 1 GB hoặc dùng trên 95%  (kiểm tra mỗi 30 phút)
#   - có bản cập nhật phần mềm (danh sách do apt tự tải mỗi ngày)     (kiểm tra mỗi 6 giờ)
# Mỗi thông báo chỉ nhắc lại sau 24 giờ. Bấm vào thông báo để mở thư mục / trình cập nhật.
state="${XDG_RUNTIME_DIR:-/tmp}/notices"
# Chỉ chạy một bản: bản mới thay bản cũ còn sót
pidfile="${XDG_RUNTIME_DIR:-/tmp}/notices.pid"
old=$(cat "$pidfile" 2>/dev/null)
if [ -n "$old" ] && [ "$old" != $$ ] && grep -q notices "/proc/$old/cmdline" 2>/dev/null; then
  kill "$old"
fi
echo $$ > "$pidfile"
mkdir -p "$state"

# Đã nhắc trong 24 giờ qua chưa? (dùng thời gian sửa của file đánh dấu)
recent() { [ -n "$(find "$state/$1" -mmin -1440 2>/dev/null)" ]; }

check_disk() {
  df -P / /home | awk 'NR > 1 && !seen[$1]++ {print $6, $4, $5}' |
  while read -r mnt avail_kb use; do
    use=${use%\%}
    key="disk$(echo "$mnt" | tr / _)"
    if [ "$avail_kb" -lt 1048576 ] || [ "$use" -ge 95 ]; then
      recent "$key" && continue
      touch "$state/$key"
      free=$(df -h --output=avail "$mnt" | tail -1 | tr -d ' ')
      ( act=$(notify-send -u critical -A open="Show files" \
                "Disk almost full: $mnt" "Only $free free ($use% used)")
        [ "$act" = open ] && "$HOME/.config/i3/scripts/apps.sh" files "$mnt" >/dev/null 2>&1 ) &
    fi
  done
}

check_updates() {
  # Chỉ đếm gói mà "apt upgrade" sẽ cài thật. "apt list --upgradable" đếm cả gói bị giữ lại
  # (vd. bản cập nhật Ubuntu phát hành dần - phased), cài xong thông báo vẫn còn.
  n=$(apt-get -s -o Debug::NoLocking=1 -o APT::Get::Upgrade-Allow-New=true upgrade 2>/dev/null | grep -c '^Inst ')
  [ "$n" -gt 0 ] || return
  # nhắc lại khi số bản cập nhật thay đổi, hoặc sau 24 giờ
  [ "$(cat "$state/updates" 2>/dev/null)" = "$n" ] && recent updates && return
  echo "$n" > "$state/updates"
  ( act=$(notify-send -u normal -A open="Open updates" \
            "$n software update$([ "$n" -gt 1 ] && echo s) available" "Click to install")
    [ "$act" = open ] && "$HOME/.config/i3/scripts/apps.sh" updates >/dev/null 2>&1 ) &
}

sleep 120                # đợi máy khởi động xong
i=0
while :; do
  check_disk
  [ $((i % 12)) -eq 0 ] && check_updates
  i=$((i + 1))
  sleep 1800
done
