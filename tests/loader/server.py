import collections
import gzip
import hashlib
import http.server
import pathlib
import random
import sys
import time

folder = pathlib.Path(sys.argv[1])
wanted_port = int(sys.argv[2]) if len(sys.argv) > 2 else 0
unpacked = random.Random(23).randbytes(2_000_000)
packed = gzip.compress(unpacked, 1, mtime=0)
asked = collections.Counter()


class Handler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *_):
        pass

    def refuse(self, status):
        self.send_response(status)
        self.send_header("Content-Length", "0")
        self.end_headers()

    def do_GET(self):
        lane = self.path.split("/")[1]
        how = lane.split("-")[0]
        asked[lane] += 1
        turn = asked[lane]
        given = self.headers.get("Range")
        with open(folder / f"{lane}.log", "a") as log:
            log.write(f"{given or 'whole'}\n")
        if how == "gone":
            return self.refuse(404)
        if how == "busy" and turn == 1:
            return self.refuse(503)
        if how == "moved":
            self.send_response(302)
            self.send_header("Location", self.path.replace("/moved-", "/plain-"))
            self.send_header("Content-Length", "0")
            return self.end_headers()
        data = packed
        if how == "damaged":
            data = packed[:1000] + bytes([packed[1000] ^ 1]) + packed[1001:]
        start = int(given[6:-1]) if given and how != "forgetful" else 0
        if start >= len(data):
            return self.refuse(416)
        self.send_response(206 if start else 200)
        if start:
            self.send_header("Content-Range", f"bytes {start}-{len(data) - 1}/{len(data)}")
        self.send_header("Content-Length", str(len(data) - start))
        self.end_headers()
        end = len(data)
        if how in ("cut", "forgetful") and turn < 3:
            end = min(end, start + 700_000)
        at = start
        while at < end:
            self.wfile.write(data[at : min(at + 50_000, end)])
            at += 50_000
            if how != "plain":
                time.sleep(0.02)
        if end < len(data):
            self.wfile.flush()
            self.connection.close()
            self.close_connection = True


class Server(http.server.ThreadingHTTPServer):
    allow_reuse_address = True
    daemon_threads = True

    def handle_error(self, *_):
        pass


server = Server(("127.0.0.1", wanted_port), Handler)
facts = [len(packed), len(unpacked), hashlib.sha256(packed).hexdigest(), hashlib.sha256(unpacked).hexdigest()]
(folder / "facts").write_text(" ".join(map(str, facts)) + "\n")
(folder / "port.new").write_text(str(server.server_port))
(folder / "port.new").rename(folder / "port")
server.serve_forever()
