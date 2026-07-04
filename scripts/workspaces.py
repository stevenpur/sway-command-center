#!/usr/bin/env python3
"""Low-latency Sway workspace list for eww.

Holds two persistent Sway IPC sockets — one subscribed to workspace events, one
for queries — so each update is a ~1ms socket round-trip instead of spawning a
`swaymsg` subprocess (~50ms) per event. Emits a JSON array on every change:
  [{"num","name","focused","urgent"}, ...]
Pure stdlib; no single-monitor limitation.
"""
import glob
import json
import os
import socket
import struct
import sys

MAGIC = b"i3-ipc"
GET_WORKSPACES = 1
SUBSCRIBE = 2


def sockpath():
    p = os.environ.get("SWAYSOCK")
    if p and os.path.exists(p):
        return p
    hits = glob.glob(f"/run/user/{os.getuid()}/sway-ipc.*.sock")
    return hits[0] if hits else None


def connect(path):
    s = socket.socket(socket.AF_UNIX)
    s.connect(path)
    return s


def send(s, msg_type, payload=b""):
    s.sendall(MAGIC + struct.pack("=II", len(payload), msg_type) + payload)


def recvn(s, n):
    buf = b""
    while len(buf) < n:
        chunk = s.recv(n - len(buf))
        if not chunk:
            raise EOFError("sway IPC closed")
        buf += chunk
    return buf


def recv_msg(s):
    header = recvn(s, 14)          # 6-byte magic + u32 length + u32 type
    length, mtype = struct.unpack("=II", header[6:14])
    return mtype, recvn(s, length)


def workspaces(query_sock):
    send(query_sock, GET_WORKSPACES)
    _, data = recv_msg(query_sock)
    ws = json.loads(data)
    return json.dumps([
        {"num": w["num"], "name": w["name"],
         "focused": w["focused"], "urgent": w["urgent"]}
        for w in ws
    ])


def main():
    path = sockpath()
    if not path:
        print("[]", flush=True)
        return
    q = connect(path)                        # query socket (request/reply only)
    ev = connect(path)                       # event socket (subscription only)
    print(workspaces(q), flush=True)         # initial state
    send(ev, SUBSCRIBE, b'["workspace"]')
    recv_msg(ev)                             # subscribe acknowledgement
    last = None
    while True:
        recv_msg(ev)                         # a workspace event arrived
        cur = workspaces(q)
        if cur != last:
            print(cur, flush=True)
            last = cur


if __name__ == "__main__":
    try:
        main()
    except (EOFError, OSError) as e:
        # sway restarted / socket gone — exit so eww's deflisten respawns us.
        print(f"workspaces.py: {e}", file=sys.stderr)
        sys.exit(1)
