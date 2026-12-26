import unittest
import threading
from urllib.request import urlopen
from urllib.error import HTTPError
from app.server import make_server, Metrics

class ServiceTest(unittest.TestCase):
    def setUp(self):
        self.server = make_server(port=0)
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()
        self.url = f"http://127.0.0.1:{self.server.server_port}"
    def tearDown(self):
        self.server.shutdown()
        self.server.server_close()
        self.thread.join()
    def get(self, path):
        with urlopen(self.url + path, timeout=3) as r:
            return r.status, r.read().decode()
    def test_health_readiness(self):
        self.assertEqual(self.get("/healthz")[0], 200)
        self.assertEqual(self.get("/readyz")[0], 200)
        self.server.ready = False
        with self.assertRaises(HTTPError) as e: self.get("/readyz")
        self.assertEqual(e.exception.code, 503)
    def test_metrics_exclude_probes(self):
        self.get("/healthz")
        self.get("/")
        data = self.get("/metrics")[1]
        self.assertIn('http_requests_total{status="200"} 1', data)
        self.assertIn('le="0.3"', data)
    def test_not_found(self):
        with self.assertRaises(HTTPError) as e: self.get("/missing")
        self.assertEqual(e.exception.code, 404)
        self.assertIn('status="404"', self.get("/metrics")[1])
    def test_histogram(self):
        m = Metrics()
        m.observe(500, .4)
        self.assertIn('status="500",le="0.3"} 0', m.render())
        self.assertIn('status="500",le="0.5"} 1', m.render())
