#!/usr/bin/env python3
"""Lightweight HTTP Storage Server UI for RuggedBoard i.MX6UL (SD + USB over Ethernet)."""
import cgi
import html
import os
import shutil
import urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

ROOT = "/srv/storage"
PORT = 8080


def fmt_size(num):
    for unit in ("B", "KB", "MB", "GB", "TB"):
        if num < 1024:
            return f"{num:.1f} {unit}" if unit != "B" else f"{num} B"
        num /= 1024
    return f"{num:.1f} PB"


def safe_path(rel_path):
    rel_path = urllib.parse.unquote(rel_path).lstrip("/")
    full = os.path.realpath(os.path.join(ROOT, rel_path))
    allowed = [os.path.realpath(p) for p in (ROOT, "/mnt/sd", "/mnt/usb")]
    for base in allowed:
        if full == base or full.startswith(base + os.sep):
            return full
    return None


def disk_summary():
    cards = []
    for label, path in [("microSD (J4)", "/mnt/sd"), ("USB Drive (P10)", "/mnt/usb")]:
        mounted = os.path.ismount(path)
        if mounted:
            du = shutil.disk_usage(path)
            info = f"Mounted &bull; {fmt_size(du.used)} used / {fmt_size(du.total)} total ({fmt_size(du.free)} free)"
            color = "#1f8f4e"
        else:
            info = "Not mounted / no drive inserted"
            color = "#999"
        cards.append(
            f'<div style="border:1px solid #ddd;border-left:4px solid {color};'
            f'padding:10px 14px;border-radius:6px;margin-bottom:8px;background:#fff">'
            f'<strong>{html.escape(label)}</strong> (<code>{path}</code>)<br>'
            f'<span style="color:#444;font-size:13px">{info}</span></div>'
        )
    return "".join(cards)


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        parsed = urllib.parse.urlparse(self.path)
        target = safe_path(parsed.path)
        if target is None or not os.path.exists(target):
            self.send_error(404, "Not found")
            return
        if os.path.isfile(target):
            self.send_response(200)
            self.send_header("Content-Type", "application/octet-stream")
            self.send_header("Content-Length", str(os.path.getsize(target)))
            self.send_header(
                "Content-Disposition",
                f'attachment; filename="{os.path.basename(target)}"',
            )
            self.end_headers()
            with open(target, "rb") as f:
                shutil.copyfileobj(f, self.wfile)
            return

        rel = parsed.path if parsed.path.startswith("/") else "/" + parsed.path
        if not rel.endswith("/"):
            rel += "/"
        entries = sorted(os.listdir(target))
        rows = []
        if rel != "/":
            parent = os.path.dirname(rel.rstrip("/"))
            if not parent.endswith("/"):
                parent += "/"
            rows.append(f'<tr><td colspan="3"><a href="{parent}">.. (parent)</a></td></tr>')
        for name in entries:
            full = os.path.join(target, name)
            href = urllib.parse.quote(rel + name)
            if os.path.isdir(full):
                rows.append(
                    f'<tr><td><a href="{href}/"><strong>{html.escape(name)}/</strong></a></td>'
                    f'<td>Folder</td><td>-</td></tr>'
                )
            else:
                sz = fmt_size(os.path.getsize(full))
                rows.append(
                    f'<tr><td><a href="{href}">{html.escape(name)}</a></td>'
                    f'<td>{sz}</td><td><a href="{href}">Download</a></td></tr>'
                )
        body = f"""<!doctype html>
<html><head><meta charset="utf-8"><title>RuggedBoard Storage Server</title>
<style>
body{{font-family:system-ui,sans-serif;max-width:900px;margin:24px auto;padding:0 16px;background:#f5f7fa;color:#222}}
table{{width:100%;border-collapse:collapse;background:#fff;border-radius:6px;overflow:hidden;border:1px solid #ddd}}
th,td{{padding:8px 12px;border-bottom:1px solid #eee;text-align:left;font-size:14px}}
th{{background:#eef2f7}}
form{{background:#fff;padding:12px;border:1px solid #ddd;border-radius:6px;margin:14px 0}}
</style></head><body>
<h2>RuggedBoard i.MX6UL Storage Server</h2>
{disk_summary()}
<form method="POST" enctype="multipart/form-data" action="{html.escape(rel)}">
<strong>Upload to <code>{html.escape(rel)}</code>:</strong>
<input type="file" name="file" required>
<button type="submit">Upload</button>
</form>
<table><thead><tr><th>Name</th><th>Size</th><th>Action</th></tr></thead>
<tbody>{''.join(rows) or '<tr><td colspan="3">Empty</td></tr>'}</tbody></table>
</body></html>""".encode("utf-8")
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        parsed = urllib.parse.urlparse(self.path)
        target = safe_path(parsed.path)
        if target is None or not os.path.isdir(target):
            self.send_error(400, "Invalid upload directory")
            return
        form = cgi.FieldStorage(
            fp=self.rfile,
            headers=self.headers,
            environ={"REQUEST_METHOD": "POST", "CONTENT_TYPE": self.headers.get("Content-Type", "")},
        )
        if "file" not in form or not form["file"].filename:
            self.send_error(400, "No file uploaded")
            return
        item = form["file"]
        fname = os.path.basename(item.filename)
        dest = os.path.join(target, fname)
        with open(dest, "wb") as out:
            shutil.copyfileobj(item.file, out)
        self.send_response(303)
        self.send_header("Location", parsed.path if parsed.path.endswith("/") else parsed.path + "/")
        self.end_headers()

    def log_message(self, format, *args):
        pass


if __name__ == "__main__":
    os.makedirs(ROOT, exist_ok=True)
    ThreadingHTTPServer(("0.0.0.0", PORT), Handler).serve_forever()
