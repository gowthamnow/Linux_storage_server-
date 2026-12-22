#!/usr/bin/env python3
"""Minimal TFTP read-only server (RFC 1350 + blksize) for Barebox flashing."""
import os
import socket
import struct
import sys
import threading

ROOT = sys.argv[1] if len(sys.argv) > 1 else r"D:\ruggedboard-os\images"
BIND = sys.argv[2] if len(sys.argv) > 2 else "169.254.61.50"
PORT = 69


def send_file(client_addr, filename, opts):
    fpath = os.path.join(ROOT, os.path.basename(filename))
    if not os.path.isfile(fpath):
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.sendto(struct.pack("!HH", 5, 1) + b"File not found\x00", client_addr)
        s.close()
        print(f"TFTP 404: {filename}", flush=True)
        return

    fsize = os.path.getsize(fpath)
    blksize = int(opts.get("blksize", 512))
    print(f"TFTP SEND {fpath} ({fsize} bytes, blksize={blksize}) -> {client_addr}", flush=True)

    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.settimeout(3.0)
    try:
        # Negotiate OACK if options requested
        if opts:
            oack = struct.pack("!H", 6)
            if "blksize" in opts:
                oack += b"blksize\x00" + str(blksize).encode() + b"\x00"
            if "tsize" in opts:
                oack += b"tsize\x00" + str(fsize).encode() + b"\x00"
            for _ in range(5):
                s.sendto(oack, client_addr)
                try:
                    pkt, _ = s.recvfrom(1500)
                    op, blk = struct.unpack("!HH", pkt[:4])
                    if op == 4 and blk == 0:
                        break
                except socket.timeout:
                    continue

        with open(fpath, "rb") as f:
            block = 1
            while True:
                data = f.read(blksize)
                pkt = struct.pack("!HH", 3, block & 0xFFFF) + data
                acked = False
                for _ in range(6):
                    s.sendto(pkt, client_addr)
                    try:
                        resp, _ = s.recvfrom(1500)
                        op, rblk = struct.unpack("!HH", resp[:4])
                        if op == 4 and rblk == (block & 0xFFFF):
                            acked = True
                            break
                    except socket.timeout:
                        continue
                if not acked:
                    print(f"TFTP TIMEOUT at block {block}", flush=True)
                    return
                if len(data) < blksize:
                    print(f"TFTP DONE ({block} blocks, {fsize} bytes)", flush=True)
                    return
                block += 1
    finally:
        s.close()


def main():
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.bind((BIND, PORT))
    print(f"TFTP listening on {BIND}:{PORT} serving {ROOT}", flush=True)
    while True:
        data, addr = sock.recvfrom(1500)
        if len(data) < 4:
            continue
        op = struct.unpack("!H", data[:2])[0]
        if op == 1:  # RRQ
            parts = data[2:].split(b"\x00")
            fname = parts[0].decode("ascii", "ignore")
            opts = {}
            i = 2
            while i + 1 < len(parts) and parts[i]:
                k = parts[i].decode("ascii", "ignore").lower()
                v = parts[i + 1].decode("ascii", "ignore")
                opts[k] = v
                i += 2
            threading.Thread(target=send_file, args=(addr, fname, opts), daemon=True).start()


if __name__ == "__main__":
    main()
