"""Dependency-free HTTP service with Prometheus-format application metrics."""
import json
import os
import threading
import time
from collections import Counter, defaultdict
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit

BUCKETS = (0.005, 0.01, 0.025, 0.05, 0.1, 0.2, 0.3, 0.5, 1, 2, 5)
class Metrics:
    def __init__(self):
        self.lock = threading.Lock()
        self.count = Counter()
        self.sum = defaultdict(float)
        self.hist = Counter()

    def observe(self, status, elapsed):
        with self.lock:
            self.count[status] += 1
            self.sum[status] += elapsed
            for b in BUCKETS:
                if elapsed <= b:
                    self.hist[status, b] += 1

    def render(self):
        with self.lock:
            out = ["# TYPE http_requests_total counter",
                   *(f'http_requests_total{{status="{s}"}} {n}' for s,n in sorted(self.count.items())),
                   "# TYPE http_request_duration_seconds histogram"]
            for s, n in sorted(self.count.items()):
                for b in BUCKETS:
                    out.append(f'http_request_duration_seconds_bucket{{status="{s}",le="{b:g}"}} {self.hist[s,b]}')
                out += [f'http_request_duration_seconds_bucket{{status="{s}",le="+Inf"}} {n}',
                        f'http_request_duration_seconds_count{{status="{s}"}} {n}',
                        f'http_request_duration_seconds_sum{{status="{s}"}} {self.sum[s]}']
            return "\n".join(out) + "\n"

class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        start = time.monotonic()
        path = urlsplit(self.path).path
        code = 200
        if path == "/metrics":
            body = self.server.metrics.render().encode()
            content_type = "text/plain; version=0.0.4"
        else:
            content_type = "application/json"
            if path == "/healthz": data = {"status": "alive"}
            elif path == "/readyz":
                ready = self.server.ready
                code = 200 if ready else 503
                data = {"status": "ready" if ready else "not ready"}
            elif path == "/": data = {"service": "gitops-demo", "version": os.getenv("APP_VERSION", "dev")}
            else:
                code, data = 404, {"error": "not found"}
            body = json.dumps(data).encode()
        self.send_response(code)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
        # Probe and scrape traffic must not inflate the user-facing SLI.
        if path not in ("/healthz", "/readyz", "/metrics"):
            self.server.metrics.observe(code, time.monotonic() - start)

    def log_message(self, fmt, *args):
        print(json.dumps({"message": fmt % args, "component": "http"}), flush=True)

def make_server(host="127.0.0.1", port=8080):
    server = ThreadingHTTPServer((host, port), Handler)
    server.metrics, server.ready = Metrics(), True
    return server

if __name__ == "__main__":
    with make_server("0.0.0.0", int(os.getenv("PORT", "8080"))) as server:
        server.serve_forever()
