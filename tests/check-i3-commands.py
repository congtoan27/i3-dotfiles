#!/usr/bin/env python3
"""Kiểm tra mọi lệnh i3 trong cấu hình bằng i3 đang chạy (i3 -C không kiểm tra phần lệnh).

    check-i3-commands.py SOCKET CONFIG KEYS_SH

Gửi từng lệnh qua i3-msg tới i3 có socket SOCKET và chỉ báo lỗi cú pháp (parse_error),
không tính lỗi kiểu "không có cửa sổ nào" vì i3 thử chưa mở cửa sổ nào.
Lấy lệnh từ: bindsym (cả trong mode), for_window, và cột lệnh trong keys.sh (Win+F1).
Bỏ qua lệnh exec (chạy chương trình) và exit / restart / reload (làm i3 thử dừng).
"""
import json
import re
import subprocess
import sys

SKIP = re.compile(r"^(exec(_always)?\b|exit\b|restart\b|reload\b)")


def expand(text, variables):
    # i3 thay biến dài trước để $mod không ăn mất $mode…
    for name in sorted(variables, key=len, reverse=True):
        text = text.replace(name, variables[name])
    return text


def config_commands(path):
    variables, out = {}, []
    for no, raw in enumerate(open(path, encoding="utf-8"), 1):
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        m = re.match(r"set\s+(\$\S+)\s+(.*)$", line)
        if m:
            variables[m.group(1)] = m.group(2)
            continue
        line = expand(line, variables)
        m = re.match(r"bindsym\s+(?:--\S+\s+)*\S+\s+(.*)$", line)
        if m:
            out.append((f"{path}:{no}", m.group(1)))
            continue
        m = re.match(r"for_window\s+(\[.*?\])\s+(.*)$", line)
        if m:
            # tiêu chí không khớp cửa sổ nào: chỉ kiểm tra cú pháp
            out.append((f"{path}:{no}", '[title="^__i3_dotfiles_test__$"] ' + m.group(2)))
    return out


def keys_commands(path):
    out = []
    for no, raw in enumerate(open(path, encoding="utf-8"), 1):
        m = re.match(r'\s*"([^"|]*)\|([^"|]*)\|(.*)"\s*$', raw)
        if m and m.group(1) != "--" and m.group(3):
            out.append((f"{path}:{no}", m.group(3)))
    return out


def main():
    sock, config, keys = sys.argv[1:4]
    commands = config_commands(config) + keys_commands(keys)
    checked = bad = 0
    for where, cmd in commands:
        if SKIP.match(cmd):
            continue
        res = subprocess.run(["i3-msg", "-s", sock, cmd], capture_output=True, text=True)
        try:
            replies = json.loads(res.stdout)
        except json.JSONDecodeError:
            replies = [{"parse_error": True, "error": (res.stdout + res.stderr).strip()}]
        checked += 1
        for r in replies:
            if r.get("parse_error"):
                bad += 1
                print(f"LỖI {where}: {cmd}\n     {r.get('error', '')}")
        subprocess.run(["i3-msg", "-s", sock, "mode default"], capture_output=True)
    print(f"Đã kiểm tra {checked} lệnh, {bad} lỗi cú pháp.")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
