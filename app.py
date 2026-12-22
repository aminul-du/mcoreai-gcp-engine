from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import os
import signal
import sys
import tempfile
import threading


class ReusableThreadingHTTPServer(ThreadingHTTPServer):
    allow_reuse_address = True
    daemon_threads = True


def _resolve_region() -> str:
    return (
        os.environ.get("GOOGLE_CLOUD_LOCATION")
        or os.environ.get("REGION")
        or os.environ.get("AWS_REGION")
        or os.environ.get("OCI_REGION")
        or "asia-south1"
    )


class Handler(BaseHTTPRequestHandler):
    def _build_payload(self) -> bytes:
        return json.dumps(
            {
                "status": "ok",
                "engine": "mcoreai-gcp-engine",
                "region": _resolve_region(),
            }
        ).encode("utf-8")

    def _send_json(self, include_body: bool = True) -> None:
        payload = self._build_payload()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        if include_body:
            self.wfile.write(payload)

    def do_GET(self) -> None:
        # /health and existing routes share fast zero-provider JSON contract
        self._send_json(include_body=True)

    def do_HEAD(self) -> None:
        self._send_json(include_body=False)

    def log_message(self, format: str, *args) -> None:
        sys.stdout.write(
            f"{self.address_string()} - {self.command} {self.path} - {format % args}\n"
        )
        sys.stdout.flush()


def main() -> int:
    tempfile.tempdir = os.environ.get("TMPDIR", "/tmp")
    host = os.environ.get("HOST", "0.0.0.0")
    port = int(os.environ.get("PORT", "8080"))
    server = ReusableThreadingHTTPServer((host, port), Handler)
    bound_host, bound_port = server.server_address[:2]
    shutdown_started = threading.Event()

    def _handle_signal(signum: int, _frame) -> None:
        if shutdown_started.is_set():
            return
        shutdown_started.set()
        sys.stderr.write(f"mcoreai-gcp-engine: received signal {signum}, shutting down\n")
        sys.stderr.flush()
        threading.Thread(target=server.shutdown, daemon=True).start()

    signal.signal(signal.SIGTERM, _handle_signal)
    signal.signal(signal.SIGINT, _handle_signal)

    sys.stdout.write(
        f"mcoreai-gcp-engine: listening on {bound_host}:{bound_port} region={_resolve_region()} "
        f"provider={os.environ.get('CLOUD_PROVIDER', 'neutral')} tmpdir={tempfile.tempdir}\n"
    )
    sys.stdout.flush()

    try:
        server.serve_forever(poll_interval=0.2)
    finally:
        server.server_close()
        sys.stderr.write("mcoreai-gcp-engine: shutdown complete\n")
        sys.stderr.flush()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
