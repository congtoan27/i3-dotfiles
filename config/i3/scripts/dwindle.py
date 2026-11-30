#!/usr/bin/env python3
"""Chia cửa sổ kiểu Hyprland ("dwindle") cho i3.

Mỗi khi cửa sổ đang chọn thay đổi, script chọn sẵn hướng chia cho cửa sổ mới
tiếp theo theo cạnh dài hơn của cửa sổ đang chọn:
  rộng hơn cao  -> chia ngang: cửa sổ mới nằm bên phải
  cao hơn rộng  -> chia dọc:   cửa sổ mới nằm bên dưới
Mở liên tục nhiều cửa sổ sẽ ra hình xoắn ốc giống Hyprland.

Bỏ qua cửa sổ nổi, toàn màn hình, và nhóm đang ở dạng tab/chồng (Win+W, Win+S).
Không cần thư viện ngoài: nói chuyện trực tiếp với i3 qua socket IPC.
i3 chạy script này bằng exec_always; khi i3 thoát hoặc khởi động lại, script tự dừng.
"""

import json
import os
import signal
import socket
import struct
import subprocess
import sys
import zlib

MAGIC = b"i3-ipc"
HEADER = struct.Struct("=6sII")
RUN_COMMAND, SUBSCRIBE, GET_TREE = 0, 2, 4
EVENT_BIT = 1 << 31
# Các thay đổi không làm đổi vị trí/kích thước cửa sổ thì bỏ qua
IGNORED_CHANGES = {"title", "mark", "urgent"}


class Connection:
    def __init__(self, path):
        self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.sock.connect(path)

    def send(self, msg_type, payload=""):
        data = payload.encode()
        self.sock.sendall(HEADER.pack(MAGIC, len(data), msg_type) + data)

    def receive(self):
        _, length, msg_type = HEADER.unpack(self._read(HEADER.size))
        return msg_type, json.loads(self._read(length))

    def request(self, msg_type, payload=""):
        self.send(msg_type, payload)
        return self.receive()[1]

    def _read(self, n):
        buf = b""
        while len(buf) < n:
            chunk = self.sock.recv(n - len(buf))
            if not chunk:
                raise EOFError("i3 đã đóng kết nối")
            buf += chunk
        return buf


def socket_path():
    path = os.environ.get("I3SOCK")
    if path:
        return path
    return subprocess.run(
        ["i3", "--get-socketpath"], capture_output=True, text=True, check=True
    ).stdout.strip()


def replace_old_instance(path):
    """Chỉ giữ một bản chạy cho mỗi phiên i3 (exec_always chạy lại khi Win+Shift+R)."""
    runtime = os.environ.get("XDG_RUNTIME_DIR", "/tmp")
    pidfile = os.path.join(runtime, "i3-dwindle-%08x.pid" % zlib.crc32(path.encode()))
    try:
        with open(pidfile) as f:
            old = int(f.read().strip())
        with open("/proc/%d/cmdline" % old, "rb") as f:
            if b"dwindle.py" in f.read() and old != os.getpid():
                os.kill(old, signal.SIGTERM)
    except (OSError, ValueError):
        pass
    with open(pidfile, "w") as f:
        f.write(str(os.getpid()))


def find_focused(node, parent=None):
    """Trả về (cửa sổ đang chọn, container cha của nó)."""
    if node.get("focused"):
        return node, parent
    for child in node.get("nodes", []) + node.get("floating_nodes", []):
        found = find_focused(child, node)
        if found[0] is not None:
            return found
    return None, None


def update_split(cmd):
    con, parent = find_focused(cmd.request(GET_TREE))
    if con is None or parent is None or con.get("type") != "con":
        return
    if con.get("floating", "").endswith("_on") or parent.get("type") == "floating_con":
        return
    if con.get("fullscreen_mode", 0) != 0:
        return
    if parent.get("layout") in ("stacked", "tabbed"):
        return
    rect = con["rect"]
    wanted = "splitv" if rect["height"] > rect["width"] else "splith"
    if parent.get("layout") != wanted:
        direction = "vertical" if wanted == "splitv" else "horizontal"
        cmd.request(RUN_COMMAND, "[con_id=%d] split %s" % (con["id"], direction))


def main():
    path = socket_path()
    replace_old_instance(path)
    events = Connection(path)
    cmd = Connection(path)
    events.request(SUBSCRIBE, json.dumps(["window"]))
    update_split(cmd)
    while True:
        msg_type, event = events.receive()
        if msg_type & EVENT_BIT and event.get("change") not in IGNORED_CHANGES:
            update_split(cmd)


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    try:
        main()
    except (EOFError, ConnectionError, KeyboardInterrupt):
        sys.exit(0)
